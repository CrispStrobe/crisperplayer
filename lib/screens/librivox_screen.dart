import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/providers.dart';
import '../services/catalog/librivox.dart';

/// Search the LibriVox catalog of public-domain audiobooks and import a
/// title as one offline book.
class LibriVoxScreen extends ConsumerStatefulWidget {
  const LibriVoxScreen({super.key});

  @override
  ConsumerState<LibriVoxScreen> createState() => _LibriVoxScreenState();
}

class _LibriVoxScreenState extends ConsumerState<LibriVoxScreen> {
  final _query = TextEditingController();
  LibriVoxField _field = LibriVoxField.title;
  String _language = '';
  List<LibriVoxBook>? _results;
  bool _busy = false;
  bool _more = false;
  String? _error;
  int _generation = 0;

  static const _languages = [
    '',
    'English',
    'German',
    'French',
    'Spanish',
    'Italian',
    'Dutch',
    'Portuguese',
    'Russian',
    'Chinese',
    'Japanese',
    'Latin',
  ];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search({bool append = false}) async {
    final text = _query.text.trim();
    if (text.isEmpty) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      if (!append) _results = null;
    });
    try {
      final offset = append ? _pagesLoaded * LibriVoxClient.pageSize : 0;
      final client = ref.read(libriVoxClientProvider);
      // Fetch the unfiltered page to know whether more pages exist; the
      // language filter applies locally.
      final page = await client.search(text, field: _field, offset: offset);
      if (!mounted || generation != _generation) return;
      final lang = _language.toLowerCase();
      setState(() {
        _pagesLoaded = append ? _pagesLoaded + 1 : 1;
        _results = [
          ...(append ? _results ?? [] : []),
          ...page.where(
            (b) => lang.isEmpty || b.language.toLowerCase() == lang,
          ),
        ];
        _more = page.length >= LibriVoxClient.pageSize;
        _busy = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _busy = false;
        _error = '$error';
      });
    }
  }

  int _pagesLoaded = 0;

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: const Text('LibriVox audiobooks')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('librivox-query'),
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: _field == LibriVoxField.title
                          ? 'Title begins with'
                          : 'Author last name',
                      hintText: _field == LibriVoxField.title
                          ? 'Alice, Pride and…'
                          : 'Austen, Carroll…',
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<LibriVoxField>(
                  value: _field,
                  onChanged: (f) {
                    if (f != null) setState(() => _field = f);
                  },
                  items: [
                    for (final f in LibriVoxField.values)
                      DropdownMenuItem(
                        value: f,
                        child: Text(
                          f == LibriVoxField.title ? 'Title' : 'Author',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text('Language'),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  key: const ValueKey('librivox-language'),
                  value: _language,
                  onChanged: (v) {
                    setState(() => _language = v ?? '');
                    if (_results != null) _search();
                  },
                  items: [
                    for (final l in _languages)
                      DropdownMenuItem(
                        value: l,
                        child: Text(l.isEmpty ? 'Any' : l),
                      ),
                  ],
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _busy ? null : _search,
                  child: const Text('Search'),
                ),
              ],
            ),
          ),
          if (_busy && results == null) const LinearProgressIndicator(),
          Expanded(
            child: results == null
                ? _Intro(error: _error)
                : ListView.builder(
                    itemCount: results.length + 1,
                    itemBuilder: (context, i) {
                      if (i == results.length) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              if (results.isEmpty)
                                const Text('No audiobooks found'),
                              if (_error != null)
                                Text(
                                  _error!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              if (_more)
                                OutlinedButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _search(append: true),
                                  child: const Text('More results'),
                                ),
                              const SizedBox(height: 8),
                              const _Credit(),
                            ],
                          ),
                        );
                      }
                      final book = results[i];
                      return ListTile(
                        key: ValueKey('librivox-${book.id}'),
                        leading: const Icon(Icons.menu_book),
                        title: Text(book.title),
                        subtitle: Text(
                          [
                            if (book.authorNames.isNotEmpty) book.authorNames,
                            if (book.language.isNotEmpty) book.language,
                            if (book.duration > Duration.zero)
                              _hours(book.duration),
                            if (book.readers.length > 1)
                              '${book.readers.length} readers'
                            else if (book.readers.length == 1)
                              'read by ${book.readers.single}',
                          ].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          showDragHandle: true,
                          builder: (_) => LibriVoxDetails(book: book),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

String _hours(Duration d) {
  final minutes = d.inMinutes;
  return minutes >= 60
      ? '${minutes ~/ 60} h ${minutes % 60} min'
      : '$minutes min';
}

class _Intro extends StatelessWidget {
  final String? error;
  const _Intro({this.error});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (error != null) ...[
          Text(error!, style: TextStyle(color: cs.error)),
          const SizedBox(height: 16),
        ],
        Icon(Icons.local_library, size: 48, color: cs.primary),
        const SizedBox(height: 12),
        Text(
          'Search free public-domain audiobooks read by LibriVox volunteers. '
          'Your search is sent to librivox.org; importing downloads the '
          'recording from the Internet Archive and keeps it offline.',
          textAlign: TextAlign.center,
          style: TextStyle(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        const _Credit(),
      ],
    );
  }
}

class _Credit extends StatelessWidget {
  const _Credit();
  @override
  Widget build(BuildContext context) => Text(
    'Catalog: librivox.org. $libriVoxRightsNote',
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodySmall,
  );
}

/// Credits, rights note and the one-time import of a project.
class LibriVoxDetails extends ConsumerStatefulWidget {
  final LibriVoxBook book;
  const LibriVoxDetails({super.key, required this.book});

  @override
  ConsumerState<LibriVoxDetails> createState() => _LibriVoxDetailsState();
}

class _LibriVoxDetailsState extends ConsumerState<LibriVoxDetails> {
  String? _bookId;
  bool _importing = false;
  String _status = '';
  double? _fraction;
  String? _error;

  @override
  void initState() {
    super.initState();
    ref.read(libriVoxImporterProvider).importedBook(widget.book.id).then((id) {
      if (mounted) setState(() => _bookId = id);
    });
  }

  Future<void> _import() async {
    setState(() {
      _importing = true;
      _error = null;
      _status = 'Reading the project feed…';
    });
    try {
      final id = await ref
          .read(libriVoxImporterProvider)
          .import(
            widget.book,
            onProgress: (section, sections, received, total) {
              if (!mounted) return;
              setState(() {
                _status = 'Downloading part $section of $sections';
                _fraction =
                    ((section - 1) +
                        (total == null || total <= 0 ? 0 : received / total)) /
                    sections;
              });
            },
          );
      if (mounted) setState(() => _bookId = id);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _play(String id) async {
    final svc = ref.read(playbackProvider);
    final router = GoRouter.of(context);
    Navigator.pop(context);
    if (svc.currentBookId != id) await svc.loadBook(id);
    router.push('/player/$id');
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final theme = Theme.of(context);
    Widget row(String label, String value) => value.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: value),
                ],
              ),
            ),
          );
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(book.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          row(
            'Author',
            [
              for (final a in book.authors)
                [
                  a.name,
                  if (libriVoxAuthorLifespan(a).isNotEmpty)
                    '(${libriVoxAuthorLifespan(a)})',
                ].join(' '),
            ].join(', '),
          ),
          row('Translator', book.translators.map((t) => t.name).join(', ')),
          row('Read by', book.readers.join(', ')),
          row('Language', book.language),
          row('First published', book.copyrightYear),
          row(
            'Length',
            book.duration > Duration.zero
                ? '${_hours(book.duration)} in ${book.sections.length} parts'
                : '',
          ),
          if (book.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(book.description),
          ],
          const SizedBox(height: 12),
          Text(libriVoxRightsNote, style: theme.textTheme.bodySmall),
          if (book.catalogUrl != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.open_in_new),
                label: const Text('Catalog page on librivox.org'),
                onPressed: () => launchUrl(
                  book.catalogUrl!,
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (_importing) ...[
            LinearProgressIndicator(value: _fraction),
            const SizedBox(height: 6),
            Text(_status),
            TextButton(
              onPressed: () => ref.read(libriVoxImporterProvider).cancel(),
              child: const Text('Cancel'),
            ),
          ] else if (_bookId != null)
            FilledButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: const Text('Play (in your library)'),
              onPressed: () => _play(_bookId!),
            )
          else
            FilledButton.icon(
              icon: const Icon(Icons.download),
              label: const Text('Add to library'),
              onPressed: _import,
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
