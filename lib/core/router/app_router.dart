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
import 'floating_nav_bar.dart';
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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.homePath,
                name: RouteNames.home,
                builder: (_, __) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.speechPath,
                name: RouteNames.speech,
                builder: (_, __) => const SpeechScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.soundPath,
                name: RouteNames.sound,
                builder: (_, __) => const SoundScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.readingPath,
                name: RouteNames.reading,
                builder: (_, __) => const ReadingScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.aiPath,
                name: RouteNames.ai,
                builder: (_, __) => const AiChatScreen(),
              ),
            ],
          ),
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

const _tabs = [
  NavTab(Icons.home_outlined, Icons.home_rounded, 'Home', 'Home'),
  NavTab(
    Icons.translate_outlined,
    Icons.translate_rounded,
    'Live',
    'Live speech captions and translation',
  ),
  NavTab(Icons.hearing_outlined, Icons.hearing_rounded, 'Sounds', 'Sound awareness alerts'),
  NavTab(Icons.auto_stories_outlined, Icons.auto_stories_rounded, 'Read', 'Reading assistant'),
  NavTab(Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'AI', 'AI assistant'),
];

class _ScaffoldWithNavBar extends ConsumerWidget {
  const _ScaffoldWithNavBar({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(liveCaptionProvider.select((s) => s.isActive));
    final sound = ref.watch(soundMonitorProvider.select((s) => s.isActive));
    final haptics = ref.watch(settingsProvider.select((s) => s.haptics));
    final reduceMotion = ref.watch(settingsProvider.select((s) => s.reduceMotion));

    return Scaffold(
      // Content runs to the bottom edge and scrolls behind the floating
      // buttons; each screen adds MediaQuery bottom padding so nothing is
      // ever hidden under them.
      extendBody: true,
      body: shell,
      bottomNavigationBar: FloatingNavBar(
        tabs: _tabs,
        index: shell.currentIndex,
        reduceMotion: reduceMotion,
        indicators: {1: live ? Colors.redAccent : null, 2: sound ? const Color(0xFF2EC27E) : null},
        onSelect: (index) {
          if (haptics) HapticFeedback.selectionClick();
          shell.goBranch(index, initialLocation: index == shell.currentIndex);
        },
      ),
    );
  }
}
