import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/providers.dart';
import '../services/db/app_database.dart';
import '../utils/format.dart';

/// Album-first entry point. Audiobooks keep their chapter-oriented library;
/// music is browsed by artist and album and plays through the same coordinator.
class MusicScreen extends ConsumerWidget {
  const MusicScreen({super.key});

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    try {
      final library = ref.read(libraryServiceProvider);
      final paths = await library.pickAudioFiles();
      if (paths.isEmpty) return;
      await library.importMusic(paths);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              paths.length == 1
                  ? 'Imported 1 track'
                  : 'Imported ${paths.length} tracks as one album',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Import failed: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(libraryBooksProvider);
    final albums =
        (booksAsync.value ?? []).where((b) => b.mediaType == 'music').toList()
          ..sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Music'),
          actions: [
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Import album',
              onPressed: () => _import(context, ref),
            ),
          ],
          bottom: albums.isEmpty
              ? null
              : const TabBar(
                  tabs: [
                    Tab(icon: Icon(Icons.album_outlined), text: 'Albums'),
                    Tab(icon: Icon(Icons.people_outline), text: 'Artists'),
                  ],
                ),
        ),
        body: booksAsync.when(
          data: (_) => albums.isEmpty
              ? _empty(context, ref)
              : TabBarView(
                  children: [
                    _AlbumList(albums: albums),
                    _ArtistList(albums: albums),
                  ],
                ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Error: $error')),
        ),
      ),
    );
  }

  Widget _empty(BuildContext context, WidgetRef ref) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.library_music_outlined,
            size: 72,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          const Text(
            'No albums yet',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Import an album folder or select its tracks. Embedded title, '
            'artist, disc and track tags keep the album in order.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _import(context, ref),
            icon: const Icon(Icons.library_add),
            label: const Text('Import album'),
          ),
        ],
      ),
    ),
  );
}

String _artistName(Book album) => album.albumArtist.trim().isNotEmpty
    ? album.albumArtist.trim()
    : album.author.trim().isNotEmpty
    ? album.author.trim()
    : 'Unknown artist';

class _AlbumList extends StatelessWidget {
  final List<Book> albums;
  const _AlbumList({required this.albums});

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.only(bottom: 96),
    itemCount: albums.length,
    itemBuilder: (_, index) => _AlbumTile(album: albums[index]),
  );
}

class _AlbumTile extends StatelessWidget {
  final Book album;
  const _AlbumTile({required this.album});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        key: ValueKey('album-${album.id}'),
        leading: _Cover(album: album, size: 56),
        title: Text(album.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [
            _artistName(album),
            if (album.year.isNotEmpty) album.year,
            if (album.totalDurationMs > 0)
              formatDuration(Duration(milliseconds: album.totalDurationMs)),
          ].join(' • '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showAlbum(context, album),
        tileColor: cs.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _ArtistList extends StatelessWidget {
  final List<Book> albums;
  const _ArtistList({required this.albums});

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Book>>{};
    for (final album in albums) {
      groups.putIfAbsent(_artistName(album), () => []).add(album);
    }
    final artists = groups.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: artists.length,
      itemBuilder: (_, index) {
        final artist = artists[index];
        final items = groups[artist]!;
        return ExpansionTile(
          key: ValueKey('artist-$artist'),
          leading: CircleAvatar(child: Text(artist.characters.first)),
          title: Text(artist),
          subtitle: Text(
            items.length == 1 ? '1 album' : '${items.length} albums',
          ),
          children: [
            for (final album in items)
              ListTile(
                contentPadding: const EdgeInsets.only(left: 28, right: 16),
                leading: _Cover(album: album, size: 40),
                title: Text(
                  album.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  album.year.isEmpty ? 'Album' : 'Album • ${album.year}',
                ),
                onTap: () => showAlbum(context, album),
              ),
          ],
        );
      },
    );
  }
}

class _Cover extends StatelessWidget {
  final Book album;
  final double size;
  const _Cover({required this.album, required this.size});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: size,
        height: size,
        child: album.coverPath.isNotEmpty
            ? Image.file(
                File(album.coverPath),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(cs),
              )
            : _fallback(cs),
      ),
    );
  }

  Widget _fallback(ColorScheme cs) => ColoredBox(
    color: cs.primaryContainer,
    child: Icon(Icons.album, size: size * .6, color: cs.onPrimaryContainer),
  );
}

Future<void> showAlbum(BuildContext context, Book album) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _AlbumSheet(album: album),
  );
}

class _AlbumSheet extends ConsumerWidget {
  final Book album;
  const _AlbumSheet({required this.album});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracksAsync = ref.watch(tracksProvider(album.id));
    final playback = ref.watch(playbackProvider);
    final cs = Theme.of(context).colorScheme;

    Future<void> start({int? trackIndex, bool? shuffle}) async {
      final router = GoRouter.of(context);
      try {
        await playback.playAlbum(
          album.id,
          trackIndex: trackIndex,
          shuffle: shuffle,
        );
        if (!context.mounted) return;
        Navigator.pop(context);
        router.push('/player/${album.id}');
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Could not play: $error')));
        }
      }
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Cover(album: album, size: 96),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          album.title,
                          style: Theme.of(context).textTheme.titleLarge,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _artistName(album),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (album.year.isNotEmpty) album.year,
                            if (album.genre.isNotEmpty) album.genre,
                            if (album.totalDurationMs > 0)
                              formatDuration(
                                Duration(milliseconds: album.totalDurationMs),
                              ),
                          ].join(' • '),
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => start(),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => start(shuffle: true),
                      icon: const Icon(Icons.shuffle),
                      label: const Text('Shuffle'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Flexible(
              child: tracksAsync.when(
                data: (tracks) {
                  if (tracks.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('This album has no playable tracks.'),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: tracks.length,
                    itemBuilder: (_, index) {
                      final track = tracks[index];
                      final active =
                          playback.currentBookId == album.id &&
                          playback.state.currentIndex == index;
                      final title = track.trackTitle?.trim();
                      return ListTile(
                        key: ValueKey('track-${album.id}-$index'),
                        leading: active
                            ? Icon(Icons.equalizer, color: cs.primary)
                            : Text(
                                track.trackNumber == null
                                    ? '${index + 1}'
                                    : '${track.trackNumber}',
                              ),
                        title: Text(
                          title == null || title.isEmpty
                              ? 'Track ${index + 1}'
                              : title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: track.discNumber == null
                            ? null
                            : Text('Disc ${track.discNumber}'),
                        trailing: track.durationMs == null
                            ? null
                            : Text(
                                formatDuration(
                                  Duration(milliseconds: track.durationMs!),
                                ),
                              ),
                        onTap: () => start(trackIndex: index),
                      );
                    },
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not read tracks: $error'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
