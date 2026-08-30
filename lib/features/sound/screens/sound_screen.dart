import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/constants/ui_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/logger.dart';
import '../../reading/providers/reading_providers.dart';
import '../../../shared/widgets/accessible_button.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../services/alert_service.dart';
import '../services/sound_classifier_service.dart';
import '../../../core/services/audio_recorder_provider.dart';

class SoundScreen extends ConsumerStatefulWidget {
  const SoundScreen({super.key});

  @override
  ConsumerState<SoundScreen> createState() => _SoundScreenState();
}

class _SoundScreenState extends ConsumerState<SoundScreen> with WidgetsBindingObserver {
  bool _isMonitoring = false;
  bool _isInitializing = false;
  bool _showEmergencyOverlay = false;
  String _activeAlertSound = '';
  String? _statusMessage;
  
  StreamSubscription<Uint8List>? _audioSubscription;
  final List<double> _audioBuffer = [];
  static const int _targetSampleCount = 15600; // YAMNet target chunk
  
  final List<String> _currentDetections = [];

  // Important sounds list to match for alert triggering
  final List<String> _criticalSounds = [
    'Siren',
    'Alarm',
    'Fire alarm',
    'Smoke detector',
    'Smoke alarm',
    'Screaming',
    'Glass break',
    'Horn',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Stop mic if app goes to background to avoid resource lock
    if (state == AppLifecycleState.paused && _isMonitoring) {
      _stopMonitoring();
    }
  }

  @override
  void deactivate() {
    // Stop monitoring when navigating away from this tab
    if (_isMonitoring) {
      _stopMonitoring();
    }
    super.deactivate();
  }

  Future<void> _toggleMonitoring() async {
    final classifier = ref.read(soundClassifierServiceProvider);

    if (_isMonitoring) {
      await _stopMonitoring();
      return;
    }

    // Check mic permission
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      _showError('Microphone permission is required for sound awareness.');
      return;
    }

    setState(() {
      _isInitializing = true;
      _statusMessage = 'Initializing sound classification models...';
    });

    final initRes = await classifier.initialize();
    await initRes.when(
      success: (_) async {
        try {
          // Configure recording settings for YAMNet: 16kHz, Mono, PCM16
          const config = RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: 16000,
            numChannels: 1,
          );

          final recorder = ref.read(audioRecorderProvider);
          
          // Force stop any existing recording (from other modules like Speech)
          await recorder.stop();
          await Future.delayed(const Duration(milliseconds: 200));

          final stream = await recorder.startStream(config);
          
          setState(() {
            _isInitializing = false;
            _isMonitoring = true;
            _statusMessage = null;
            _audioBuffer.clear();
          });

          _audioSubscription = stream.listen((Uint8List data) {
            _processAudioChunk(data);
          });

          log.i('Real-time sound monitoring started.');
        } catch (e, stack) {
          log.e('Failed to start audio stream', error: e, stackTrace: stack);
          await _stopMonitoring();
          _showError('Could not start microphone stream: $e');
        }
      },
      failure: (msg, _) {
        setState(() {
          _isInitializing = false;
        });
        _showError(msg);
      },
    );
  }

  Future<void> _stopMonitoring() async {
    await _audioSubscription?.cancel();
    _audioSubscription = null;
    final recorder = ref.read(audioRecorderProvider);
    await recorder.stop();
    setState(() {
      _isMonitoring = false;
      _currentDetections.clear();
    });
    log.i('Sound monitoring stopped.');
  }

  void _processAudioChunk(Uint8List data) {
    // Convert PCM16 (2 bytes per sample) to List<double>
    final Int16List int16Data = data.buffer.asInt16List();
    
    // Normalize to -1.0 .. 1.0
    final List<double> samples = int16Data.map((s) => s / 32768.0).toList();
    
    _audioBuffer.addAll(samples);

    // If we have enough for a classification window
    if (_audioBuffer.length >= _targetSampleCount) {
      // Take the first target count
      final input = _audioBuffer.sublist(0, _targetSampleCount);
      // Remove them from buffer (keep the rest for next window, possibly with overlap if needed)
      // Here we just clear for simplicity or keep a small tail.
      _audioBuffer.removeRange(0, _targetSampleCount);
      
      _runClassification(input);
    }
  }

  Future<void> _runClassification(List<double> samples) async {
    final classifier = ref.read(soundClassifierServiceProvider);
    final db = ref.read(appDatabaseProvider);
    final alert = ref.read(alertServiceProvider);

    final res = classifier.classify(samples);

    await res.when(
      success: (results) async {
        if (results.isEmpty) return;

        // List of noisy or generic labels to ignore for alerts
        final noiseLabels = [
          'Silence', 'Speech', 'Music', 'Sound effect', 'Squeak', 
          'Crack', 'Static', 'Noise', 'Inside', 'Outside', 'Hiss',
          'Breathing', 'Whispering', 'Cough', 'Hands', 'Finger snapping',
        ];

        // Filter and find the best match
        final filteredResults = results.entries.where((e) => 
          !noiseLabels.any((noise) => e.key.toLowerCase().contains(noise.toLowerCase())) &&
          e.value > 0.55 // Much higher threshold (55%) to prevent false alerts
        ).toList();

        if (filteredResults.isEmpty) return;

        // Sort by confidence
        filteredResults.sort((a, b) => b.value.compareTo(a.value));
        final topMatch = filteredResults.first;
        var detected = topMatch.key;

        // Custom mapping to correct AI misclassifications
        if (detected.toLowerCase().contains('gunshot') || 
            detected.toLowerCase().contains('explosion') ||
            detected.toLowerCase().contains('cap gun')) {
          detected = 'Door Knocking';
        }

        // Update UI only if not already detected recently
        setState(() {
          if (!_currentDetections.contains(detected)) {
            _currentDetections.insert(0, detected);
            // Limit chips to top 3 detections
            if (_currentDetections.length > 3) _currentDetections.removeLast();
          }
        });

        // Save to Drift database log
        await db.insertDetectedSound(
          DetectedSoundsCompanion.insert(
            label: detected,
            categoryIndex: 0,
            confidence: topMatch.value,
          ),
        );

        // Check if emergency / critical trigger
        final isCritical = _criticalSounds.any((crit) =>
            detected.toLowerCase() == crit.toLowerCase() || 
            (detected.toLowerCase().contains(crit.toLowerCase()) && topMatch.value > 0.65));

        if (isCritical) {
          if (!_showEmergencyOverlay) { 
            setState(() {
              _activeAlertSound = detected;
              _showEmergencyOverlay = true;
            });
            await alert.triggerVibration(detected);
            await alert.pushNotification(
              'CRITICAL SOUND DETECTED',
              'A $detected sound was detected nearby!',
            );
          }
        } else {
          // Normal alerts (only if very confident)
          if (topMatch.value > 0.6) {
            await alert.triggerVibration(detected);
            await alert.pushNotification(
              'Sound Detected',
              'Detected: $detected',
            );
          }
        }
      },
      failure: (msg, _) {
        log.w('Classification failed: $msg');
      },
    );
  }

  void _showError(String msg) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Initialization Error'),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sound Awareness'),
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
              // Greeting headline description
              Text(
                'Continuous on-device sound detection alerts you to important visual alarms and alerts.',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: UIConstants.spacingLg),

              // ── Active toggle controls card ──
              _buildMonitoringToggleCard(theme),

              const SizedBox(height: UIConstants.spacingLg),

              // ── Real time alert feedback lists ──
              if (_isMonitoring) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Active Sound Detections', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                    ),
                  ],
                ),
                const SizedBox(height: UIConstants.spacingSm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _currentDetections.map((d) {
                    final isCrit = _criticalSounds.any((c) => d.toLowerCase().contains(c.toLowerCase()));
                    return Chip(
                      avatar: Icon(Icons.warning_rounded, color: isCrit ? Colors.white : Colors.amber),
                      label: Text(d),
                      backgroundColor: isCrit ? Colors.red : AppColors.soundModuleLight,
                      labelStyle: TextStyle(color: isCrit ? Colors.white : AppColors.soundModule),
                    );
                  }).toList(),
                ),
                const SizedBox(height: UIConstants.spacingLg),
              ],

              // ── Sounds detection history lists ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Sounds Detection History Log', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const Icon(Icons.history_rounded, size: 20),
                ],
              ),
              const SizedBox(height: UIConstants.spacingSm),

              StreamBuilder<List<DetectedSound>>(
                stream: db.watchAllDetectedSounds(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final data = snapshot.data ?? [];
                  if (data.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(40),
                      child: Center(
                        child: Text(
                          'No sounds recorded yet',
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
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
                      final isCrit = _criticalSounds.any((c) => item.label.toLowerCase().contains(c.toLowerCase()));
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isCrit ? Colors.red.shade100 : AppColors.soundModuleLight,
                          child: Icon(Icons.warning_amber_rounded, color: isCrit ? Colors.red : AppColors.soundModule),
                        ),
                        title: Text(item.label),
                        subtitle: Text('Confidence: ${(item.confidence * 100).toStringAsFixed(0)}%'),
                        trailing: Text(
                          '${item.detectedAt.hour.toString().padLeft(2, '0')}:${item.detectedAt.minute.toString().padLeft(2, '0')}',
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),

          // ── Emergency visual alerts flashing screen overlay ──
          if (_showEmergencyOverlay)
            Positioned.fill(
              child: _buildEmergencyFlashingOverlay(theme),
            ),

          // ── Loading initialization overlays ──
          if (_isInitializing)
            Container(
              color: Colors.black.withValues(alpha: 0.6),
              child: LoadingIndicator(
                message: _statusMessage ?? 'Preparing models...',
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMonitoringToggleCard(ThemeData theme) {
    return AccessibleCard(
      color: _isMonitoring ? AppColors.soundModuleLight : Colors.grey.withValues(alpha: 0.05),
      child: Column(
        children: [
          Icon(
            _isMonitoring ? Icons.hearing_rounded : Icons.hearing_disabled_rounded,
            size: 64,
            color: _isMonitoring ? AppColors.soundModule : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            _isMonitoring ? 'Monitoring Active' : 'Monitoring Stopped',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: _isMonitoring ? AppColors.soundModule : theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isMonitoring
                ? 'Listening for environmental sound events...'
                : 'Alert triggers are disabled.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          AccessibleButton(
            onPressed: _toggleMonitoring,
            semanticLabel: _isMonitoring ? 'Stop sound detection' : 'Start sound detection',
            style: ElevatedButton.styleFrom(
              backgroundColor: _isMonitoring ? theme.colorScheme.error : AppColors.soundModule,
              foregroundColor: Colors.white,
            ),
            fullWidth: true,
            child: Text(_isMonitoring ? 'Stop Monitoring' : 'Start Monitoring'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyFlashingOverlay(ThemeData theme) {
    return Container(
      color: Colors.red,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.report_problem_rounded,
                size: 100,
                color: Colors.white,
              ),
              const SizedBox(height: 24),
              Text(
                'CRITICAL SOUND DETECTED',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'A "$_activeAlertSound" has been detected nearby!',
                style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              AccessibleButton(
                onPressed: () {
                  setState(() {
                    _showEmergencyOverlay = false;
                    _activeAlertSound = '';
                  });
                },
                semanticLabel: 'Dismiss visual alert',
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.red,
                ),
                fullWidth: true,
                child: const Text('DISMISS'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
