import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import '../services/transcription/passage_search_service.dart';

/// Chooses the user's own CrispEmbed program and text-embedding model for
/// searching transcripts by meaning. Paths only: nothing is downloaded,
/// bundled or uploaded.
Future<void> showEmbedderSetup(
  BuildContext context,
  SettingsService settings,
) => showDialog<void>(
  context: context,
  builder: (_) => _EmbedderSetupDialog(settings: settings),
);

class _EmbedderSetupDialog extends StatefulWidget {
  final SettingsService settings;
  const _EmbedderSetupDialog({required this.settings});

  @override
  State<_EmbedderSetupDialog> createState() => _EmbedderSetupDialogState();
}

class _EmbedderSetupDialogState extends State<_EmbedderSetupDialog> {
  late String _executable = widget.settings.embedderSetup.executable;
  late String _model = widget.settings.embedderSetup.model;

  Future<void> _pick(bool program) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: program
          ? 'Choose the crispembed program'
          : 'Choose a text-embedding model (.gguf)',
    );
    final path = picked.isEmpty ? null : picked.first.path;
    if (path == null || !mounted) return;
    setState(() => program ? _executable = path : _model = path);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Search by meaning'),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CrisperPlayer can find a passage in a transcript by what it is '
            'about, not only by its words, with CrispEmbed (MIT licence) on '
            'this computer. Nothing is sent anywhere. Get the program and a '
            'text-embedding model yourself, such as all-MiniLM-L6-v2 for '
            'English; each model has its own licence.',
          ),
          const SizedBox(height: 12),
          ListTile(
            key: const Key('embed-program'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Program'),
            subtitle: Text(_executable.isEmpty ? 'Not chosen' : _executable),
            trailing: TextButton(
              onPressed: () => _pick(true),
              child: const Text('Choose…'),
            ),
          ),
          ListTile(
            key: const Key('embed-model'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Model'),
            subtitle: Text(_model.isEmpty ? 'Not chosen' : _model),
            trailing: TextButton(
              onPressed: () => _pick(false),
              child: const Text('Choose…'),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          widget.settings.embedderSetup = EmbedderSetup(
            executable: _executable,
            model: _model,
          );
          Navigator.pop(context);
        },
        child: const Text('Save'),
      ),
    ],
  );
}
