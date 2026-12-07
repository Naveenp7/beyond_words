import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/languages.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../../settings/providers/settings_providers.dart';
import '../services/ocr_service.dart';
import 'reading_view_screen.dart';

final _scanModeProvider = StateProvider<ScanMode>((ref) => ScanMode.offline);

class ReadingScreen extends ConsumerStatefulWidget {
  const ReadingScreen({super.key});

  @override
  ConsumerState<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends ConsumerState<ReadingScreen> {
  String? _busy;

  Future<void> _scan({required bool camera}) async {
    final ocr = ref.read(ocrServiceProvider);
    final mode = ref.read(_scanModeProvider);
    try {
      final file = await ocr.pick(camera: camera);
      if (file == null) return;
      setState(
        () =>
            _busy =
                mode == ScanMode.ai
                    ? 'Reading text with AI…\nWorks with Indian languages'
                    : 'Extracting text…',
      );
      final result = await ocr.extract(file, mode);
      if (!mounted) return;
      setState(() => _busy = null);
      await result.when(
        success: (text) async {
          final lang = AppLanguages.detect(text);
          final now = DateTime.now();
          final id = await ref
              .read(appDatabaseProvider)
              .insertOcrEntry(
                OcrEntriesCompanion.insert(
                  imagePath: file.path,
                  extractedText: text,
                  language: Value(lang.code),
                  title: Value(_titleFrom(text, now)),
                ),
              );
          if (mounted) _open(text, _titleFrom(text, now), id);
        },
        failure: (msg, _) async => _showError(msg),
      );
    } on PlatformException catch (e) {
      setState(() => _busy = null);
      _showError(
        e.code == 'camera_access_denied'
            ? 'Camera permission is needed to scan text.'
            : 'Could not open ${camera ? 'camera' : 'gallery'}: ${e.message}',
      );
    } catch (e) {
      setState(() => _busy = null);
      _showError('Something went wrong: $e');
    }
  }

  String _titleFrom(String text, DateTime now) {
    final first = text.trim().split('\n').first.trim();
    if (first.isEmpty) return 'Scan ${now.day}/${now.month}';
    return first.length > 40 ? '${first.substring(0, 40)}…' : first;
  }

  void _open(String text, String title, int? id) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ReadingViewScreen(text: text, title: title, entryId: id)),
    );
  }

  void _showError(String msg) {
    showDialog<void>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            icon: const Icon(Icons.find_in_page_outlined, size: 36),
            title: const Text('Could not read text'),
            content: Text(msg),
            actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
          ),
    );
  }

  Future<void> _pasteOrType() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final controller = TextEditingController(text: '');
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder:
          (ctx) => Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Type or paste text', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  autofocus: true,
                  minLines: 6,
                  maxLines: 12,
                  decoration: const InputDecoration(
                    hintText: 'Any language — English, മലയാളം, हिन्दी, தமிழ்…',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if ((clip?.text ?? '').trim().isNotEmpty)
                      TextButton.icon(
                        icon: const Icon(Icons.content_paste_rounded),
                        label: const Text('Paste'),
                        onPressed: () => controller.text = clip!.text!,
                      ),
                    const Spacer(),
                    FilledButton.icon(
                      icon: const Icon(Icons.chrome_reader_mode_rounded),
                      label: const Text('Open reader'),
                      onPressed: () => Navigator.pop(ctx, controller.text),
                    ),
                  ],
                ),
              ],
            ),
          ),
    );
    if (text == null || text.trim().isEmpty || !mounted) return;
    final now = DateTime.now();
    final title = _titleFrom(text, now);
    final id = await ref
        .read(appDatabaseProvider)
        .insertOcrEntry(
          OcrEntriesCompanion.insert(
            imagePath: '',
            extractedText: text.trim(),
            language: Value(AppLanguages.detect(text).code),
            title: Value(title),
          ),
        );
    if (mounted) _open(text.trim(), title, id);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final mode = ref.watch(_scanModeProvider);
    final db = ref.watch(appDatabaseProvider);
    final haptics = ref.watch(settingsProvider.select((s) => s.haptics));

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('Reading Assistant'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => context.pushNamed(RouteNames.settings),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 32 + MediaQuery.paddingOf(context).bottom),
            children: [
              Text(
                'Turn photos, documents and signs into a calm, readable page that can be read aloud.',
                style: t.textTheme.bodyLarge?.copyWith(color: t.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              SegmentedButton<ScanMode>(
                segments: const [
                  ButtonSegment(
                    value: ScanMode.offline,
                    icon: Icon(Icons.offline_bolt_outlined),
                    label: Text('English · offline'),
                  ),
                  ButtonSegment(
                    value: ScanMode.ai,
                    icon: Icon(Icons.auto_awesome_outlined),
                    label: Text('All languages · AI'),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (s) {
                  if (haptics) HapticFeedback.selectionClick();
                  ref.read(_scanModeProvider.notifier).state = s.first;
                },
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.document_scanner_rounded,
                        title: 'Scan with camera',
                        subtitle: 'Books, letters, signs',
                        color: AppColors.readingModule,
                        onTap: () => _scan(camera: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionTile(
                        icon: Icons.photo_library_rounded,
                        title: 'From gallery',
                        subtitle: 'Screenshots, photos',
                        color: AppColors.info,
                        onTap: () => _scan(camera: false),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SurfaceCard(
                onTap: _pasteOrType,
                child: Row(
                  children: [
                    const IconBadge(icon: Icons.edit_note_rounded, color: AppColors.aiModule),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Type or paste text',
                            style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Open any text in the reader',
                            style: t.textTheme.bodySmall?.copyWith(
                              color: t.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              StreamBuilder<List<OcrEntry>>(
                stream: db.watchAllOcrEntries(),
                builder: (context, snap) {
                  final items = snap.data ?? const <OcrEntry>[];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionTitle(
                        'Your documents',
                        action:
                            items.isEmpty
                                ? null
                                : Text('${items.length}', style: t.textTheme.labelLarge),
                      ),
                      if (items.isEmpty)
                        const SurfaceCard(
                          child: EmptyHint(
                            icon: Icons.menu_book_outlined,
                            title: 'No documents yet',
                            message:
                                'Scanned and pasted text is saved here so you can read it again.',
                          ),
                        )
                      else
                        ...items.map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Dismissible(
                              key: ValueKey(e.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 24),
                                decoration: BoxDecoration(
                                  color: t.colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Icon(
                                  Icons.delete_rounded,
                                  color: t.colorScheme.onErrorContainer,
                                ),
                              ),
                              onDismissed: (_) => db.deleteOcrEntry(e.id),
                              child: SurfaceCard(
                                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                                onTap: () => _open(e.extractedText, e.title ?? 'Document', e.id),
                                child: Row(
                                  children: [
                                    IconBadge(
                                      icon:
                                          e.imagePath.isEmpty
                                              ? Icons.notes_rounded
                                              : Icons.image_outlined,
                                      color: AppColors.readingModule,
                                      size: 40,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            e.title ?? 'Document',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: t.textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${AppLanguages.nameOf(e.language)} · '
                                            '${e.extractedText.split(RegExp(r'\s+')).length} words · '
                                            '${e.createdAt.day}/${e.createdAt.month}',
                                            style: t.textTheme.bodySmall?.copyWith(
                                              color: t.colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right_rounded),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
          if (_busy != null)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black54,
                child: Center(
                  child: SurfaceCard(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(_busy!, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return SurfaceCard(
      onTap: onTap,
      color: AppColors.container(context, color),
      borderColor: color.withValues(alpha: 0.3),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, color: color, filled: true, size: 48),
          const SizedBox(height: 14),
          Text(title, style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
