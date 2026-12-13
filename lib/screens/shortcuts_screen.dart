import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/providers.dart';
import '../services/db/app_database.dart';

final shortcutsProvider = FutureProvider.autoDispose<List<ExternalShortcut>>(
  (ref) => ref.watch(appDatabaseProvider).shortcuts(),
);

/// Links to titles on other services (CP-16). They open in the provider's
/// app or site; nothing about them is played, tracked or stored offline here.
class ShortcutsScreen extends ConsumerWidget {
  const ShortcutsScreen({super.key});

  static String destination(String url) =>
      Uri.parse(url).host.replaceFirst(RegExp(r'^www\.'), '');

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController();
    final link = TextEditingController();
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add shortcut'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('shortcut-title'),
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                key: const Key('shortcut-url'),
                controller: link,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'Share link (https://…)',
                  errorText: error,
                  errorMaxLines: 3,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('shortcut-save'),
              onPressed: () async {
                try {
                  await ref
                      .read(appDatabaseProvider)
                      .addShortcut(title.text, link.text);
                } on FormatException catch (e) {
                  setState(() => error = e.message);
                  return;
                }
                ref.invalidate(shortcutsProvider);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shortcuts = ref.watch(shortcutsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Shortcuts')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('shortcut-add'),
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_link),
        label: const Text('Add shortcut'),
      ),
      body: shortcuts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Could not load shortcuts.')),
        data: (rows) => rows.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Keep links to titles on other services here, such as a '
                  'share link from a streaming app. They open there; '
                  'CrisperPlayer does not play them, track their progress or '
                  'keep them offline.',
                ),
              )
            : ListView(
                children: [
                  for (final s in rows)
                    ListTile(
                      leading: const Icon(Icons.open_in_new),
                      title: Text(s.title),
                      subtitle: Text('Opens on ${destination(s.url)}'),
                      onTap: () => launchUrl(
                        Uri.parse(s.url),
                        mode: LaunchMode.externalApplication,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Remove shortcut ${s.title}',
                        onPressed: () async {
                          await ref
                              .read(appDatabaseProvider)
                              .deleteShortcut(s.id);
                          ref.invalidate(shortcutsProvider);
                        },
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
