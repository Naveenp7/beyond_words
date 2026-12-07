import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../settings/providers/settings_providers.dart';
import '../engine/sound_categories.dart';
import '../services/sound_monitor.dart';

/// App-wide visual alert layer.
///
/// Critical sounds (fire alarm, siren, glass, screaming…) flash the whole
/// screen red until dismissed; other alerts slide in a banner for a few
/// seconds. Works on every tab.
class SoundAlertOverlay extends ConsumerStatefulWidget {
  const SoundAlertOverlay({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<SoundAlertOverlay> createState() => _SoundAlertOverlayState();
}

class _SoundAlertOverlayState extends ConsumerState<SoundAlertOverlay>
    with SingleTickerProviderStateMixin {
  SoundEvent? _critical;
  SoundEvent? _banner;
  Timer? _bannerTimer;
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _flash.dispose();
    super.dispose();
  }

  void _onAlert(SoundEvent e) {
    final settings = ref.read(settingsProvider);
    if (!settings.soundFlash) return;
    if (e.category.priority == SoundPriority.critical) {
      setState(() => _critical = e);
      if (!settings.reduceMotion) _flash.repeat(reverse: true);
    } else {
      _bannerTimer?.cancel();
      setState(() => _banner = e);
      _bannerTimer = Timer(const Duration(seconds: 6), () {
        if (mounted) setState(() => _banner = null);
      });
    }
  }

  void _dismissCritical() {
    _flash.stop();
    setState(() => _critical = null);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SoundEvent?>(soundMonitorProvider.select((s) => s.lastAlert), (prev, next) {
      if (next != null && next != prev) _onAlert(next);
    });

    final banner = _banner;
    final critical = _critical;
    return Stack(
      children: [
        widget.child,
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          left: 12,
          right: 12,
          top: banner == null ? -160 : MediaQuery.of(context).padding.top + 8,
          child:
              banner == null
                  ? const SizedBox.shrink()
                  : _AlertBanner(event: banner, onClose: () => setState(() => _banner = null)),
        ),
        if (critical != null)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _flash,
              builder:
                  (context, _) => Material(
                    color: Color.lerp(
                      const Color(0xFFB71C1C),
                      const Color(0xFFFF1744),
                      _flash.value,
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(critical.category.emoji, style: const TextStyle(fontSize: 96)),
                            const SizedBox(height: 16),
                            Text(
                              critical.category.name.toUpperCase(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Detected nearby at ${_hhmm(critical.time)}.\nCheck your surroundings now.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 48),
                            SizedBox(
                              width: double.infinity,
                              height: 64,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFFB71C1C),
                                  textStyle: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                onPressed: _dismissCritical,
                                child: const Text("I'M AWARE — DISMISS"),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ),
          ),
      ],
    );
  }
}

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.event, required this.onClose});
  final SoundEvent event;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final high = event.category.priority == SoundPriority.high;
    final mono = AppColors.isMono(context);
    final cs = Theme.of(context).colorScheme;
    final color =
        mono ? cs.inverseSurface : (high ? const Color(0xFFEF6C00) : const Color(0xFF3949AB));
    final fg = mono ? cs.onInverseSurface : Colors.white;
    return Material(
      elevation: 8,
      color: color,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(
          children: [
            Text(event.category.emoji, style: const TextStyle(fontSize: 34)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    event.category.name,
                    style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Heard nearby · ${_hhmm(event.time)}',
                    style: TextStyle(color: fg.withValues(alpha: 0.75), fontSize: 13),
                  ),
                ],
              ),
            ),
            IconButton(onPressed: onClose, icon: Icon(Icons.close_rounded, color: fg)),
          ],
        ),
      ),
    );
  }
}
