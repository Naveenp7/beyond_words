import 'dart:async';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

import '../services/translation_service.dart';
import '../services/speech_to_text_service.dart';

import '../services/nvidia_stt_service.dart';

import 'package:drift/drift.dart' show Value;
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/ui_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/logger.dart';
import '../../reading/providers/reading_providers.dart';
import '../../../shared/widgets/accessible_button.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../core/services/audio_recorder_provider.dart';

class SpeechScreen extends ConsumerStatefulWidget {
  const SpeechScreen({super.key});

  @override
  ConsumerState<SpeechScreen> createState() => _SpeechScreenState();
}

class _SpeechScreenState extends ConsumerState<SpeechScreen> with WidgetsBindingObserver {

  bool _isListening = false;
  bool _isManuallyStopped = false;
  bool _isProcessing = false;
  String _captionText = 'Press Start to begin listening...';
  String _finalizedText = '';
  String _translatedText = '';
  String _selectedSourceLanguage = 'en';
  String _selectedTargetLanguage = 'ml';
  String? _statusMessage;
  double _currentDbLevel = -160.0;
  StreamSubscription<double>? _amplitudeSubscription;

  Timer? _chunkTimer;
  bool _isWhisperMode = false;
  bool _isNvidiaMode = false;
  String _whisperFilePath = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _chunkTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _amplitudeSubscription?.cancel();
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
    // Stop listening when switching tabs
    if (_isListening) {
      _stopListeningInternal();
    }
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = ref.watch(appDatabaseProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Speech Assistant'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.pushNamed(RouteNames.settings),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(UIConstants.spacingLg),
            children: [
              // ── Captions Display Box ──
              _buildCaptionCard(theme),

              const SizedBox(height: UIConstants.spacingLg),

              // ── Mic Button & Visualizer ──
              _buildMicrophoneControlSection(theme),

              const SizedBox(height: UIConstants.spacingLg),

              // ── Language translation configs ──
              _buildTranslationSelector(theme),

              const SizedBox(height: UIConstants.spacingLg),

              // ── Caption History Logs ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Caption History Logs',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Icon(Icons.history_rounded, size: 20),
                ],
              ),
              const SizedBox(height: UIConstants.spacingSm),

              StreamBuilder<List<CaptionEntry>>(
                stream: db.watchAllCaptions(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final data = snapshot.data ?? [];
                  if (data.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'No history available',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: data.length,
                    itemBuilder: (context, index) {
                      final item = data[index];
                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.speechModuleLight,
                          child: Icon(Icons.closed_caption_rounded, color: AppColors.speechModule),
                        ),
                        title: Text(item.originalText),
                        subtitle: item.translatedText != null
                            ? Text('Translation: ${item.translatedText}')
                            : null,
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => db.deleteCaption(item.id),
                        ),
                        onTap: () {
                          setState(() {
                            _captionText = item.originalText;
                            _translatedText = item.translatedText ?? '';
                          });
                        },
                      );
                    },
                  );
                },
              ),
            ],
          ),

          // ── Processing overlay ──
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.6),
              child: LoadingIndicator(
                message: _statusMessage ?? 'Preparing model...',
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCaptionCard(ThemeData theme) {
    return AccessibleCard(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'LIVE CAPTIONS',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                  color: AppColors.speechModule,
                ),
              ),
              if (_captionText != 'Press Start to begin listening...')
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 20),
                      tooltip: 'Copy captions',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _captionText));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Captions copied to clipboard')),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.bookmark_outline_rounded, size: 20),
                      tooltip: 'Save entry',
                      onPressed: _saveCaptionToDb,
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: UIConstants.spacingSm),
          Text(
            _captionText,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (_translatedText.isNotEmpty) ...[
            const SizedBox(height: UIConstants.spacingMd),
            const Divider(),
            const SizedBox(height: UIConstants.spacingXs),
            Text(
              'TRANSLATION',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _translatedText,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 20,
                color: theme.colorScheme.secondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMicrophoneControlSection(ThemeData theme) {
    return Column(
      children: [
        // Db sound level visualizer
        if (_isListening && !_isWhisperMode)
          Container(
            height: 30,
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(15, (index) {
                // normalize level from -40.0..10.0 range to 0.0..1.0
                double norm = 0.0;
                if (_currentDbLevel > 0) {
                  norm = (_currentDbLevel / 10.0).clamp(0.0, 1.0);
                } else {
                  norm = ((_currentDbLevel + 40.0) / 40.0).clamp(0.0, 1.0);
                }
                final height = (norm * 26.0 + 4.0) * (index % 2 == 0 ? 0.8 : 1.2);
                return Container(
                  width: 4,
                  height: height,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: AppColors.speechModule,
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              }),
            ),
          ),

        AccessibleButton(
          onPressed: _toggleListening,
          semanticLabel: _isListening ? 'Stop listening' : 'Start listening',
          icon: _isListening ? Icons.stop_rounded : Icons.mic_rounded,
          style: ElevatedButton.styleFrom(
            backgroundColor: _isListening ? theme.colorScheme.error : AppColors.speechModule,
            foregroundColor: Colors.white,
          ),
          fullWidth: true,
          child: Text(_isListening ? 'Stop Captioning' : 'Start Captioning'),
        ),
      ],
    );
  }

  Widget _buildTranslationSelector(ThemeData theme) {
    return AccessibleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Language Configuration',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: UIConstants.spacingSm),
          Row(
            children: [
              // Source speech language
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Speech Language', style: theme.textTheme.labelSmall),
                    DropdownButton<String>(
                      value: _selectedSourceLanguage,
                      isExpanded: true,
                      items: [
                        const MapEntry('auto', 'Auto Detect'),
                        ...AppConstants.supportedLanguages.entries
                      ].map((entry) {
                        return DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text(entry.value),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedSourceLanguage = val;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.arrow_forward_rounded, color: AppColors.secondary),
              const SizedBox(width: 12),
              // Target translation language
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Translate To', style: theme.textTheme.labelSmall),
                    DropdownButton<String>(
                      value: _selectedTargetLanguage,
                      isExpanded: true,
                      items: AppConstants.supportedLanguages.entries.map((entry) {
                        return DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text(entry.value),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedTargetLanguage = val;
                          });
                          if (_captionText != 'Press Start to begin listening...') {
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
        ],
      ),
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
    final stt = ref.read(speechToTextServiceProvider);

    setState(() {
      _isListening = false;
      _isManuallyStopped = true;
      _isProcessing = true;
      _statusMessage = 'Finalizing...';
    });

    if (_isWhisperMode || _isNvidiaMode) {
      _chunkTimer?.cancel();
      final recorder = ref.read(audioRecorderProvider);
      await recorder.stop();
    } else {
      await stt.stopListening();
    }

    // Defer translation until stopped
    if (_captionText.isNotEmpty &&
        _captionText != 'Listening... Speak now.' &&
        _captionText != 'Listening (Real-time AI)... Speak now.' &&
        _captionText != 'Press Start to begin listening...' &&
        _captionText != 'No speech detected.') {
      setState(() => _statusMessage = 'Translating...');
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
    
    // Use NVIDIA for Malayalam for perfect cloud-streaming performance
    _isNvidiaMode = _selectedSourceLanguage == 'ml';
    _isWhisperMode = false; // Disable local whisper as it was crashing

    if (!isRestart) {
      setState(() {
        _statusMessage = _isNvidiaMode 
            ? 'Initializing Live AI (NVIDIA)...' 
            : 'Initializing speech recognition...';
        _isProcessing = true;
        _isManuallyStopped = false;
      });
      // Add a small delay to allow other mic services to release the hardware
      await Future.delayed(const Duration(milliseconds: 300));
    }

    if (_isNvidiaMode) {
      await _startNvidiaSession(isRestart: isRestart);
      return;
    }

    final initialized = await stt.initialize(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') &&
            _isListening &&
            !_isManuallyStopped) {
          log.i('SpeechToText stopped automatically, restarting segment...');
          // Small delay to let the system release the mic
          Future.delayed(const Duration(milliseconds: 500), () {
            if (_isListening && !_isManuallyStopped && !_isWhisperMode && !_isNvidiaMode) {
              _finalizedText = _captionText.endsWith(' ') ? _captionText : '$_captionText ';
              _startListeningInternal(isRestart: true);
            }
          });
        }
      },
    );

    if (!initialized) {
      if (!isRestart) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
          _captionText = 'Failed to initialize speech recognition.';
        });
      }
      return;
    }

    // Query locales to find the one matching _selectedSourceLanguage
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

    log.i('Starting STT with locale: ${targetLocaleId ?? "default (system)"}');

    if (!isRestart) {
      setState(() {
        _isListening = true;
        _isProcessing = false;
        _statusMessage = null;
        _captionText = 'Listening... Speak now.';
        _finalizedText = '';
        _translatedText = '';
        _currentDbLevel = -160.0;
      });
    } else {
      setState(() {
        _isListening = true;
      });
    }

    final success = await stt.startListening(
      localeId: targetLocaleId,
      onResult: (text) {
        if (text.isNotEmpty) {
          setState(() {
            _captionText = _finalizedText + text;
          });
        }
      },
      onSoundLevelChange: (level) {
        setState(() {
          _currentDbLevel = level;
        });
      },
    );

    if (!success && !isRestart) {
      setState(() {
        _isListening = false;
        _captionText = 'Failed to start listening.';
      });
    }
  }

  Future<void> _startNvidiaSession({bool isRestart = false}) async {
    try {
      if (!isRestart) {
        setState(() {
          _isListening = true;
          _isProcessing = false;
          _statusMessage = null;
          _captionText = 'Listening (Real-time AI)... Speak now.';
          _finalizedText = '';
          _translatedText = '';
        });
      }

      final tempDir = await getTemporaryDirectory();
      _whisperFilePath = '${tempDir.path}/nv_chunk_${DateTime.now().millisecondsSinceEpoch}.wav';

      final recorder = ref.read(audioRecorderProvider);

      // Force stop any existing recording (from other modules like Sound)
      await recorder.stop();
      await Future.delayed(const Duration(milliseconds: 200));

      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: _whisperFilePath,
      );

      // Successfully started, set the timer for the next chunk
      _chunkTimer = Timer(const Duration(milliseconds: 2500), () async {
        if (_isListening && !_isManuallyStopped) {
          await _processNvidiaChunk();
        }
      });
    } catch (e) {
      log.e('NVIDIA recording failed', error: e);
      // Stop monitoring on error to prevent infinite error loops
      setState(() {
        _isListening = false;
        _captionText = 'Microphone Error: Please ensure no other apps or modules are using the mic.';
        _isProcessing = false;
        _statusMessage = null;
      });
    }
  }

  Future<void> _processNvidiaChunk() async {
    final recorder = ref.read(audioRecorderProvider);
    final rawPath = await recorder.stop();
    if (rawPath == null) return;

    if (!_isManuallyStopped) {
      unawaited(_startNvidiaSession(isRestart: true));
    }

    final nvidia = ref.read(nvidiaSttServiceProvider);
    final wavPath = await _convertToWav(rawPath);
    
    final result = await nvidia.transcribeChunk(
      wavPath,
      _selectedSourceLanguage,
    );

    result.when(
      success: (text) {
        if (text.isNotEmpty) {
          setState(() {
            if (_finalizedText.isEmpty || _captionText == 'Listening (Real-time AI)... Speak now.') {
               _finalizedText = text;
            } else {
               _finalizedText = '$_finalizedText $text';
            }
            _captionText = _finalizedText;
          });
        }
      },
      failure: (msg, _) => log.w('NVIDIA chunk failed: $msg'),
    );
    
    try {
      unawaited(File(rawPath).delete());
      unawaited(File(wavPath).delete());
    } catch (_) {}
  }

  /// Manually prepends a 44-byte WAV header to a raw PCM file.
  Future<String> _convertToWav(String pcmPath) async {
    final pcmFile = File(pcmPath);
    final pcmBytes = await pcmFile.readAsBytes();
    final wavPath = pcmPath.replaceAll('.wav', '_final.wav');
    
    const sampleRate = 16000;
    const channels = 1;
    const byteRate = sampleRate * channels * 2;
    
    final header = BytesBuilder();
    header.add(utf8.encode('RIFF'));
    header.addUint32(36 + pcmBytes.length);
    header.add(utf8.encode('WAVE'));
    header.add(utf8.encode('fmt '));
    header.addUint32(16);
    header.addUint16(1); // PCM
    header.addUint16(channels);
    header.addUint32(sampleRate);
    header.addUint32(byteRate);
    header.addUint16(channels * 2);
    header.addUint16(16);
    header.add(utf8.encode('data'));
    header.addUint32(pcmBytes.length);

    final wavFile = File(wavPath);
    await wavFile.writeAsBytes(header.toBytes() + pcmBytes);
    return wavPath;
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
      },
      failure: (msg, _) {
        setState(() {
          _translatedText = '[Translation failed: $msg]';
        });
      },
    );
  }

  Future<void> _saveCaptionToDb() async {
    final db = ref.read(appDatabaseProvider);
    await db.insertCaption(
      CaptionEntriesCompanion.insert(
        originalText: _captionText,
        translatedText: Value(_translatedText.isNotEmpty ? _translatedText : null),
        sourceLanguage: const Value('en'),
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

extension on BytesBuilder {
  void addUint32(int value) {
    final b = Uint8List(4);
    ByteData.view(b.buffer).setUint32(0, value, Endian.little);
    add(b);
  }
  void addUint16(int value) {
    final b = Uint8List(2);
    ByteData.view(b.buffer).setUint16(0, value, Endian.little);
    add(b);
  }
}
