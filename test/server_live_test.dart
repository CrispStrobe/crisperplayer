// Opt-in checks against real servers; skipped unless configured:
//
//   CRISPER_LIVE_ABS_URL, CRISPER_LIVE_ABS_USER, CRISPER_LIVE_ABS_PASSWORD
//     (start Audiobookshelf with ACCESS_TOKEN_EXPIRY=3 to exercise renewal)
//   CRISPER_LIVE_SUBSONIC_URL, CRISPER_LIVE_SUBSONIC_USER,
//     CRISPER_LIVE_SUBSONIC_PASSWORD
//
// Each server needs at least one library with one multi-track book/album.
// See docs/AUDIOBOOKSHELF.md and docs/SUBSONIC.md for the tested versions.
import 'dart:io';

import 'package:crisperplayer/services/server/remote_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

String? _env(String name) {
  final value = Platform.environment[name];
  return value == null || value.isEmpty ? null : value;
}

RemoteClient _client(String kind, String prefix) => RemoteClient(
  RemoteConnection(
    id: 'live',
    name: 'live',
    kind: kind,
    url: _env('${prefix}_URL')!,
    username: _env('${prefix}_USER') ?? '',
    secret: _env('${prefix}_PASSWORD')!,
    allowLocalHttp: true,
  ),
);

/// Fetches two bytes of a stream URL with a Range request.
Future<int> _rangeStatus(Uri url) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(url);
    request.headers.set('range', 'bytes=100-101');
    final response = await request.close();
    final bytes = await response.expand((b) => b).toList();
    expect(bytes, hasLength(2));
    return response.statusCode;
  } finally {
    client.close();
  }
}

/// Walks folders until one holds audio files; returns its path.
Future<String> _firstBook(RemoteClient client) async {
  var path = '';
  for (var depth = 0; depth < 3; depth++) {
    final rows = await client.browse(path);
    if (rows.any((r) => r.type == 'file')) return path;
    // Albums, not the (possibly empty) Subsonic playlists folder.
    path = rows.firstWhere((r) => r.type == 'folder' && r.path != '/_pl').path;
  }
  return path;
}

void main() {
  HttpOverrides.global = null;

  group('Audiobookshelf', () {
    final configured = _env('CRISPER_LIVE_ABS_URL') != null;
    test(
      'browse, chapters, download and session renewal',
      () async {
        final client = _client('audiobookshelf', 'CRISPER_LIVE_ABS');
        addTearDown(client.close);
        final book = await _firstBook(client);
        final tracks = await client.tracks(book);
        expect(tracks, isNotEmpty);
        final info = (await client.serverBook(book))!;
        expect(info.title, isNotEmpty);
        for (var i = 1; i < info.chapters.length; i++) {
          expect(
            info.chapters[i].start,
            greaterThanOrEqualTo(info.chapters[i - 1].start),
          );
        }
        // With ACCESS_TOKEN_EXPIRY=3 this request needs a renewed session.
        await Future<void>.delayed(const Duration(seconds: 5));
        final dir = await Directory.systemTemp.createTemp('abs_live_');
        addTearDown(() => dir.delete(recursive: true));
        final file = File('${dir.path}/track');
        await client.download(tracks.first.path, file);
        expect(await file.length(), tracks.first.size ?? greaterThan(0));
        final streams = await client.streamTracks(book);
        expect(streams.map((t) => t.path), tracks.map((t) => t.path));
        expect(streams.every((t) => t.duration != null), isTrue);
        expect(
          await _rangeStatus(await client.streamUrl(streams.last.path)),
          206,
          reason: 'seeking needs range support',
        );
      },
      skip: configured ? false : 'Set CRISPER_LIVE_ABS_* to run',
      timeout: const Timeout(Duration(minutes: 2)),
    );
    test(
      'progress round-trips in book time; a replayed session is stored once',
      () async {
        final client = _client('audiobookshelf', 'CRISPER_LIVE_ABS');
        addTearDown(client.close);
        final book = await _firstBook(client);
        final abs = client.audiobookshelf!;
        await abs.setProgress(
          book,
          position: const Duration(milliseconds: 31500),
          duration: const Duration(seconds: 60),
          finished: false,
        );
        expect(
          (await abs.progress(book))!.position,
          const Duration(milliseconds: 31500),
        );
        final id = const Uuid().v4();
        final past = DateTime.now().subtract(const Duration(hours: 1));
        for (var i = 0; i < 2; i++) {
          await abs.syncSession(
            id: id,
            itemPath: book,
            title: 'Live check',
            author: '',
            bookDuration: const Duration(seconds: 60),
            start: Duration.zero,
            end: const Duration(seconds: 5),
            listened: const Duration(seconds: 5),
            startedAt: past,
            updatedAt: past,
          );
        }
        // An older session leaves the newer progress alone.
        expect(
          (await abs.progress(book))!.position,
          const Duration(milliseconds: 31500),
        );
      },
      skip: configured ? false : 'Set CRISPER_LIVE_ABS_* to run',
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });

  group('WebDAV', () {
    final configured = _env('CRISPER_LIVE_WEBDAV_URL') != null;
    test(
      'streams through the loopback relay with ranges',
      () async {
        final client = _client('webdav', 'CRISPER_LIVE_WEBDAV');
        addTearDown(client.close);
        final book = await _firstBook(client);
        final streams = await client.streamTracks(book);
        expect(streams, isNotEmpty);
        final url = await client.streamUrl(streams.first.path);
        expect(url.host, '127.0.0.1');
        expect(
          url.toString(),
          isNot(contains(_env('CRISPER_LIVE_WEBDAV_PASSWORD')!)),
        );
        final out = File(
          '${(await Directory.systemTemp.createTemp('dav_live_')).path}/a',
        );
        addTearDown(() => out.parent.delete(recursive: true));
        final entry = (await client.tracks(book)).first;
        await client.download(entry.path, out);
        final whole = await out.readAsBytes();
        final http = HttpClient();
        addTearDown(http.close);
        final request = await http.getUrl(url);
        request.headers.set('range', 'bytes=100-299');
        final response = await request.close();
        final bytes = await response.fold<List<int>>(
          [],
          (a, b) => a..addAll(b),
        );
        expect(response.statusCode, 206);
        expect(bytes, whole.sublist(100, 300));
      },
      skip: configured ? false : 'Set CRISPER_LIVE_WEBDAV_* to run',
    );
  });

  group('Jellyfin', () {
    final configured = _env('CRISPER_LIVE_JELLYFIN_URL') != null;
    test(
      'browse, durations, seekable stream, download and position',
      () async {
        final client = _client('jellyfin', 'CRISPER_LIVE_JELLYFIN');
        addTearDown(client.close);
        final book = await _firstBook(client);
        final streams = await client.streamTracks(book);
        expect(streams, isNotEmpty);
        expect(streams.every((t) => t.duration != null), isTrue);
        expect(
          await _rangeStatus(await client.streamUrl(streams.first.path)),
          206,
        );
        final out = File(
          '${(await Directory.systemTemp.createTemp('jf_live_')).path}/a',
        );
        addTearDown(() => out.parent.delete(recursive: true));
        await client.download(streams.first.path, out);
        expect(await out.length(), greaterThan(0));
        final jf = client.jellyfin!;
        await jf.setUserData(
          streams.first.path,
          position: const Duration(seconds: 7),
          played: false,
        );
        expect(
          (await jf.userData(streams.first.path))!.position,
          const Duration(seconds: 7),
        );
        // The children listing carries the same place, for book resume.
        final places = await jf.positions(book);
        final place = places[streams.first.path.split('/').last]!;
        expect(place.position, const Duration(seconds: 7));
        expect(place.at, isNotNull);
      },
      skip: configured ? false : 'Set CRISPER_LIVE_JELLYFIN_* to run',
    );
  });

  group('Subsonic', () {
    final configured = _env('CRISPER_LIVE_SUBSONIC_URL') != null;
    test(
      'browse, album details and download',
      () async {
        final client = _client('subsonic', 'CRISPER_LIVE_SUBSONIC');
        addTearDown(client.close);
        final album = await _firstBook(client);
        final book = album;
        final tracks = await client.tracks(album);
        expect(tracks, isNotEmpty);
        final info = (await client.serverBook(album))!;
        expect(info.music, isTrue);
        final dir = await Directory.systemTemp.createTemp('subsonic_live_');
        addTearDown(() => dir.delete(recursive: true));
        final file = File('${dir.path}/track');
        await client.download(tracks.first.path, file);
        expect(await file.length(), tracks.first.size ?? greaterThan(0));
        final streams = await client.streamTracks(book);
        expect(streams.map((t) => t.path), tracks.map((t) => t.path));
        expect(streams.every((t) => t.duration != null), isTrue);
        expect(
          await _rangeStatus(await client.streamUrl(streams.last.path)),
          206,
          reason: 'seeking needs range support',
        );
        // A playlist in its own order, streamed like an album.
        final subsonic = client.subsonic!;
        final songIds = [for (final t in streams) t.path.split('/').last];
        final listId = await subsonic.createPlaylistForTest(
          'Live check',
          songIds.reversed.toList(),
        );
        try {
          final listed = await client.streamTracks('/_pl/$listId');
          expect([
            for (final t in listed) t.path.split('/').last,
          ], songIds.reversed.toList());
          expect(listed.first.name, startsWith('01 '));
        } finally {
          await subsonic.deletePlaylistForTest(listId);
        }
        // One finished play, reported through scrobble.
        await client.subsonic!.scrobble(
          streams.first.path.split('/').last,
          DateTime.now().subtract(const Duration(minutes: 1)),
        );
      },
      skip: configured ? false : 'Set CRISPER_LIVE_SUBSONIC_* to run',
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });
}
