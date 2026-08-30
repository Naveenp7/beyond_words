import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:drift/drift.dart' show Value;
import '../../../core/constants/ui_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../providers/reading_providers.dart';
import '../services/image_picker_service.dart';
import '../services/ocr_service.dart';
import 'reading_view_screen.dart';

class ReadingScreen extends ConsumerStatefulWidget {
  const ReadingScreen({super.key});

  @override
  ConsumerState<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends ConsumerState<ReadingScreen> {
  bool _isProcessing = false;
  String? _statusMessage;

  Future<void> _processImageSource(bool isCamera) async {
    final picker = ref.read(imagePickerServiceProvider);
    final ocr = ref.read(ocrServiceProvider);
    final db = ref.read(appDatabaseProvider);

    setState(() {
      _isProcessing = true;
      _statusMessage = 'Selecting image...';
    });

    final imageResult = isCamera
        ? await picker.pickImageFromCamera()
        : await picker.pickImageFromGallery();

    await imageResult.when(
      success: (file) async {
        setState(() {
          _statusMessage = 'Extracting text...';
        });

        final ocrResult = await ocr.extractText(file);
        await ocrResult.when(
          success: (extractedText) async {
            // Save to Drift database
            final entryId = await db.insertOcrEntry(
              OcrEntriesCompanion.insert(
                imagePath: file.path,
                extractedText: extractedText,
                title: Value('Scan ${DateTime.now().hour}:${DateTime.now().minute}'),
              ),
            );

            setState(() {
              _isProcessing = false;
              _statusMessage = null;
            });

            if (mounted) {
              await Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (context) => ReadingViewScreen(
                    text: extractedText,
                    title: 'Extracted Text',
                    sessionId: entryId,
                  ),
                ),
              );
            }
          },
          failure: (msg, _) {
            _showError(msg);
          },
        );
      },
      failure: (msg, _) {
        setState(() {
          _isProcessing = false;
          _statusMessage = null;
        });
        // Image picking cancelled, no dialog needed.
      },
    );
  }

  void _showError(String message) {
    setState(() {
      _isProcessing = false;
      _statusMessage = null;
    });

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Extraction Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reading Assistant'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.pushNamed(RouteNames.settings),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              // ── Headline greeting ──
              Padding(
                padding: const EdgeInsets.all(UIConstants.spacingLg),
                child: Text(
                  'Transform print or images into customized reading views.',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),

              // ── Selection Buttons ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: AccessibleCard(
                        onTap: () => _processImageSource(true),
                        color: AppColors.readingModuleLight,
                        child: Column(
                          children: [
                            const Icon(Icons.camera_alt_rounded, size: 40, color: AppColors.readingModule),
                            const SizedBox(height: 8),
                            Text('Camera Scan', style: theme.textTheme.titleSmall?.copyWith(color: AppColors.readingModule)),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: AccessibleCard(
                        onTap: () => _processImageSource(false),
                        color: AppColors.readingModuleLight,
                        child: Column(
                          children: [
                            const Icon(Icons.photo_library_rounded, size: 40, color: AppColors.readingModule),
                            const SizedBox(height: 8),
                            Text('Import Image', style: theme.textTheme.titleSmall?.copyWith(color: AppColors.readingModule)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: UIConstants.spacingLg),

              // ── OCR Scan History List ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: UIConstants.spacingLg),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Saved Scan History', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const Icon(Icons.history_rounded, size: 20),
                  ],
                ),
              ),

              const SizedBox(height: UIConstants.spacingSm),

              StreamBuilder<List<OcrEntry>>(
                stream: db.watchAllOcrEntries(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  final data = snapshot.data ?? [];
                  if (data.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(40),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.notes_rounded, size: 48, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3)),
                            const SizedBox(height: 12),
                            Text('No scans yet', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: data.length,
                    itemBuilder: (context, index) {
                      final item = data[index];
                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.readingModuleLight,
                          child: Icon(Icons.description_rounded, color: AppColors.readingModule),
                        ),
                        title: Text(item.title ?? 'Scan ${item.id}'),
                        subtitle: Text(
                          item.extractedText.replaceAll('\n', ' '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => db.deleteOcrEntry(item.id),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () {
                          Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (context) => ReadingViewScreen(
                                text: item.extractedText,
                                title: item.title ?? 'Saved Scan',
                                sessionId: item.id,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ],
          ),

          // ── Text Extraction Overlay Indicator ──
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.6),
              child: LoadingIndicator(
                message: _statusMessage ?? 'Processing...',
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }
}
