import 'package:flutter/material.dart';

/// One destination in [FloatingNavBar].
class NavTab {
  const NavTab(this.icon, this.selectedIcon, this.label, this.tooltip);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String tooltip;
}

/// Pill-shaped floating navigation bar.
///
/// The selected destination expands into a gradient pill showing a larger
/// icon and its name; the others are compact round icon buttons.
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

  static const double _barHeight = 64;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 420);

    return ColoredBox(
      color: Colors.transparent,
      // Transparent: the app content scrolls behind the floating buttons.
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          // The label stays readable but never overflows at very large font sizes.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            // No bar background: the pill and the round buttons float on their
            // own shadows. The space is still reserved by the Scaffold, so the
            // buttons never cover any screen content.
            child: SizedBox(
              height: _barHeight,
              child: LayoutBuilder(
                builder: (context, c) {
                  final others = tabs.length - 1;
                  // Unselected circles shrink slightly on narrow screens so the
                  // selected pill always has room for its label.
                  final circle = ((c.maxWidth - 150) / others).clamp(44.0, _barHeight - 4);
                  final pillWidth = c.maxWidth - circle * others;
                  return Row(
                    children: [
                      for (var i = 0; i < tabs.length; i++)
                        _NavItem(
                          tab: tabs[i],
                          selected: i == index,
                          width: i == index ? pillWidth : circle,
                          height: _barHeight - 4,
                          dark: dark,
                          indicator: indicators[i],
                          duration: duration,
                          onTap: () => onSelect(i),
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
    required this.width,
    required this.height,
    required this.dark,
    required this.indicator,
    required this.duration,
    required this.onTap,
  });

  final NavTab tab;
  final bool selected;
  final double width;
  final double height;
  final bool dark;
  final Color? indicator;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = selected ? cs.onPrimary : cs.onSurfaceVariant;
    const curve = Curves.easeOutCubic;

    Widget icon = AnimatedScale(
      scale: selected ? 1.0 : 0.88,
      duration: duration,
      curve: curve,
      child: Icon(selected ? tab.selectedIcon : tab.icon, color: fg, size: 28),
    );
    if (indicator != null) {
      icon = Stack(
        clipBehavior: Clip.none,
        children: [
          icon,
          Positioned(
            right: -3,
            top: -2,
            child: _StatusDot(color: indicator!, ring: selected ? cs.primary : cs.surface),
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
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: duration,
            curve: curve,
            width: width,
            height: height,
            alignment: Alignment.center,
            child: AnimatedContainer(
              duration: duration,
              curve: curve,
              height: (width < height ? width : height) - 6,
              width: selected ? width - 6 : (width < height ? width : height) - 6,
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                gradient:
                    selected
                        ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [cs.primary, Color.lerp(cs.primary, cs.tertiary, 0.55)!],
                        )
                        : null,
                color:
                    selected
                        ? null
                        : (dark ? cs.surfaceContainerHighest : cs.surfaceContainerLowest),
                shadows:
                    selected
                        ? [
                          BoxShadow(
                            color: cs.primary.withValues(alpha: 0.40),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ]
                        : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: dark ? 0.5 : 0.13),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                type: MaterialType.transparency,
                // Content keeps its natural width while the pill animates; the
                // stadium shape clips it, so nothing overflows mid-transition.
                child: OverflowBox(
                  minWidth: 0,
                  maxWidth: double.infinity,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      icon,
                      // The label slides in only on the selected tab.
                      ClipRect(
                        child: AnimatedSize(
                          duration: duration,
                          curve: curve,
                          child:
                              selected
                                  ? Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: Text(
                                      tab.label,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.fade,
                                      style: TextStyle(
                                        color: fg,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  )
                                  : const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
            width: 12,
            height: 12,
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
