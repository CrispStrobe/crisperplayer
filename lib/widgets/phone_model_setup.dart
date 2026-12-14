import 'package:crisper_speech/crisper_speech.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import '../services/transcription/passage_search_service.dart';
import '../services/transcription/speech_models.dart';
import '../services/transcription/transcription_service.dart';

/// Chooses the model for transcription on the phone. A model is downloaded
/// only when the user taps it.
Future<void> showPhoneTranscriberSetup(
  BuildContext context,
  SettingsService settings,
  SpeechModels models,
) => _show(
  context,
  _PhoneModelSetup(
    models: models,
    catalogue: SpeechModel.all,
    title: 'On-device transcription',
    text:
        'Turns your downloaded recordings into text on this phone. The '
        'audio never leaves it. This needs a Whisper model by OpenAI (MIT '
        'licence), which is downloaded from huggingface.co when you tap '
        'it.',
    chosen: settings.transcriberSetup.model,
    language: settings.transcriberSetup.language,
    onChanged: (model, language) =>
        settings.transcriberSetup = TranscriberSetup(
          executable: settings.transcriberSetup.executable,
          model: model,
          language: language!,
        ),
  ),
);

/// Chooses the model for search by meaning on the phone.
Future<void> showPhoneEmbedderSetup(
  BuildContext context,
  SettingsService settings,
  SpeechModels models,
) => _show(
  context,
  _PhoneModelSetup(
    models: models,
    catalogue: SpeechModel.embedding,
    title: 'Search by meaning',
    text:
        'Finds passages in a transcript by what they are about. It works on '
        'this phone; neither the transcript nor your question leaves it. '
        'This needs a model, which is downloaded from huggingface.co when '
        'you tap it.',
    chosen: settings.embedderSetup.model,
    onChanged: (model, _) => settings.embedderSetup = EmbedderSetup(
      executable: settings.embedderSetup.executable,
      model: model,
    ),
  ),
);

Future<void> _show(BuildContext context, Widget sheet) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => sheet,
    );

class _PhoneModelSetup extends StatefulWidget {
  final SpeechModels models;
  final List<SpeechModel> catalogue;
  final String title, text, chosen;

  /// Null where the model needs none.
  final String? language;
  final void Function(String model, String? language) onChanged;
  const _PhoneModelSetup({
    required this.models,
    required this.catalogue,
    required this.title,
    required this.text,
    required this.chosen,
    this.language,
    required this.onChanged,
  });

  @override
  State<_PhoneModelSetup> createState() => _PhoneModelSetupState();
}

class _PhoneModelSetupState extends State<_PhoneModelSetup> {
  late final _language = TextEditingController(text: widget.language);
  late String _chosen = widget.chosen;
  List<String> _installed = const [];
  String? _error;
  bool _languageValid = true;
  late String? _code = widget.language;

  @override
  void initState() {
    super.initState();
    widget.models.addListener(_refresh);
    _refresh();
  }

  @override
  void dispose() {
    widget.models.removeListener(_refresh);
    _language.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final installed = await widget.models.installed();
    if (mounted) setState(() => _installed = installed);
  }

  void _save() => widget.onChanged(_chosen, _code);

  // A download may end after this sheet was closed; it still counts.
  void _choose(String name) {
    _chosen = name;
    _save();
    if (mounted) setState(() {});
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _error = null);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() => _error = e is StateError ? e.message : '$e');
      }
    }
  }

  Future<void> _download(SpeechModel model) => _run(() async {
    if (await widget.models.download(model)) _choose(model.file);
  });

  Future<void> _pick() => _run(() async {
    final picked = await FilePicker.pickFiles(dialogTitle: 'Choose a model');
    final path = picked.isEmpty ? null : picked.first.path;
    if (path == null) return;
    final name = await widget.models.add(path);
    _choose(name);
  });

  Future<void> _delete(String name) => _run(() async {
    await widget.models.delete(name);
    if (_chosen == name) _choose('');
  });

  Widget _tile(String file, String title, String subtitle, SpeechModel? model) {
    final here = _installed.contains(file);
    final loading = widget.models.downloading == file;
    return ListTile(
      key: Key('speech-model-$file'),
      contentPadding: EdgeInsets.zero,
      selected: here && _chosen == file,
      leading: Icon(
        here && _chosen == file
            ? Icons.radio_button_checked
            : here
            ? Icons.radio_button_unchecked
            : Icons.download,
      ),
      title: Text(title),
      subtitle: loading
          ? LinearProgressIndicator(
              value: widget.models.progress,
              semanticsLabel: 'Downloading $title',
            )
          : Text(subtitle),
      trailing: loading
          ? TextButton(
              onPressed: widget.models.cancel,
              child: const Text('Cancel'),
            )
          : here
          ? IconButton(
              tooltip: 'Delete $title',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(file),
            )
          : null,
      onTap: here
          ? () => _choose(file)
          : model != null && widget.models.downloading == null
          ? () => _download(model)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final known = {for (final m in widget.catalogue) m.file};
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(widget.text),
          const SizedBox(height: 8),
          for (final m in widget.catalogue)
            _tile(
              m.file,
              m.title,
              '${m.hint} · ${(m.bytes / 1e6).round()} MB',
              m,
            ),
          for (final name in _installed)
            if (!known.contains(name))
              _tile(name, name, 'Your own model', null),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.folder_open),
            title: const Text('Use a model file…'),
            onTap: _pick,
          ),
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (widget.language != null)
            TextField(
              key: const Key('asr-language'),
              controller: _language,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: 'Language',
                helperText: '"auto" detects it; or a code such as en, de',
                errorText: _languageValid
                    ? null
                    : 'Use "auto" or a language code such as "en".',
              ),
              onChanged: (text) {
                final code = text.trim().toLowerCase();
                setState(
                  () => _languageValid = RegExp(
                    r'^(auto|[a-z]{2,3})$',
                  ).hasMatch(code),
                );
                if (!_languageValid) return;
                _code = code;
                _save();
              },
            ),
        ],
      ),
    );
  }
}
