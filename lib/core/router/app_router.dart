import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai/screens/ai_chat_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/reading/screens/reading_screen.dart';
import '../../features/settings/providers/settings_providers.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/sound/screens/sound_screen.dart';
import '../../features/sound/services/sound_monitor.dart';
import '../../features/speech/screens/speech_screen.dart';
import '../../features/speech/services/live_caption_controller.dart';
import 'route_names.dart';

final _rootKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: RouteNames.homePath,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _ScaffoldWithNavBar(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.homePath,
              name: RouteNames.home,
              builder: (_, __) => const HomeScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.speechPath,
              name: RouteNames.speech,
              builder: (_, __) => const SpeechScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.soundPath,
              name: RouteNames.sound,
              builder: (_, __) => const SoundScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.readingPath,
              name: RouteNames.reading,
              builder: (_, __) => const ReadingScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.aiPath,
              name: RouteNames.ai,
              builder: (_, __) => const AiChatScreen(),
            ),
          ]),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: RouteNames.settingsPath,
        name: RouteNames.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
    ],
  );
});

class _ScaffoldWithNavBar extends ConsumerWidget {
  const _ScaffoldWithNavBar({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(liveCaptionProvider.select((s) => s.isActive));
    final sound = ref.watch(soundMonitorProvider.select((s) => s.isActive));
    final haptics = ref.watch(settingsProvider.select((s) => s.haptics));

    Widget dot(Widget icon, bool on, Color color) => on
        ? Badge(
            smallSize: 9,
            backgroundColor: color,
            child: icon,
          )
        : icon;

    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) {
          if (haptics) HapticFeedback.selectionClick();
          shell.goBranch(index, initialLocation: index == shell.currentIndex);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: dot(const Icon(Icons.translate_outlined), live, Colors.redAccent),
            selectedIcon: dot(const Icon(Icons.translate_rounded), live, Colors.redAccent),
            label: 'Live',
            tooltip: 'Live speech captions and translation',
          ),
          NavigationDestination(
            icon: dot(const Icon(Icons.hearing_outlined), sound, Colors.green),
            selectedIcon: dot(const Icon(Icons.hearing_rounded), sound, Colors.green),
            label: 'Sounds',
            tooltip: 'Sound awareness alerts',
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: 'Read',
            tooltip: 'Reading assistant',
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome_rounded),
            label: 'AI',
            tooltip: 'AI assistant',
          ),
        ],
      ),
    );
  }
}
