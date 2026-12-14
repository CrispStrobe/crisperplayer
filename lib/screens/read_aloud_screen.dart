import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/providers.dart';
import '../services/read_aloud/read_aloud_service.dart';

/// Imported texts for reading aloud (CP-10).
class TextsScreen extends ConsumerStatefulWidget {
  const TextsScreen({super.key});
  @override
  ConsumerState<TextsScreen> createState() => _TextsScreenState();
}

class _TextsScreenState extends ConsumerState<TextsScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(readAloudProvider).init());
  }

  Future<void> _import() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['epub', 'pdf', 'txt', 'md'],
    );
    final path = picked.isEmpty ? null : picked.first.path;
    if (path == null) return;
    try {
      final id = await ref.read(readAloudProvider).import(File(path));
      setState(() => _error = null);
      if (mounted) context.push('/texts/$id');
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(readAloudProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Read aloud')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('texts-import'),
        onPressed: _import,
        icon: const Icon(Icons.upload_file),
        label: const Text('Import EPUB, PDF or text'),
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Your own DRM-free EPUB books, PDFs with a text layer and '
              'plain-text files, read by a '
              'voice installed on this device. Your place is kept by '
              'sentence, whatever voice or speed you choose.',
            ),
          ),
          if (_error != null)
            ListTile(
              leading: const Icon(Icons.error_outline),
              title: Text(_error!),
            ),
          for (final item in service.items)
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: Text(item.document.title),
              subtitle: Text(
                [
                  if (item.document.author.isNotEmpty) item.document.author,
                  item.document.sections[item.position.section].title,
                ].join(' · '),
              ),
              onTap: () => context.push('/texts/${item.id}'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Remove ${item.document.title}',
                onPressed: () => service.remove(item.id),
              ),
            ),
        ],
      ),
    );
  }
}

/// Reads one text aloud, highlighting the current sentence.
class ReaderScreen extends ConsumerStatefulWidget {
  final String id;
  const ReaderScreen({super.key, required this.id});
  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  final _current = GlobalKey();
  TextPosition? _shown;
  late final ReadAloudService _service;

  @override
  void initState() {
    super.initState();
    _service = ref.read(readAloudProvider);
    Future.microtask(() => _service.open(widget.id));
  }

  @override
  void dispose() {
    // Leaving the reader stops speech; not during the teardown itself.
    final service = _service;
    Future.microtask(service.stop);
    super.dispose();
  }

  void _follow(TextPosition position) {
    if (_shown == position) return;
    _shown = position;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _current.currentContext;
      if (context != null) {
        Scrollable.ensureVisible(
          context,
          alignment: .3,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(readAloudProvider);
    final item = service.current;
    if (item == null || item.id != widget.id) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final doc = item.document;
    final at = item.position;
    final section = doc.sections[at.section];
    final theme = Theme.of(context);
    _follow(at);
    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title),
        actions: [
          PopupMenuButton<int>(
            tooltip: 'Chapters',
            icon: const Icon(Icons.toc),
            onSelected: (s) => service.seek(TextPosition(s, 0, 0)),
            itemBuilder: (_) => [
              for (var i = 0; i < doc.sections.length; i++)
                PopupMenuItem(value: i, child: Text(doc.sections[i].title)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (service.message != null)
            MaterialBanner(
              content: Text(service.message!),
              actions: const [SizedBox.shrink()],
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var p = 0; p < section.paragraphs.length; p++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () =>
                            service.seek(TextPosition(at.section, p, 0)),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              for (
                                var n = 0;
                                n < section.paragraphs[p].length;
                                n++
                              )
                                TextSpan(
                                  text: '${section.paragraphs[p][n]} ',
                                  style: p == at.paragraph && n == at.sentence
                                      ? TextStyle(
                                          backgroundColor: theme
                                              .colorScheme
                                              .primaryContainer,
                                        )
                                      : null,
                                ),
                            ],
                          ),
                          key: p == at.paragraph ? _current : null,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Semantics(
            key: const Key('reader-place'),
            label:
                '${section.title}, paragraph ${at.paragraph + 1} of '
                '${section.paragraphs.length}',
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '${section.title} · ${at.paragraph + 1}/${section.paragraphs.length}',
                style: theme.textTheme.labelMedium,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous paragraph',
                icon: const Icon(Icons.fast_rewind),
                onPressed: () => service.move(paragraphs: -1),
              ),
              IconButton(
                tooltip: 'Previous sentence',
                icon: const Icon(Icons.skip_previous),
                onPressed: () => service.move(sentences: -1),
              ),
              IconButton.filled(
                key: const Key('reader-play'),
                tooltip: service.playing ? 'Pause reading' : 'Read aloud',
                iconSize: 36,
                icon: Icon(service.playing ? Icons.pause : Icons.play_arrow),
                onPressed: service.voices.isEmpty
                    ? null
                    : service.playing
                    ? service.stop
                    : service.play,
              ),
              IconButton(
                tooltip: 'Next sentence',
                icon: const Icon(Icons.skip_next),
                onPressed: () => service.move(sentences: 1),
              ),
              IconButton(
                tooltip: 'Next paragraph',
                icon: const Icon(Icons.fast_forward),
                onPressed: () => service.move(paragraphs: 1),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButton<String?>(
                    isExpanded: true,
                    value: item.voice,
                    hint: const Text('System voice'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('System voice'),
                      ),
                      for (final v in service.voices)
                        DropdownMenuItem(
                          value: v.id,
                          child: Text(
                            v.language.isEmpty
                                ? v.name
                                : '${v.name} (${v.language})',
                          ),
                        ),
                    ],
                    onChanged: service.voices.isEmpty
                        ? null
                        : (v) => v == null
                              ? service.configure(clearVoice: true)
                              : service.configure(voice: v),
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  label: 'Reading speed',
                  child: DropdownButton<double>(
                    value: item.rate,
                    items: [
                      for (final r in const [0.75, 1.0, 1.25, 1.5, 2.0])
                        DropdownMenuItem(value: r, child: Text('${r}x')),
                      if (!const [
                        0.75,
                        1.0,
                        1.25,
                        1.5,
                        2.0,
                      ].contains(item.rate))
                        DropdownMenuItem(
                          value: item.rate,
                          child: Text('${item.rate}x'),
                        ),
                    ],
                    onChanged: (r) => service.configure(rate: r),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
