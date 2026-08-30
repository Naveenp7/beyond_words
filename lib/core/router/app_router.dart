import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/ai/screens/ai_chat_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/reading/screens/reading_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/sound/screens/sound_screen.dart';
import '../../features/speech/screens/speech_screen.dart';
import '../services/audio_recorder_provider.dart';
import 'route_names.dart';

part 'app_router.g.dart';

/// Provides the GoRouter instance to the app.
///
/// Using Riverpod to manage the router allows future features like:
/// - Auth-based redirects
/// - Deep link handling
/// - Route guards based on app state
@riverpod
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: RouteNames.homePath,
    debugLogDiagnostics: true,
    routes: [
      // ── Shell route with bottom navigation ──
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _ScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          // ── Home Tab ──
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.homePath,
                name: RouteNames.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),

          // ── Speech Tab ──
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.speechPath,
                name: RouteNames.speech,
                builder: (context, state) => const SpeechScreen(),
              ),
            ],
          ),

          // ── Reading Tab ──
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.readingPath,
                name: RouteNames.reading,
                builder: (context, state) => const ReadingScreen(),
              ),
            ],
          ),

          // ── Sound Tab ──
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.soundPath,
                name: RouteNames.sound,
                builder: (context, state) => const SoundScreen(),
              ),
            ],
          ),

          // ── AI Tab ──
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.aiPath,
                name: RouteNames.ai,
                builder: (context, state) => const AiChatScreen(),
              ),
            ],
          ),
        ],
      ),

      // ── Settings (full-screen route, outside bottom nav) ──
      GoRoute(
        path: RouteNames.settingsPath,
        name: RouteNames.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}

/// Scaffold wrapper that provides the bottom navigation bar.
///
/// Uses [StatefulNavigationShell] to maintain state across tabs
/// (e.g., scroll position, form state) when switching.
class _ScaffoldWithNavBar extends ConsumerWidget {
  const _ScaffoldWithNavBar({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) async {
          // Stop any active microphone usage when switching tabs
          // to prevent hardware resource locks.
          if (index != navigationShell.currentIndex) {
            try {
              await ref.read(audioRecorderProvider).stop();
            } catch (_) {}
          }

          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
            tooltip: 'Home dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic_outlined),
            selectedIcon: Icon(Icons.mic_rounded),
            label: 'Speech',
            tooltip: 'Speech assistant for live captions',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories_rounded),
            label: 'Reading',
            tooltip: 'Reading assistant for text processing',
          ),
          NavigationDestination(
            icon: Icon(Icons.hearing_outlined),
            selectedIcon: Icon(Icons.hearing_rounded),
            label: 'Sound',
            tooltip: 'Sound awareness for environmental alerts',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy_rounded),
            label: 'AI',
            tooltip: 'AI assistant for text understanding',
          ),
        ],
      ),
    );
  }
}

/// Temporary placeholder screen for modules not yet implemented.

