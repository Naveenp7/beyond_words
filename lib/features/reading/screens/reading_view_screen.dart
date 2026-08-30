import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/ui_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/reading_providers.dart';
import '../services/tts_service.dart';
import '../widgets/reading_controls.dart';

class ReadingViewScreen extends ConsumerStatefulWidget {
  const ReadingViewScreen({
    super.key,
    required this.text,
    this.title,
    this.sessionId,
  });

  final String text;
  final String? title;
  final int? sessionId;

  @override
  ConsumerState<ReadingViewScreen> createState() => _ReadingViewScreenState();
}

class _ReadingViewScreenState extends ConsumerState<ReadingViewScreen> {
  late ScrollController _scrollController;
  bool _isPlaying = false;
  int _currentWordStart = -1;
  int _currentWordEnd = -1;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _startTts() {
    final tts = ref.read(ttsServiceProvider);
    final prefs = ref.read(readingPreferencesProvider);

    tts.setCallbacks(
      onProgress: (start, end, word) {
        setState(() {
          _currentWordStart = start;
          _currentWordEnd = end;
        });
      },
      onCompletion: () {
        setState(() {
          _isPlaying = false;
          _currentWordStart = -1;
          _currentWordEnd = -1;
        });
      },
    );

    tts.speak(
      widget.text,
      rate: prefs.readingSpeed,
    );

    setState(() {
      _isPlaying = true;
    });
  }

  void _pauseTts() {
    ref.read(ttsServiceProvider).pause();
    setState(() {
      _isPlaying = false;
    });
  }

  void _stopTts() {
    ref.read(ttsServiceProvider).stop();
    setState(() {
      _isPlaying = false;
      _currentWordStart = -1;
      _currentWordEnd = -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(readingPreferencesProvider);
    final theme = Theme.of(context);

    // Dynamic background and text colors based on ReadingTheme setting
    final bgColor = switch (prefs.readingTheme) {
      ReadingTheme.light => AppColors.backgroundLight,
      ReadingTheme.dark => AppColors.backgroundDark,
      ReadingTheme.sepia => AppColors.sepiaBackground,
    };

    final textColor = switch (prefs.readingTheme) {
      ReadingTheme.light => AppColors.textPrimaryLight,
      ReadingTheme.dark => AppColors.textPrimaryDark,
      ReadingTheme.sepia => AppColors.sepiaText,
    };

    final textStyle = TextStyle(
      fontFamily: prefs.fontFamily,
      fontSize: prefs.fontSize,
      height: prefs.lineHeight,
      letterSpacing: prefs.letterSpacing,
      wordSpacing: prefs.wordSpacing,
      color: textColor,
    );

    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: bgColor,
        appBarTheme: AppBarTheme(
          backgroundColor: bgColor,
          foregroundColor: textColor,
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title ?? 'Reading Room'),
          actions: [
            IconButton(
              icon: const Icon(Icons.text_format_rounded),
              tooltip: 'Text preferences',
              onPressed: () => _showPreferences(context),
            ),
          ],
        ),
        body: Stack(
          children: [
            // ── Main scrollable text content ──
            Positioned.fill(
              child: SafeArea(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                  child: Focus(
                    autofocus: true,
                    child: _buildStyledText(textStyle),
                  ),
                ),
              ),
            ),

            // ── Draggable Focus Ruler Overlay ──
            if (prefs.showReadingRuler)
              Positioned(
                left: 0,
                right: 0,
                top: prefs.readingRulerPosition,
                child: _buildDraggableRuler(prefs),
              ),

            // ── Bottom Playback Control Bar ──
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: _buildAudioControlPanel(bgColor, textColor, theme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStyledText(TextStyle textStyle) {
    if (_currentWordStart == -1 || _currentWordEnd == -1) {
      return Text(widget.text, style: textStyle);
    }

    // Parse text to apply active speech highlights
    final textBefore = widget.text.substring(0, _currentWordStart);
    final highlightedWord = widget.text.substring(_currentWordStart, _currentWordEnd);
    final textAfter = widget.text.substring(_currentWordEnd);

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: textBefore),
          TextSpan(
            text: highlightedWord,
            style: textStyle.copyWith(
              backgroundColor: Colors.amber.withValues(alpha: 0.5),
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(text: textAfter),
        ],
      ),
      style: textStyle,
    );
  }

  Widget _buildDraggableRuler(ReadingPreferencesState prefs) {
    return GestureDetector(
      onVerticalDragUpdate: (details) {
        final screenHeight = MediaQuery.of(context).size.height;
        final newPos = (prefs.readingRulerPosition + details.delta.dy)
            .clamp(100.0, screenHeight - 200.0);
        ref
            .read(readingPreferencesProvider.notifier)
            .updateReadingRulerPosition(newPos);
      },
      child: Semantics(
        label: 'Reading focus ruler. Drag up or down to align with active line.',
        child: Container(
          height: prefs.readingRulerHeight,
          decoration: BoxDecoration(
            color: Colors.yellow.withValues(alpha: 0.25),
            border: const Border.symmetric(
              horizontal: BorderSide(color: Colors.amber, width: 2),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAudioControlPanel(Color bgColor, Color textColor, ThemeData theme) {
    return Card(
      elevation: UIConstants.elevationLg,
      color: theme.brightness == Brightness.dark
          ? AppColors.surfaceDarkElevated
          : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(UIConstants.radiusLg),
        side: BorderSide(
          color: textColor.withValues(alpha: 0.1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: UIConstants.spacingMd,
          vertical: UIConstants.spacingSm,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: const Icon(Icons.replay_10_rounded),
              tooltip: 'Rewind',
              color: textColor,
              onPressed: () {}, // future implementation for offset shifts
            ),
            IconButton(
              icon: Icon(
                _isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                size: 48,
              ),
              color: theme.colorScheme.primary,
              tooltip: _isPlaying ? 'Pause' : 'Play',
              onPressed: _isPlaying ? _pauseTts : _startTts,
            ),
            IconButton(
              icon: const Icon(Icons.stop_circle_rounded),
              iconSize: 32,
              color: theme.colorScheme.error,
              tooltip: 'Stop',
              onPressed: _stopTts,
            ),
          ],
        ),
      ),
    );
  }

  void _showPreferences(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const ReadingControls(),
    );
  }
}
