import 'package:flutter/material.dart';

/// One destination in [FloatingNavBar].
class NavTab {
  const NavTab(this.icon, this.selectedIcon, this.label, this.tooltip);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String tooltip;
}

/// Floating, rounded navigation bar with a sliding gradient pill.
///
/// [indicators] maps a tab index to a status-dot colour (null = no dot), used
/// to show features that keep running in the background.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onSelect,
    this.indicators = const {},
    this.reduceMotion = false,
  });

  final List<NavTab> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final Map<int, Color?> indicators;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 380);
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [cs.primary, Color.lerp(cs.primary, cs.tertiary, 0.55)!],
    );

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          // Labels stay readable but never overflow at very large font sizes.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            child: Container(
              height: 72,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.35)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.45 : 0.10),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth / tabs.length;
                  return Stack(
                    children: [
                      AnimatedPositioned(
                        duration: duration,
                        curve: Curves.easeOutBack,
                        left: w * index + 3,
                        top: 0,
                        bottom: 0,
                        width: w - 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: gradient,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: cs.primary.withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < tabs.length; i++)
                            Expanded(
                              child: _NavItem(
                                tab: tabs[i],
                                selected: i == index,
                                indicator: indicators[i],
                                duration: duration,
                                onTap: () => onSelect(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.selected,
    required this.indicator,
    required this.duration,
    required this.onTap,
  });

  final NavTab tab;
  final bool selected;
  final Color? indicator;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = selected ? cs.onPrimary : cs.onSurfaceVariant;

    Widget icon = AnimatedScale(
      scale: selected ? 1.12 : 1.0,
      duration: duration,
      curve: Curves.easeOutBack,
      child: Icon(selected ? tab.selectedIcon : tab.icon, color: fg, size: 24),
    );
    if (indicator != null) {
      icon = Stack(
        clipBehavior: Clip.none,
        children: [
          icon,
          Positioned(
            right: -4,
            top: -3,
            child: _StatusDot(
              color: indicator!,
              ring: selected ? cs.primary : cs.surfaceContainerHigh,
            ),
          ),
        ],
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: tab.tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tab.tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: duration,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.1,
                  color: fg,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  letterSpacing: 0.1,
                ),
                child: Text(tab.label, maxLines: 1, softWrap: false, overflow: TextOverflow.fade),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small pulsing dot showing that a feature is running in the background.
class _StatusDot extends StatefulWidget {
  const _StatusDot({required this.color, required this.ring});
  final Color color;
  final Color ring;

  @override
  State<_StatusDot> createState() => _StatusDotState();
}

class _StatusDotState extends State<_StatusDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder:
          (_, __) => Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: widget.color,
              shape: BoxShape.circle,
              border: Border.all(color: widget.ring, width: 2),
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(alpha: 0.25 + 0.45 * _c.value),
                  blurRadius: 4 + 6 * _c.value,
                ),
              ],
            ),
          ),
    );
  }
}
