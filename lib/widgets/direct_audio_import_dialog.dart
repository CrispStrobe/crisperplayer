import 'package:flutter/material.dart';

import '../services/library_service.dart';
import '../services/transfer/direct_audio_import.dart';

class DirectAudioImportDialog extends StatefulWidget {
  final LibraryService library;
  const DirectAudioImportDialog({super.key, required this.library});

  @override
  State<DirectAudioImportDialog> createState() =>
      _DirectAudioImportDialogState();
}

class _DirectAudioImportDialogState extends State<DirectAudioImportDialog> {
  final _url = TextEditingController();
  final _title = TextEditingController();
  DirectAudioImport? _job;
  String? _error;
  bool _importing = false;
  bool _cancelling = false;
  int? _percent;

  @override
  void dispose() {
    _job?.cancel();
    _url.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_job != null) return;
    final job = DirectAudioImport(widget.library);
    setState(() {
      _job = job;
      _percent = null;
      _error = null;
      _cancelling = false;
      _importing = false;
    });
    final title = _title.text.trim();
    try {
      final bookId = await job.importUrl(
        _url.text.trim(),
        title: title.isEmpty ? null : title,
        onProgress: (received, total) {
          final progress = total == null || total <= 0
              ? null
              : (100 * received ~/ total).clamp(0, 100);
          if (mounted && progress != _percent) {
            setState(() => _percent = progress);
          }
        },
        onImporting: () {
          if (mounted) setState(() => _importing = true);
        },
      );
      if (mounted) Navigator.pop(context, bookId);
    } on DirectAudioImportException catch (error) {
      if (mounted) {
        setState(() {
          _job = null;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _job = null;
          _error = 'The audio file could not be imported.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _job == null,
    child: AlertDialog(
      title: const Text('Download audio link'),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_job == null) ...[
              TextField(
                controller: _url,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Direct HTTPS audio link',
                ),
              ),
              TextField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Book title (optional)',
                ),
                onSubmitted: (_) => _start(),
              ),
              if (_error != null)
                Semantics(liveRegion: true, child: Text(_error!)),
            ] else ...[
              LinearProgressIndicator(
                value: _percent == null || _importing ? null : _percent! / 100,
              ),
              const SizedBox(height: 12),
              Text(
                _importing
                    ? 'Adding the book to your library…'
                    : _cancelling
                    ? 'Cancelling…'
                    : _percent == null
                    ? 'Downloading audio…'
                    : 'Downloading audio: $_percent%',
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _job == null
              ? () => Navigator.pop(context)
              : _cancelling || _importing
              ? null
              : () {
                  if (_job!.cancel()) setState(() => _cancelling = true);
                },
          child: const Text('Cancel'),
        ),
        if (_job == null)
          FilledButton(onPressed: _start, child: const Text('Download')),
      ],
    ),
  );
}
