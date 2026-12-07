import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/languages.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/utils/result.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../../ai/services/ai_service.dart';
import '../providers/reading_providers.dart';

/// Distraction-free reader with sentence-by-sentence read-aloud.
class ReadingViewScreen extends ConsumerStatefulWidget {
  const ReadingViewScreen({super.key, required this.text, this.title, this.entryId});

  final String text;
  final String? title;
  final int? entryId;

  @override
  ConsumerState<ReadingViewScreen> createState() => _ReadingViewScreenState();
}

class _Sentence {
  const _Sentence(this.start, this.end);
  final int start;
  final int end;
}

class _ReadingViewScreenState extends ConsumerState<ReadingViewScreen> {
  late String _text;
  late List<_Sentence> _sentences;
  late String _lang;
  final _scroll = ScrollController();
  final List<TapGestureRecognizer> _recognizers = [];

  int _current = -1;
  int _wordStart = -1;
  int _wordEnd = -1;
  bool _playing = false;
  int _playToken = 0;

  @override
  void initState() {
    super.initState();
    _setText(widget.text);
  }

  void _setText(String text) {
    _text = text;
    _sentences = _split(text);
    _lang = AppLanguages.detect(text).code;
  }

  @override
  void dispose() {
    _playToken++;
    ref.read(ttsServiceProvider).stop();
    for (final r in _recognizers) {
      r.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  static List<_Sentence> _split(String text) {
    final out = <_Sentence>[];
    final re = RegExp(r'[^.!?।\n]+[.!?।]*["”’)]*\s*|\n+');
    for (final m in re.allMatches(text)) {
      if (text.substring(m.start, m.end).trim().isEmpty) continue;
      out.add(_Sentence(m.start, m.end));
    }
    if (out.isEmpty && text.trim().isNotEmpty) out.add(_Sentence(0, text.length));
    return out;
  }

  // ── Playback ──

  Future<void> _play({int? from}) async {
    if (_sentences.isEmpty) return;
    final token = ++_playToken;
    final tts = ref.read(ttsServiceProvider);
    setState(() {
      _playing = true;
      _current = (from ?? (_current < 0 ? 0 : _current)).clamp(0, _sentences.length - 1);
    });
    while (mounted && token == _playToken && _current < _sentences.length) {
      final s = _sentences[_current];
      final sentence = _text.substring(s.start, s.end);
      _scrollToCurrent();
      tts.onProgress = (a, b) {
        if (mounted && token == _playToken) {
          setState(() {
            _wordStart = s.start + a;
            _wordEnd = s.start + b;
          });
        }
      };
      final prefs = ref.read(readingPreferencesProvider);
      await tts.speak(sentence, langCode: _lang, rate: prefs.readingSpeed, pitch: prefs.pitch);
      if (!mounted || token != _playToken) return;
      if (_current >= _sentences.length - 1) break;
      setState(() {
        _current++;
        _wordStart = _wordEnd = -1;
      });
    }
    if (mounted && token == _playToken) {
      setState(() {
        _playing = false;
        _wordStart = _wordEnd = -1;
      });
    }
  }

  Future<void> _pause() async {
    _playToken++;
    await ref.read(ttsServiceProvider).stop();
    if (mounted) setState(() => _playing = false);
  }

  void _jump(int delta) {
    if (_sentences.isEmpty) return;
    final next = ((_current < 0 ? 0 : _current) + delta).clamp(0, _sentences.length - 1);
    if (_playing) {
      ref.read(ttsServiceProvider).stop();
      _play(from: next);
    } else {
      setState(() => _current = next);
      _scrollToCurrent();
    }
  }

  void _scrollToCurrent() {
    if (!_scroll.hasClients || _current < 0 || _text.isEmpty) return;
    final frac = _sentences[_current].start / _text.length;
    final target = (_scroll.position.maxScrollExtent * frac - 80).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(target, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  // ── AI tools ──

  Future<void> _runAi(String title, Future<Result<String>> Function(AIService) fn) async {
    final ai = ref.read(aiServiceProvider);
    if (!ai.isConfigured) {
      showAppSnack(context, 'Add an AI key in Settings → AI to use this.');
      return;
    }
    await _pause();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (ctx) => _AiResultSheet(
            title: title,
            future: fn(ai),
            onOpenAsDocument: (text) {
              Navigator.pop(ctx);
              setState(() {
                _setText(text);
                _current = -1;
                for (final r in _recognizers) {
                  r.dispose();
                }
                _recognizers.clear();
              });
            },
          ),
    );
  }

  Future<void> _translate() async {
    final code = await showLanguagePicker(context, selected: _lang, title: 'Translate into');
    if (code == null || !mounted) return;
    await _runAi('Translation · ${AppLanguages.nameOf(code)}', (ai) => ai.translate(_text, code));
  }

  Future<void> _edit() async {
    final controller = TextEditingController(text: _text);
    final edited = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder:
          (ctx) => Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Edit text', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(controller: controller, minLines: 8, maxLines: 16),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, controller.text),
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ),
    );
    if (edited == null || edited.trim().isEmpty || !mounted) return;
    await _pause();
    setState(() {
      _setText(edited.trim());
      _current = -1;
    });
    if (widget.entryId != null) {
      await ref.read(appDatabaseProvider).updateOcrText(widget.entryId!, edited.trim());
    }
  }

  // ── Rendering ──

  List<InlineSpan> _buildSpans(ReadingPreferencesState p, Color highlight, Color wordColor) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (var i = 0; i < _sentences.length; i++) {
      final s = _sentences[i];
      if (s.start > cursor) spans.add(TextSpan(text: _text.substring(cursor, s.start)));
      final rec =
          TapGestureRecognizer()
            ..onTap = () {
              HapticFeedback.selectionClick();
              if (_playing) {
                ref.read(ttsServiceProvider).stop();
                _play(from: i);
              } else {
                setState(() => _current = i);
              }
            };
      _recognizers.add(rec);
      final isCurrent = i == _current;
      final bg = isCurrent ? highlight : null;

      if (isCurrent && _wordStart >= s.start && _wordEnd <= s.end && _wordEnd > _wordStart) {
        spans.add(
          TextSpan(
            recognizer: rec,
            style: TextStyle(backgroundColor: bg),
            children: [
              ..._words(_text.substring(s.start, _wordStart), p.bionicReading),
              TextSpan(
                text: _text.substring(_wordStart, _wordEnd),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                  decorationThickness: 2.5,
                  decorationColor: wordColor,
                ),
              ),
              ..._words(_text.substring(_wordEnd, s.end), p.bionicReading),
            ],
          ),
        );
      } else {
        spans.add(
          TextSpan(
            recognizer: rec,
            style: TextStyle(backgroundColor: bg),
            children: _words(_text.substring(s.start, s.end), p.bionicReading),
          ),
        );
      }
      cursor = s.end;
    }
    if (cursor < _text.length) spans.add(TextSpan(text: _text.substring(cursor)));
    return spans;
  }

  /// Bionic reading: bold the first half of each word to guide the eye.
  List<InlineSpan> _words(String chunk, bool bionic) {
    if (!bionic || chunk.isEmpty) return [TextSpan(text: chunk)];
    final out = <InlineSpan>[];
    for (final m in RegExp(r'(\S+)|(\s+)').allMatches(chunk)) {
      final w = m.group(0)!;
      if (m.group(1) == null) {
        out.add(TextSpan(text: w));
        continue;
      }
      final chars = w.characters.toList();
      final n = (chars.length / 2).ceil();
      out.add(
        TextSpan(text: chars.take(n).join(), style: const TextStyle(fontWeight: FontWeight.w800)),
      );
      out.add(TextSpan(text: chars.skip(n).join()));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(readingPreferencesProvider);
    final rt = p.readingTheme;
    final isDark = rt == ReadingTheme.dark;
    final accent = Theme.of(context).colorScheme.primary;
    final highlight =
        isDark
            ? const Color(0xFFFFD54F).withValues(alpha: 0.28)
            : const Color(0xFFFFEB3B).withValues(alpha: 0.45);

    final style = TextStyle(
      fontFamily: p.fontFamily ?? Theme.of(context).textTheme.bodyLarge?.fontFamily,
      fontSize: p.fontSize,
      height: p.lineHeight,
      letterSpacing: p.letterSpacing,
      wordSpacing: p.wordSpacing,
      color: rt.text,
    );

    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: rt.background,
        appBarTheme: Theme.of(context).appBarTheme.copyWith(
          backgroundColor: rt.background,
          foregroundColor: rt.text,
          titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(color: rt.text),
        ),
        iconTheme: IconThemeData(color: rt.text),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title ?? 'Reader', maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: 'Text style',
              icon: const Icon(Icons.text_fields_rounded),
              onPressed: () => _showStyleSheet(context),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                switch (v) {
                  case 'copy':
                    Clipboard.setData(ClipboardData(text: _text));
                    showAppSnack(context, 'Text copied');
                  case 'edit':
                    _edit();
                  case 'lang':
                    showLanguagePicker(context, selected: _lang, title: 'Reading language').then((
                      c,
                    ) {
                      if (c != null) setState(() => _lang = c);
                    });
                }
              },
              itemBuilder:
                  (_) => [
                    const PopupMenuItem(value: 'copy', child: Text('Copy text')),
                    const PopupMenuItem(value: 'edit', child: Text('Edit text')),
                    PopupMenuItem(
                      value: 'lang',
                      child: Text('Voice language: ${AppLanguages.nameOf(_lang)}'),
                    ),
                  ],
            ),
          ],
        ),
        body: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(22, 8, 22, 220 + MediaQuery.paddingOf(context).bottom),
                child: SelectionArea(
                  child: Text.rich(
                    TextSpan(style: style, children: _buildSpans(p, highlight, accent)),
                  ),
                ),
              ),
            ),
            if (p.showReadingRuler)
              Positioned(
                left: 0,
                right: 0,
                top: p.readingRulerPosition,
                child: GestureDetector(
                  onVerticalDragUpdate: (d) {
                    final h = MediaQuery.of(context).size.height;
                    ref
                        .read(readingPreferencesProvider.notifier)
                        .setRulerPosition((p.readingRulerPosition + d.delta.dy).clamp(0, h - 320));
                  },
                  child: Container(
                    height: p.readingRulerHeight,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.10),
                      border: Border.symmetric(
                        horizontal: BorderSide(color: accent.withValues(alpha: 0.7), width: 2),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: SafeArea(
                top: false,
                child: _PlayerPanel(
                  playing: _playing,
                  progress:
                      _sentences.isEmpty || _current < 0 ? 0 : (_current + 1) / _sentences.length,
                  speed: p.readingSpeed,
                  language: AppLanguages.byCode(_lang).name,
                  onPlay: () => _playing ? _pause() : _play(),
                  onPrev: () => _jump(-1),
                  onNext: () => _jump(1),
                  onSpeed: () {
                    const steps = [0.6, 0.8, 1.0, 1.25, 1.5];
                    final i = steps.indexWhere((s) => (s - p.readingSpeed).abs() < 0.01);
                    ref
                        .read(readingPreferencesProvider.notifier)
                        .setSpeed(steps[(i + 1) % steps.length]);
                  },
                  onSimplify: () => _runAi('Simplified', (ai) => ai.simplify(_text)),
                  onSummarize: () => _runAi('Summary', (ai) => ai.summarize(_text)),
                  onExplain: () => _runAi('Explanation', (ai) => ai.explain(_text)),
                  onTranslate: _translate,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStyleSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => const _StyleSheet(),
    );
  }
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({
    required this.playing,
    required this.progress,
    required this.speed,
    required this.language,
    required this.onPlay,
    required this.onPrev,
    required this.onNext,
    required this.onSpeed,
    required this.onSimplify,
    required this.onSummarize,
    required this.onExplain,
    required this.onTranslate,
  });

  final bool playing;
  final double progress;
  final double speed;
  final String language;
  final VoidCallback onPlay;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onSpeed;
  final VoidCallback onSimplify;
  final VoidCallback onSummarize;
  final VoidCallback onExplain;
  final VoidCallback onTranslate;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget tool(IconData i, String l, VoidCallback f) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(avatar: Icon(i, size: 18), label: Text(l), onPressed: f),
    );
    return Material(
      elevation: 6,
      shadowColor: Colors.black26,
      color: cs.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(26),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  tool(Icons.auto_fix_high_rounded, 'Simplify', onSimplify),
                  tool(Icons.summarize_rounded, 'Summarise', onSummarize),
                  tool(Icons.lightbulb_outline_rounded, 'Explain', onExplain),
                  tool(Icons.translate_rounded, 'Translate', onTranslate),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: progress, minHeight: 4),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                TextButton(
                  onPressed: onSpeed,
                  child: Text('${speed.toStringAsFixed(speed == speed.roundToDouble() ? 0 : 2)}×'),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Previous sentence',
                  onPressed: onPrev,
                  icon: const Icon(Icons.skip_previous_rounded, size: 30),
                ),
                const SizedBox(width: 4),
                IconButton.filled(
                  tooltip: playing ? 'Pause' : 'Read aloud',
                  onPressed: onPlay,
                  style: IconButton.styleFrom(minimumSize: const Size(60, 60)),
                  icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 34),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Next sentence',
                  onPressed: onNext,
                  icon: const Icon(Icons.skip_next_rounded, size: 30),
                ),
                const Spacer(),
                SizedBox(
                  width: 64,
                  child: Text(
                    language,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StyleSheet extends ConsumerWidget {
  const _StyleSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(readingPreferencesProvider);
    final n = ref.read(readingPreferencesProvider.notifier);
    final t = Theme.of(context);

    Widget slider(
      String label,
      double v,
      double min,
      double max,
      int div,
      ValueChanged<double> f,
      String Function(double) fmt,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: t.textTheme.labelLarge),
            const Spacer(),
            Text(fmt(v), style: t.textTheme.labelMedium),
          ],
        ),
        Slider(value: v.clamp(min, max), min: min, max: max, divisions: div, onChanged: f),
      ],
    );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder:
          (ctx, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            children: [
              Text('Reading style', style: t.textTheme.titleLarge),
              const SizedBox(height: 16),
              Text('Page colour', style: t.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children:
                    ReadingTheme.values.map((rt) {
                      final sel = rt == p.readingTheme;
                      return GestureDetector(
                        onTap: () => n.setTheme(rt),
                        child: Column(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: rt.background,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: sel ? t.colorScheme.primary : t.colorScheme.outlineVariant,
                                  width: sel ? 3 : 1,
                                ),
                              ),
                              child: Text(
                                'Aa',
                                style: TextStyle(color: rt.text, fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(rt.label, style: t.textTheme.labelSmall),
                          ],
                        ),
                      );
                    }).toList(),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dyslexia-friendly font'),
                subtitle: const Text('OpenDyslexic'),
                value: p.useDyslexicFont,
                onChanged: n.setDyslexicFont,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Bionic reading'),
                subtitle: const Text('Bold word beginnings to guide your eyes'),
                value: p.bionicReading,
                onChanged: n.setBionic,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Focus ruler'),
                subtitle: const Text('A draggable band that keeps your place'),
                value: p.showReadingRuler,
                onChanged: n.setRuler,
              ),
              slider('Text size', p.fontSize, 14, 40, 26, n.setFontSize, (v) => '${v.round()}'),
              slider(
                'Line spacing',
                p.lineHeight,
                1.2,
                2.6,
                14,
                n.setLineHeight,
                (v) => '${v.toStringAsFixed(1)}×',
              ),
              slider(
                'Letter spacing',
                p.letterSpacing,
                0,
                4,
                16,
                n.setLetterSpacing,
                (v) => v.toStringAsFixed(1),
              ),
              slider(
                'Word spacing',
                p.wordSpacing,
                0,
                10,
                20,
                n.setWordSpacing,
                (v) => v.toStringAsFixed(1),
              ),
              slider(
                'Voice speed',
                p.readingSpeed,
                0.5,
                2.0,
                15,
                n.setSpeed,
                (v) => '${v.toStringAsFixed(2)}×',
              ),
              slider('Voice pitch', p.pitch, 0.6, 1.6, 10, n.setPitch, (v) => v.toStringAsFixed(1)),
            ],
          ),
    );
  }
}

class _AiResultSheet extends ConsumerWidget {
  const _AiResultSheet({required this.title, required this.future, required this.onOpenAsDocument});

  final String title;
  final Future<Result<String>> future;
  final void Function(String) onOpenAsDocument;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder:
          (ctx, scroll) => FutureBuilder<Result<String>>(
            future: future,
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text('Working on it…', style: t.textTheme.bodyLarge),
                  ],
                );
              }
              return snap.data!.when(
                success:
                    (text) => ListView(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                      children: [
                        Row(
                          children: [
                            Icon(Icons.auto_awesome_rounded, color: t.colorScheme.primary),
                            const SizedBox(width: 8),
                            Expanded(child: Text(title, style: t.textTheme.titleLarge)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        MarkdownBody(
                          data: text,
                          selectable: true,
                          styleSheet: MarkdownStyleSheet.fromTheme(t).copyWith(
                            p: t.textTheme.bodyLarge?.copyWith(fontSize: 18, height: 1.55),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonalIcon(
                              icon: const Icon(Icons.volume_up_rounded),
                              label: const Text('Read aloud'),
                              onPressed:
                                  () => ref
                                      .read(ttsServiceProvider)
                                      .speak(text.replaceAll(RegExp(r'[*_#`>]'), '')),
                            ),
                            FilledButton.tonalIcon(
                              icon: const Icon(Icons.copy_rounded),
                              label: const Text('Copy'),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: text));
                                showAppSnack(ctx, 'Copied');
                              },
                            ),
                            FilledButton.icon(
                              icon: const Icon(Icons.chrome_reader_mode_rounded),
                              label: const Text('Open in reader'),
                              onPressed:
                                  () => onOpenAsDocument(text.replaceAll(RegExp(r'[*_#`>]'), '')),
                            ),
                          ],
                        ),
                      ],
                    ),
                failure:
                    (msg, _) => EmptyHint(
                      icon: Icons.cloud_off_rounded,
                      title: 'Could not finish',
                      message: msg,
                    ),
              );
            },
          ),
    );
  }
}
