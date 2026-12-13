import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/providers.dart';
import '../services/db/app_database.dart';
import '../services/notes_export.dart';
import '../utils/platform_utils.dart';
import '../widgets/bookmark_tile.dart';

class BookmarksScreen extends ConsumerWidget {
  final String bookId;
  const BookmarksScreen({super.key, required this.bookId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bmsAsync = ref.watch(bookmarksProvider(bookId));
    final svc = ref.watch(playbackProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bookmarks'),
        actions: [
          IconButton(
            key: const Key('notes-export'),
            icon: const Icon(Icons.ios_share),
            tooltip: 'Export notes as Markdown',
            onPressed: () => exportNotes(context, svc.db, bookId),
          ),
        ],
      ),
      body: bmsAsync.when(
        data: (bms) {
          if (bms.isEmpty) {
            return const Center(
              child: Text('No bookmarks yet. Tap bookmark button in player.'),
            );
          }
          return ListView.separated(
            itemCount: bms.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final bm = bms[i];
              return BookmarkTile(
                bookmark: bm,
                onTap: () async {
                  try {
                    await svc.seekBookmark(bm);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Could not open bookmark: $e')),
                      );
                    }
                    return;
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Seeked to ${bm.title}')),
                    );
                  }
                },
                onDelete: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete bookmark?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await ref.read(bookmarkServiceProvider).delete(bm.id);
                  }
                },
                onEdit: () async {
                  final tCtrl = TextEditingController(text: bm.title);
                  final nCtrl = TextEditingController(text: bm.note ?? '');
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Edit bookmark'),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                            controller: tCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Title',
                            ),
                          ),
                          TextField(
                            controller: nCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Note',
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Save'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await ref
                        .read(bookmarkServiceProvider)
                        .update(
                          bm.id,
                          tCtrl.text,
                          nCtrl.text.isEmpty ? null : nCtrl.text,
                        );
                  }
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.bookmark_add),
        label: const Text('Add'),
        onPressed: () async {
          final titleCtrl = TextEditingController(text: 'Manual');
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('New bookmark'),
              content: TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Save'),
                ),
              ],
            ),
          );
          if (ok == true) {
            try {
              await svc.addManualBookmark(title: titleCtrl.text);
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Bookmark added')));
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('No active book: $e')));
              }
            }
          }
        },
      ),
    );
  }
}

/// Writes this book's bookmarks and notes as a Markdown file: into a chosen
/// folder on desktop, or the app's documents with a share sheet on mobile.
Future<void> exportNotes(
  BuildContext context,
  AppDatabase db,
  String bookId,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final notes = await bookNotesMarkdown(db, bookId);
    if (notes.count == 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No bookmarks or notes to export yet.')),
      );
      return;
    }
    final String directory;
    if (isDesktop) {
      final chosen = await FilePicker.getDirectoryPath(
        dialogTitle: 'Save notes in this folder',
      );
      if (chosen == null) return;
      directory = chosen;
    } else {
      directory = (await getApplicationDocumentsDirectory()).path;
    }
    final book = await db.getBook(bookId);
    final name = (book?.title ?? 'notes')
        .replaceAll(RegExp(r'[^\w\- ]+'), '')
        .trim();
    final file = File(
      '$directory${Platform.pathSeparator}'
      '${name.isEmpty ? 'notes' : name} notes.md',
    );
    await file.writeAsString(notes.markdown, flush: true);
    if (isMobile) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/markdown')],
          title: 'Notes',
        ),
      );
    }
    messenger.showSnackBar(
      SnackBar(content: Text('Saved ${notes.count} notes to ${file.path}')),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Could not export notes: $e')),
    );
  }
}
