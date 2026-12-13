import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import '../services/transcription/transcription_service.dart';

/// Chooses the user's own CrispASR program and model for on-device
/// transcription. Paths only: nothing is downloaded, bundled or uploaded.
Future<void> showTranscriberSetup(
  BuildContext context,
  SettingsService settings,
) => showDialog<void>(
  context: context,
  builder: (_) => _TranscriberSetupDialog(settings: settings),
);

class _TranscriberSetupDialog extends StatefulWidget {
  final SettingsService settings;
  const _TranscriberSetupDialog({required this.settings});

  @override
  State<_TranscriberSetupDialog> createState() =>
      _TranscriberSetupDialogState();
}

class _TranscriberSetupDialogState extends State<_TranscriberSetupDialog> {
  late String _executable = widget.settings.transcriberSetup.executable;
  late String _model = widget.settings.transcriberSetup.model;
  late final _language = TextEditingController(
    text: widget.settings.transcriberSetup.language,
  );
  String? _error;

  @override
  void dispose() {
    _language.dispose();
    super.dispose();
  }

  Future<void> _pick(bool program) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: program ? 'Choose the crispasr program' : 'Choose a model',
    );
    final path = picked.isEmpty ? null : picked.first.path;
    if (path == null || !mounted) return;
    setState(() => program ? _executable = path : _model = path);
  }

  void _save() {
    final language = _language.text.trim().toLowerCase();
    if (!RegExp(r'^(auto|[a-z]{2,3})$').hasMatch(language)) {
      setState(() => _error = 'Use "auto" or a language code such as "en".');
      return;
    }
    widget.settings.transcriberSetup = TranscriberSetup(
      executable: _executable,
      model: _model,
      language: language,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('On-device transcription'),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CrisperPlayer can transcribe your own downloaded recordings with '
            'CrispASR (MIT licence) on this computer. Audio never leaves the '
            'device. Get the program and a model yourself; each model has its '
            'own licence, shown on its download page.',
          ),
          const SizedBox(height: 12),
          ListTile(
            key: const Key('asr-program'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Program'),
            subtitle: Text(_executable.isEmpty ? 'Not chosen' : _executable),
            trailing: TextButton(
              onPressed: () => _pick(true),
              child: const Text('Choose…'),
            ),
          ),
          ListTile(
            key: const Key('asr-model'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Model'),
            subtitle: Text(_model.isEmpty ? 'Not chosen' : _model),
            trailing: TextButton(
              onPressed: () => _pick(false),
              child: const Text('Choose…'),
            ),
          ),
          TextField(
            key: const Key('asr-language'),
            controller: _language,
            decoration: InputDecoration(
              labelText: 'Language',
              helperText: '"auto" detects it; or a code such as en, de',
              errorText: _error,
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
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}
