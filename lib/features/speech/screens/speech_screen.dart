import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_recognition_error.dart';

import '../services/translation_service.dart';
import '../services/speech_to_text_service.dart';
import '../../../core/services/audio_recorder_provider.dart';

import 'package:drift/drift.dart' show Value;
import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/logger.dart';
import '../../reading/providers/reading_providers.dart';
import '../../../shared/widgets/loading_indicator.dart';

class SpeechScreen extends ConsumerStatefulWidget {
  const SpeechScreen({super.key});

  @override
  ConsumerState<SpeechScreen> createState() => _SpeechScreenState();
}

class _SpeechScreenState extends ConsumerState<SpeechScreen> with WidgetsBindingObserver {
  bool _isListening = false;
  bool _isRestarting = false;
  bool _isProcessing = false;

  /// Accumulated text from past completed sentences.
  String _accumulatedText = '';

  /// Live words currently being spoken in the active utterance.
  String _currentUtteranceText = '';

  /// Full combined text displayed on the screen.
  String _captionText = '';

  String _translatedText = '';
  String _selectedSourceLanguage = 'ml';
  String _selectedTargetLanguage = 'en';
  String? _statusMessage;
  double _currentDbLevel = -160.0;

  DateTime _lastActivityTime = DateTime.now();
  Timer? _watchdogTimer;
  final ScrollController _speechScrollController = ScrollController();
  final ScrollController _translationScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _watchdogTimer?.cancel();
    _speechScrollController.dispose();
    _translationScrollController.dispose();
    try {
      ref.read(speechToTextServiceProvider).cancelListening();
    } catch (_) {}
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _isListening) {
      _stopListeningInternal();
    }
  }

  @override
  void deactivate() {
    if (_isListening) {
      _stopListeningInternal();
    }
    super.deactivate();
  }

  void _scrollToBottom(ScrollController controller) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.hasClients) {
        controller.animateTo(
          controller.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Commits the active utterance to the permanent accumulator.
  void _commitCurrentUtterance([String? finalWords]) {
    final toCommit = (finalWords ?? _currentUtteranceText).trim();
    if (toCommit.isNotEmpty) {
      setState(() {
        if (_accumulatedText.isEmpty) {
          _accumulatedText = toCommit;
        } else if (!_accumulatedText.endsWith(toCommit)) {
          _accumulatedText = '$_accumulatedText $toCommit';
        }
        _currentUtteranceText = '';
        _captionText = _accumulatedText;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Speech & Translation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Caption History',
            onPressed: () => _showHistorySheet(context),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.pushNamed(RouteNames.settings),
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // ── Top Half: Live Speech Captions (Scrollable, No limit) ──
                Expanded(
                  child: _buildTopSpeechPanel(theme),
                ),

                // ── Middle Dock: Language Controls & Mic Button ──
                _buildMiddleControlDock(theme),

                // ── Bottom Half: Live Translation (Scrollable, No limit) ──
                Expanded(
                  child: _buildBottomTranslationPanel(theme),
                ),
              ],
            ),
          ),

          // ── Processing overlay ──
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.5),
              child: LoadingIndicator(
                message: _statusMessage ?? 'Processing...',
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  /// Top Screen Panel: Displays spoken text with unlimited scrollable space.
  Widget _buildTopSpeechPanel(ThemeData theme) {
    final sourceName = AppConstants.supportedLanguages[_selectedSourceLanguage] ?? 'Speech';
    final hasText = _captionText.trim().isNotEmpty && _captionText != 'Listening... Speak now.';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isListening
              ? AppColors.speechModule.withValues(alpha: 0.6)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: _isListening ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 8, 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.speechModule.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isListening ? Icons.mic_rounded : Icons.record_voice_over_rounded,
                        size: 14,
                        color: AppColors.speechModule,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'SPEECH: ${sourceName.toUpperCase()}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: AppColors.speechModule,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (hasText) ...[
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    tooltip: 'Copy speech text',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _captionText));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Speech copied to clipboard')),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.bookmark_outline_rounded, size: 18),
                    tooltip: 'Save to history',
                    visualDensity: VisualDensity.compact,
                    onPressed: _saveCaptionToDb,
                  ),
                  IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    tooltip: 'Clear speech',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      setState(() {
                        _captionText = '';
                        _accumulatedText = '';
                        _currentUtteranceText = '';
                        _translatedText = '';
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, thickness: 0.5),

          // Scrollable Content
          Expanded(
            child: Scrollbar(
              controller: _speechScrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _speechScrollController,
                padding: const EdgeInsets.all(14),
                physics: const BouncingScrollPhysics(),
                child: Text(
                  _captionText.isEmpty
                      ? (_isListening ? 'Listening... Speak now.' : 'Tap "Start Captioning" and start speaking in $sourceName.')
                      : _captionText,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 20,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: _captionText.isEmpty
                        ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6)
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Middle Control Dock: Contains language dropdowns, swap button, audio meter, and primary action button.
  Widget _buildMiddleControlDock(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Language Configuration Row
          Row(
            children: [
              // Source Language Dropdown
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Speech Language',
                      style: theme.textTheme.labelSmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                    DropdownButton<String>(
                      value: _selectedSourceLanguage,
                      isExpanded: true,
                      isDense: true,
                      underline: const SizedBox(),
                      icon: const Icon(Icons.arrow_drop_down_rounded),
                      items: AppConstants.supportedLanguages.entries.map((entry) {
                        return DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text(
                            entry.value,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        );
                      }).toList(),
                      onChanged: _isListening
                          ? null
                          : (val) {
                              if (val != null && val != _selectedSourceLanguage) {
                                setState(() {
                                  _selectedSourceLanguage = val;
                                  _selectedTargetLanguage = val == 'en' ? 'ml' : 'en';
                                });
                              }
                            },
                    ),
                  ],
                ),
              ),

              // Swap Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: IconButton.filledTonal(
                  icon: const Icon(Icons.swap_horiz_rounded, size: 20),
                  tooltip: 'Swap Languages',
                  visualDensity: VisualDensity.compact,
                  onPressed: _isListening
                      ? null
                      : () {
                          setState(() {
                            final temp = _selectedSourceLanguage;
                            _selectedSourceLanguage = _selectedTargetLanguage;
                            _selectedTargetLanguage = temp;
                          });
                        },
                ),
              ),

              // Target Language Dropdown
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Translate To',
                      style: theme.textTheme.labelSmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                    DropdownButton<String>(
                      value: _selectedTargetLanguage,
                      isExpanded: true,
                      isDense: true,
                      underline: const SizedBox(),
                      icon: const Icon(Icons.arrow_drop_down_rounded),
                      items: AppConstants.supportedLanguages.entries.map((entry) {
                        return DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text(
                            entry.value,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        );
                      }).toList(),
                      onChanged: _isListening
                          ? null
                          : (val) {
                              if (val != null && val != _selectedTargetLanguage) {
                                setState(() {
                                  _selectedTargetLanguage = val;
                                });
                                if (_captionText.trim().isNotEmpty &&
                                    _captionText != 'Listening... Speak now.' &&
                                    _captionText != 'No speech detected.') {
                                  _translateCaption(_captionText);
                                }
                              }
                            },
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Sound level wave visualizer
          if (_isListening)
            Container(
              height: 20,
              margin: const EdgeInsets.only(bottom: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(19, (index) {
                  double norm = 0.0;
                  if (_currentDbLevel > 0) {
                    norm = (_currentDbLevel / 10.0).clamp(0.0, 1.0);
                  } else {
                    norm = ((_currentDbLevel + 40.0) / 40.0).clamp(0.0, 1.0);
                  }
                  final height = (norm * 16.0 + 3.0) * (index % 2 == 0 ? 0.7 : 1.3);
                  return Container(
                    width: 3,
                    height: height.clamp(3.0, 18.0),
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                      color: AppColors.speechModule,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }),
              ),
            ),

          // Start / Stop Captioning Button
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: _toggleListening,
              icon: Icon(
                _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                size: 22,
              ),
              label: Text(
                _isListening ? 'Stop Captioning' : 'Start Captioning',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isListening ? theme.colorScheme.error : AppColors.speechModule,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: _isListening ? 2 : 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Bottom Screen Panel: Displays translated text with unlimited scrollable space.
  Widget _buildBottomTranslationPanel(ThemeData theme) {
    final targetName = AppConstants.supportedLanguages[_selectedTargetLanguage] ?? 'Translation';
    final hasTranslation = _translatedText.trim().isNotEmpty && !_translatedText.startsWith('[Translation failed:');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.secondary.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 8, 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.translate_rounded,
                        size: 14,
                        color: theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'TRANSLATION: ${targetName.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (hasTranslation) ...[
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    tooltip: 'Copy translation',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _translatedText));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Translation copied to clipboard')),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    tooltip: 'Clear translation',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      setState(() {
                        _translatedText = '';
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, thickness: 0.5),

          // Scrollable Translation Content
          Expanded(
            child: Scrollbar(
              controller: _translationScrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _translationScrollController,
                padding: const EdgeInsets.all(14),
                physics: const BouncingScrollPhysics(),
                child: Text(
                  _translatedText.isEmpty
                      ? 'Translation in $targetName will appear here after speech is captured.'
                      : _translatedText,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 20,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: _translatedText.isEmpty
                        ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6)
                        : _translatedText.startsWith('[Translation failed:')
                            ? theme.colorScheme.error
                            : theme.colorScheme.secondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showHistorySheet(BuildContext context) {
    final theme = Theme.of(context);
    final db = ref.read(appDatabaseProvider);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Caption History Logs',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const Icon(Icons.history_rounded),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: StreamBuilder<List<CaptionEntry>>(
                    stream: db.watchAllCaptions(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final data = snapshot.data ?? [];
                      if (data.isEmpty) {
                        return Center(
                          child: Text(
                            'No saved history yet.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: data.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = data[index];
                          return Card(
                            elevation: 0,
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: AppColors.speechModuleLight,
                                child: Icon(Icons.closed_caption_rounded, color: AppColors.speechModule),
                              ),
                              title: Text(item.originalText, maxLines: 2, overflow: TextOverflow.ellipsis),
                              subtitle: item.translatedText != null
                                  ? Text(
                                      'Translation: ${item.translatedText}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: theme.colorScheme.secondary),
                                    )
                                  : null,
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                                onPressed: () => db.deleteCaption(item.id),
                              ),
                              onTap: () {
                                setState(() {
                                  _captionText = item.originalText;
                                  _accumulatedText = item.originalText;
                                  _currentUtteranceText = '';
                                  _translatedText = item.translatedText ?? '';
                                });
                                Navigator.pop(context);
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _stopListeningInternal();
    } else {
      await _startListeningInternal();
    }
  }

  Future<void> _stopListeningInternal() async {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;

    final stt = ref.read(speechToTextServiceProvider);

    setState(() {
      _isListening = false;
      _isRestarting = false;
      _isProcessing = true;
      _statusMessage = 'Translating...';
    });

    await stt.stopListening();

    // Commit any pending words
    _commitCurrentUtterance();

    // Perform translation on full captured text
    if (_captionText.trim().isNotEmpty &&
        _captionText != 'Listening... Speak now.' &&
        _captionText != 'No speech detected.') {
      await _translateCaption(_captionText);
    } else {
      setState(() {
        _captionText = 'No speech detected.';
      });
    }

    setState(() {
      _isProcessing = false;
      _statusMessage = null;
    });
  }

  Future<void> _startListeningInternal({bool isRestart = false}) async {
    final stt = ref.read(speechToTextServiceProvider);

    // Stop any concurrent audio recorders (e.g. Sound module)
    try {
      await ref.read(audioRecorderProvider).stop();
    } catch (_) {}

    if (!isRestart) {
      setState(() {
        _statusMessage = 'Initializing microphone...';
        _isProcessing = true;
        _isListening = true;
        _isRestarting = false;
      });

      // Start continuous watchdog timer to ensure audio never stops or drops
      _watchdogTimer?.cancel();
      _watchdogTimer = Timer.periodic(const Duration(milliseconds: 1500), (timer) {
        if (_isListening && !_isRestarting) {
          final inactiveDuration = DateTime.now().difference(_lastActivityTime);
          if (!stt.isListening || inactiveDuration > const Duration(seconds: 4)) {
            log.i('Watchdog detected audio silence/drop ($inactiveDuration). Reviving stream...');
            _safeRestart();
          }
        }
      });
    }

    final initialized = await stt.initialize(
      onStatus: (status) {
        log.i('SpeechToText onStatus: $status (listening=$_isListening, restarting=$_isRestarting)');
        if ((status == 'done' || status == 'notListening') && _isListening && !_isRestarting) {
          _safeRestart();
        }
      },
      onError: (error) {
        log.w('SpeechToText onError: ${error.errorMsg} (listening=$_isListening)');
        if (_isListening && !_isRestarting) {
          _safeRestart();
        }
      },
    );

    if (!initialized) {
      if (!isRestart) {
        setState(() {
          _isListening = false;
          _isProcessing = false;
          _statusMessage = null;
          _captionText = 'Failed to initialize speech recognition. Check microphone permissions.';
        });
      }
      return;
    }

    // Query device locales to select the best match for the selected language
    final locales = await stt.getSupportedLocales();
    String? targetLocaleId;

    for (final locale in locales) {
      final id = locale.localeId.toLowerCase();
      final matchLang = _selectedSourceLanguage.toLowerCase();
      if (id.startsWith(matchLang) ||
          id.split('_').first == matchLang ||
          id.split('-').first == matchLang) {
        targetLocaleId = locale.localeId;
        break;
      }
    }

    // Default fallbacks if exact match was not found in device's queried list
    if (targetLocaleId == null) {
      if (_selectedSourceLanguage == 'ml') {
        targetLocaleId = 'ml_IN';
      } else {
        targetLocaleId = 'en_US';
      }
    }

    log.i('Starting Speech-to-Text with locale: $targetLocaleId (${_selectedSourceLanguage == 'ml' ? 'Malayalam' : 'English'})');

    if (!isRestart) {
      setState(() {
        _isListening = true;
        _isProcessing = false;
        _statusMessage = null;
        _currentUtteranceText = '';
        _currentDbLevel = -160.0;
      });
    }

    _lastActivityTime = DateTime.now();

    final success = await stt.startListening(
      localeId: targetLocaleId,
      onResult: (text, isFinal) {
        _lastActivityTime = DateTime.now();
        if (text.trim().isNotEmpty) {
          if (isFinal) {
            _commitCurrentUtterance(text);
          } else {
            setState(() {
              _currentUtteranceText = text;
              _captionText = _accumulatedText.isEmpty
                  ? _currentUtteranceText
                  : '$_accumulatedText $_currentUtteranceText';
            });
          }
          _scrollToBottom(_speechScrollController);
        }
      },
      onSoundLevelChange: (level) {
        _lastActivityTime = DateTime.now();
        setState(() {
          _currentDbLevel = level;
        });
      },
    );

    if (!success && !isRestart) {
      setState(() {
        _isListening = false;
        _captionText = 'Failed to start listening. Please try again.';
      });
    }
  }

  /// Safely commits the current phrase, clears native audio channel, and reconnects smoothly.
  Future<void> _safeRestart() async {
    if (!_isListening || _isRestarting || !mounted) return;
    _isRestarting = true;

    // 1. Commit any completed utterance before restarting session
    _commitCurrentUtterance();

    log.i('Auto-restarting speech session to maintain non-stop continuous dictation...');
    
    // 2. Clear native session
    final stt = ref.read(speechToTextServiceProvider);
    await stt.cancelListening();

    // 3. Give Android audio hardware 150ms to release
    await Future.delayed(const Duration(milliseconds: 150));

    // 4. Update activity time and restart listening
    _lastActivityTime = DateTime.now();
    if (_isListening && mounted) {
      await _startListeningInternal(isRestart: true);
    }
    _isRestarting = false;
  }

  Future<void> _translateCaption(String text) async {
    final trans = ref.read(translationServiceProvider);
    final res = await trans.translate(
      text: text,
      sourceLang: _selectedSourceLanguage,
      targetLang: _selectedTargetLanguage,
    );
    res.when(
      success: (translated) {
        setState(() {
          _translatedText = translated;
        });
        _scrollToBottom(_translationScrollController);
      },
      failure: (msg, _) {
        setState(() {
          _translatedText = '[Translation failed: $msg]';
        });
      },
    );
  }

  Future<void> _saveCaptionToDb() async {
    if (_captionText.trim().isEmpty) return;
    final db = ref.read(appDatabaseProvider);
    await db.insertCaption(
      CaptionEntriesCompanion.insert(
        originalText: _captionText,
        translatedText: Value(_translatedText.isNotEmpty ? _translatedText : null),
        sourceLanguage: Value(_selectedSourceLanguage),
        targetLanguage: Value(_selectedTargetLanguage),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Captions saved to history log')),
      );
    }
  }
}
