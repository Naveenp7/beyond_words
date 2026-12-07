import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/router/route_names.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../../settings/providers/settings_providers.dart';
import '../engine/sound_categories.dart';
import '../services/sound_monitor.dart';

class SoundScreen extends ConsumerStatefulWidget {
  const SoundScreen({super.key});

  @override
  ConsumerState<SoundScreen> createState() => _SoundScreenState();
}

class _SoundScreenState extends ConsumerState<SoundScreen> with WidgetsBindingObserver {
  bool? _notificationsOk;
  bool? _batteryOk;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshChecks();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshChecks();
  }

  Future<void> _refreshChecks() async {
    final n = await NotificationService.instance.areEnabled();
    final b = await ref.read(soundMonitorProvider.notifier).isBatteryOptimizationIgnored;
    if (mounted)
      setState(() {
        _notificationsOk = n;
        _batteryOk = b;
      });
  }

  Future<void> _toggle() async {
    final monitor = ref.read(soundMonitorProvider.notifier);
    if (ref.read(settingsProvider).haptics) HapticFeedback.mediumImpact();
    if (ref.read(soundMonitorProvider).isActive) {
      await monitor.stop();
      return;
    }
    final r = await monitor.start();
    if (!mounted) return;
    switch (r) {
      case StartResult.micDenied:
        final permanently = await Permission.microphone.isPermanentlyDenied;
        if (!mounted) return;
        showAppSnack(
          context,
          permanently
              ? 'Microphone is blocked. Enable it in App settings.'
              : 'Microphone permission is required for sound awareness.',
          icon: Icons.mic_off_rounded,
        );
        if (permanently) await openAppSettings();
      case StartResult.failed:
        showAppSnack(
          context,
          'Could not start: ${ref.read(soundMonitorProvider).error}',
          icon: Icons.error_outline,
        );
      case StartResult.started:
        await _refreshChecks();
        if (_batteryOk == false && mounted) _showBatteryTip();
    }
  }

  void _showBatteryTip() {
    showDialog<void>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            icon: const Icon(Icons.battery_saver_rounded, size: 40),
            title: const Text('Keep alerts running'),
            content: const Text(
              'To keep listening when the screen is off, allow Beyond Words to run '
              'without battery restrictions.\n\nOn Xiaomi/Redmi phones also enable '
              '"Autostart" and set Battery saver to "No restrictions" for this app.',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Later')),
              FilledButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await ref.read(soundMonitorProvider.notifier).requestBatteryExemption();
                  await _refreshChecks();
                },
                child: const Text('Allow'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(soundMonitorProvider);
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('Sound Awareness'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => context.pushNamed(RouteNames.settings),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          _HeroCard(state: state, onToggle: _toggle),
          if (state.status == SoundMonitorStatus.listening ||
              state.status == SoundMonitorStatus.paused) ...[
            const SizedBox(height: 12),
            _HearingNow(state: state),
          ],
          if (_notificationsOk == false || _batteryOk == false) ...[
            const SizedBox(height: 12),
            _SetupCard(
              notificationsOk: _notificationsOk ?? true,
              batteryOk: _batteryOk ?? true,
              onFixNotifications: () async {
                await NotificationService.instance.requestPermission();
                if (!(await NotificationService.instance.areEnabled())) {
                  await openAppSettings();
                }
                await _refreshChecks();
              },
              onFixBattery: () async {
                await ref.read(soundMonitorProvider.notifier).requestBatteryExemption();
                await _refreshChecks();
              },
            ),
          ],
          const SizedBox(height: 12),
          _WatchCard(
            onTest: () async {
              await NotificationService.instance.requestPermission();
              await NotificationService.instance.showTestAlert();
              if (context.mounted) {
                showAppSnack(
                  context,
                  'Test alert sent — check your phone and watch',
                  icon: Icons.watch_rounded,
                );
              }
            },
          ),
          SectionTitle(
            'Sensitivity',
            action: Text(
              const ['Fewer alerts', 'Balanced', 'Catch quiet sounds'][settings.soundSensitivity],
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('Low')),
              ButtonSegment(value: 1, label: Text('Balanced')),
              ButtonSegment(value: 2, label: Text('High')),
            ],
            selected: {settings.soundSensitivity},
            onSelectionChanged:
                (s) => ref.read(settingsProvider.notifier).setSoundSensitivity(s.first),
          ),
          SectionTitle(
            'Alert me about',
            action: Text(
              '${SoundCategories.all.length - settings.soundDisabledCategories.length}/${SoundCategories.all.length} on',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          _CategoryGrid(disabled: settings.soundDisabledCategories),
          const _HistorySection(),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.state, required this.onToggle});
  final SoundMonitorState state;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final listening = state.status == SoundMonitorStatus.listening;
    final paused = state.status == SoundMonitorStatus.paused;
    final starting = state.status == SoundMonitorStatus.starting;
    final active = state.isActive;
    final color = AppColors.feature(
      context,
      paused ? Colors.blueGrey : (active ? const Color(0xFF2E7D32) : AppColors.soundModule),
    );
    final onColor = AppColors.isMono(context) ? cs.surface : Colors.white;
    final level = ((state.dbfs + 70) / 55).clamp(0.0, 1.0);

    final (title, subtitle) = switch (state.status) {
      SoundMonitorStatus.listening => (
        'Listening for sounds',
        'Runs in the background, even with the screen off. Alerts go to your phone and smartwatch.',
      ),
      SoundMonitorStatus.paused => (
        'Paused for Live Translate',
        'Sound alerts resume automatically when you stop live captions.',
      ),
      SoundMonitorStatus.starting => ('Starting…', 'Preparing the on-device sound model.'),
      SoundMonitorStatus.error => ('Could not start', state.error ?? 'Unknown error'),
      SoundMonitorStatus.stopped => (
        'Sound alerts are off',
        'Turn on to be alerted about alarms, doorbells, knocks, babies crying, people speaking and more.',
      ),
    };

    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      color: AppColors.container(context, color),
      borderColor: color.withValues(alpha: 0.35),
      child: Column(
        children: [
          SizedBox(
            width: 150,
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (listening)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 96 + 54 * level,
                    height: 96 + 54 * level,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.12 + 0.1 * level),
                    ),
                  ),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? color : cs.surfaceContainerHighest,
                  ),
                  child:
                      starting
                          ? Padding(
                            padding: const EdgeInsets.all(30),
                            child: CircularProgressIndicator(color: onColor, strokeWidth: 3),
                          )
                          : Icon(
                            paused
                                ? Icons.pause_rounded
                                : (active ? Icons.hearing_rounded : Icons.hearing_disabled_rounded),
                            size: 48,
                            color: active ? onColor : cs.onSurfaceVariant,
                          ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: t.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          if (active && state.alertCount > 0) ...[
            const SizedBox(height: 10),
            StatusPill(
              label: '${state.alertCount} alert${state.alertCount == 1 ? '' : 's'} this session',
              color: color,
              icon: Icons.notifications_active_rounded,
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: active ? cs.error : color,
                foregroundColor: onColor,
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: starting ? null : onToggle,
              icon: Icon(active ? Icons.stop_circle_outlined : Icons.play_arrow_rounded),
              label: Text(active ? 'Stop listening' : 'Start listening'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HearingNow extends StatelessWidget {
  const _HearingNow({required this.state});
  final SoundMonitorState state;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final quiet = state.dbfs < -60 || state.topSounds.isEmpty;
    final db = state.dbfs.clamp(-90, 0).round();
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Hearing now',
                style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Icon(Icons.graphic_eq_rounded, size: 18, color: cs.primary),
              const SizedBox(width: 4),
              Text('$db dB', style: t.textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: 10),
          if (state.status == SoundMonitorStatus.paused)
            Text(
              'Microphone is in use by Live Translate.',
              style: t.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            )
          else if (quiet)
            Text(
              'It is quiet around you.',
              style: t.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            )
          else
            ...state.topSounds.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 130,
                      child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: e.value.clamp(0.0, 1.0),
                          minHeight: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${(e.value * 100).round()}%',
                        textAlign: TextAlign.end,
                        style: t.textTheme.labelMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SetupCard extends StatelessWidget {
  const _SetupCard({
    required this.notificationsOk,
    required this.batteryOk,
    required this.onFixNotifications,
    required this.onFixBattery,
  });
  final bool notificationsOk;
  final bool batteryOk;
  final VoidCallback onFixNotifications;
  final VoidCallback onFixBattery;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SurfaceCard(
      color: cs.errorContainer.withValues(alpha: 0.5),
      borderColor: cs.error.withValues(alpha: 0.3),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          if (!notificationsOk)
            ListTile(
              leading: Icon(Icons.notifications_off_rounded, color: cs.error),
              title: const Text('Notifications are off'),
              subtitle: const Text('Needed for phone and smartwatch alerts'),
              trailing: FilledButton.tonal(onPressed: onFixNotifications, child: const Text('Fix')),
            ),
          if (!batteryOk)
            ListTile(
              leading: Icon(Icons.battery_alert_rounded, color: cs.error),
              title: const Text('Battery optimisation is on'),
              subtitle: const Text('Android may stop listening when the screen is off'),
              trailing: FilledButton.tonal(onPressed: onFixBattery, child: const Text('Fix')),
            ),
        ],
      ),
    );
  }
}

class _WatchCard extends StatelessWidget {
  const _WatchCard({required this.onTest});
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return SurfaceCard(
      onTap: () => _showWatchHelp(context),
      child: Row(
        children: [
          const IconBadge(icon: Icons.watch_rounded, color: Color(0xFF5E35B1)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smartwatch alerts',
                  style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Alerts are mirrored to your Bluetooth watch. Tap for setup help.',
                  style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(onPressed: onTest, child: const Text('Test')),
        ],
      ),
    );
  }

  void _showWatchHelp(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (ctx) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Get alerts on your watch', style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  const _Step(
                    n: 1,
                    text:
                        'Pair your watch with this phone over Bluetooth using its companion app (Wear OS, Galaxy Wearable, Mi Fitness, Zepp, NoiseFit, boAt Crest…).',
                  ),
                  const _Step(
                    n: 2,
                    text:
                        'In the companion app open Notifications and switch ON "Beyond Words" (some apps call it "App alerts").',
                  ),
                  const _Step(
                    n: 3,
                    text:
                        'Keep this phone\'s notifications for Beyond Words enabled and do not mute the "Sound alerts" channels.',
                  ),
                  const _Step(
                    n: 4,
                    text: 'Press "Test" — the watch should vibrate and show "🔔 Doorbell".',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tip: critical sounds (fire alarm, siren) use a long, strong vibration pattern so you can tell them apart on your wrist.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.text});
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: cs.primary,
            foregroundColor: cs.onPrimary,
            child: Text('$n', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _CategoryGrid extends ConsumerWidget {
  const _CategoryGrid({required this.disabled});
  final Set<String> disabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth > 520 ? 3 : 2;
        final w = (c.maxWidth - (cols - 1) * 8) / cols;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              SoundCategories.all.map((cat) {
                final on = !disabled.contains(cat.id);
                final critical = cat.isCritical;
                return SizedBox(
                  width: w,
                  child: Material(
                    color:
                        on
                            ? (critical
                                ? AppColors.container(context, AppColors.critical)
                                : cs.secondaryContainer.withValues(alpha: 0.6))
                            : cs.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color:
                            on
                                ? (critical
                                    ? AppColors.critical.withValues(alpha: 0.4)
                                    : cs.secondary.withValues(alpha: 0.3))
                                : cs.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(settingsProvider.notifier).setSoundCategoryEnabled(cat.id, !on);
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        child: Row(
                          children: [
                            Opacity(
                              opacity: on ? 1 : 0.4,
                              child: Text(cat.emoji, style: const TextStyle(fontSize: 22)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cat.name,
                                maxLines: 2,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: on ? cs.onSurface : cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Icon(
                              on ? Icons.check_circle_rounded : Icons.circle_outlined,
                              size: 20,
                              color:
                                  on ? (critical ? AppColors.critical : cs.secondary) : cs.outline,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
        );
      },
    );
  }
}

class _HistorySection extends ConsumerWidget {
  const _HistorySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    final t = Theme.of(context);
    return StreamBuilder<List<DetectedSound>>(
      stream: db.watchRecentDetectedSounds(limit: 60),
      builder: (context, snap) {
        final items = snap.data ?? const <DetectedSound>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              'Recent alerts',
              action:
                  items.isEmpty
                      ? null
                      : TextButton(
                        onPressed: () => db.clearDetectedSounds(),
                        child: const Text('Clear'),
                      ),
            ),
            if (items.isEmpty)
              const SurfaceCard(
                child: EmptyHint(
                  icon: Icons.notifications_none_rounded,
                  title: 'No alerts yet',
                  message: 'Detected sounds will appear here with the time they happened.',
                ),
              )
            else
              SurfaceCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      _HistoryTile(item: items[i]),
                      if (i != items.length - 1)
                        Divider(
                          indent: 68,
                          color: t.colorScheme.outlineVariant.withValues(alpha: 0.3),
                        ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.item});
  final DetectedSound item;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final idx = item.categoryIndex;
    final cat = idx >= 0 && idx < SoundCategories.all.length ? SoundCategories.all[idx] : null;
    final d = item.detectedAt;
    final now = DateTime.now();
    final sameDay = d.year == now.year && d.month == now.month && d.day == now.day;
    final time =
        '${sameDay ? '' : '${d.day}/${d.month} '}${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    final crit = cat?.isCritical ?? false;
    return ListTile(
      leading: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color:
              crit
                  ? AppColors.container(context, AppColors.critical)
                  : t.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(cat?.emoji ?? '🔊', style: const TextStyle(fontSize: 22)),
      ),
      title: Text(cat?.name ?? item.label),
      subtitle: Text(
        '${item.label == cat?.name ? '' : '${item.label} · '}${(item.confidence * 100).round()}% sure',
      ),
      trailing: Text(time, style: t.textTheme.labelMedium),
    );
  }
}
