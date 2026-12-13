import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../library_service.dart';
import '../server/audiobookshelf_client.dart';
import '../server/remote_client.dart';
import '../server/remote_library_service.dart';
import 'progress_sync.dart';

/// Opt-in progress exchange with Audiobookshelf (CP-03b), following the
/// Plex conventions: a durable three-way merge in which concurrent changes
/// need a choice (neither the larger position nor the newer clock wins), and
/// incoming positions never move a book that is open.
///
/// Positions are exchanged in book time and mapped to (track, offset) with
/// the server's per-file durations, so a book resumes across track
/// boundaries on any client. Finished local listening sessions are uploaded
/// for the server's statistics with ids derived from the local history rows;
/// the server stores sessions by id and sets their listening time, so a
/// replayed upload never counts time twice. The agreed position is written
/// after any sessions, so a session can never override it.
class AbsProgressService extends ChangeNotifier implements ProgressSync {
  static const _uuid = Uuid();
  final LibraryService library;
  final RemoteLibraryService remote;
  final bool Function(String) isBookOpen;
  final DateTime Function() now;
  final Map<String, dynamic> _records = {};

  /// Connection id → when sync was enabled (ms). Only listening after that
  /// is uploaded.
  final Map<String, int> _enabled = {};
  @override
  final Map<String, String> issues = {};
  @override
  final Set<String> conflicts = {};
  Future<void>? _loading;
  Future<void> _pending = Future.value();
  Timer? _timer;
  bool _automaticRunning = false;
  bool _disposed = false;

  AbsProgressService(
    this.library,
    this.remote, {
    bool Function(String)? isBookOpen,
    DateTime Function()? now,
  }) : isBookOpen = isBookOpen ?? ((_) => false),
       now = now ?? DateTime.now;

  @override
  Set<String> get enabled => Set.unmodifiable(_enabled.keys);

  Future<File> _file() async =>
      File('${(await library.storageDirectory()).path}/abs-progress.json');

  @override
  Future<void> init() => _loading ??= _load();
  Future<void> _load() async {
    final file = await _file();
    if (!await file.exists()) return;
    if (await file.length() > 4 * 1024 * 1024) {
      throw const FormatException('Sync state is too large.');
    }
    final data = jsonDecode(await file.readAsString()) as Map;
    _enabled.addAll((data['enabled'] as Map).cast<String, int>());
    _records.addAll((data['records'] as Map).cast<String, dynamic>());
  }

  Future<void> _save() async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({'schema': 1, 'enabled': _enabled, 'records': _records}),
      flush: true,
    );
    await temporary.rename(file.path);
  }

  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _pending.then((_) => operation());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  @override
  Future<void> setEnabled(String connectionId, bool enabled) => _serial(
    () async {
      if (_disposed) throw StateError('Progress sync is shutting down');
      await init();
      await remote.init();
      final connection = remote.connections
          .where((c) => c.id == connectionId && c.kind == 'audiobookshelf')
          .firstOrNull;
      if (connection == null) {
        throw const FormatException('Choose an Audiobookshelf connection.');
      }
      if (enabled) {
        _enabled.putIfAbsent(connectionId, () => now().millisecondsSinceEpoch);
      } else {
        _enabled.remove(connectionId);
      }
      await _save();
      if (!_disposed) notifyListeners();
    },
  );

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 30), (_) {
      if (_automaticRunning || _disposed) return;
      _automaticRunning = true;
      synchronize().whenComplete(() => _automaticRunning = false).ignore();
    });
  }

  @override
  Future<Map<String, Object?>> synchronize({String? bookId, String? choice}) =>
      _serial(() async {
        if (_disposed) throw StateError('Progress sync is shutting down');
        await init();
        await remote.init();
        if (choice != null &&
            (!{'local', 'remote'}.contains(choice) || bookId == null)) {
          throw const FormatException('Resolve one book with local or remote.');
        }
        final links = await library.db.select(library.db.remoteLinks).get();
        for (final link in links) {
          if (bookId != null && link.bookId != bookId) continue;
          final connection = remote.connections
              .where(
                (c) =>
                    _enabled.containsKey(c.id) &&
                    c.kind == 'audiobookshelf' &&
                    c.url.toString() == link.serverUrl &&
                    'audiobookshelf:${c.username}' == link.userId,
              )
              .firstOrNull;
          if (connection == null) continue;
          if (isBookOpen(link.bookId) && choice == 'remote') {
            throw StateError(
              'Pause and unload this book before applying remote progress.',
            );
          }
          final client = remote.createClient(connection);
          try {
            issues.remove(link.bookId);
            await _sync(
              link,
              connection,
              client.audiobookshelf!,
              choice: choice,
            );
          } catch (error) {
            // HTTP errors are deliberately not echoed: they can include URLs.
            issues[link.bookId] = error is StateError
                ? error.message.toString()
                : 'Audiobookshelf sync failed. Local progress is safe; retry '
                      'when the server is available.';
          } finally {
            client.close();
          }
        }
        await _save();
        if (!_disposed) notifyListeners();
        return status();
      });

  Map<String, Object?> status() => {
    'enabled': _enabled.keys.toList(),
    'conflicts': conflicts.toList(),
    'issues': Map.of(issues),
  };

  /// Book time of a local (track, offset) position.
  static int _bookMs(List<BookTrack> tracks, int index, int offset) =>
      tracks.take(index).fold<int>(0, (n, t) => n + (t.durationMs ?? 0)) +
      offset;

  /// The (track, offset) a book time falls in; the end stays in the last
  /// track.
  static ({int index, int offset}) _trackPosition(
    List<BookTrack> tracks,
    int bookMs,
  ) {
    var start = 0;
    for (var i = 0; i < tracks.length; i++) {
      final length = tracks[i].durationMs ?? 0;
      if (bookMs < start + length || i == tracks.length - 1) {
        return (index: i, offset: (bookMs - start).clamp(0, length));
      }
      start += length;
    }
    return (index: 0, offset: 0);
  }

  Future<void> _sync(
    RemoteLink link,
    RemoteConnection connection,
    AudiobookshelfClient client, {
    String? choice,
  }) async {
    final book = await library.getBook(link.bookId);
    if (book == null) return;
    final tracks = await library.db.tracksFor(book.id);
    final server = await client.streamTracks(link.itemId);
    if (tracks.isEmpty ||
        server.length != tracks.length ||
        server.any((t) => t.duration == null)) {
      throw StateError(
        'The server’s track layout cannot be matched safely. Add the book '
        'again before syncing.',
      );
    }
    for (var i = 0; i < tracks.length; i++) {
      final known = tracks[i].durationMs;
      if (known != null &&
          (known - server[i].duration!.inMilliseconds).abs() > 2000) {
        throw StateError(
          'Server durations no longer match this book. Add it again before '
          'syncing.',
        );
      }
    }
    final layout = [for (final t in server) t.path];
    final previous = _records[book.id] as Map?;
    if (previous != null &&
        jsonEncode(previous['layout']) != jsonEncode(layout)) {
      throw StateError(
        'The book changed on the server. Disable sync and add it again.',
      );
    }
    final total = tracks.fold<int>(0, (n, t) => n + (t.durationMs ?? 0));
    var index = tracks.indexWhere(
      (t) => t.filePath == book.lastPositionFilePath,
    );
    if (index < 0) index = 0;
    // Compare at whole seconds: the server keeps fractional seconds, and a
    // sub-second difference is not a different place.
    final localSeconds = (_bookMs(tracks, index, book.lastPositionMs) / 1000)
        .round();
    final incoming = await client.progress(link.itemId);
    final remoteSeconds = ((incoming?.position.inMilliseconds ?? 0) / 1000)
        .round();
    final sessions = ((previous?['sessions'] as List?) ?? const [])
        .cast<String>()
        .toSet();
    void record(int agreed) => _records[book.id] = {
      'layout': layout,
      'local': agreed,
      'remote': agreed,
      'sessions': sessions.toList(),
    };

    var localChanged = previous == null
        ? book.lastPlayedAtMs != null || localSeconds > 0
        : previous['local'] != localSeconds;
    var remoteChanged = previous == null
        ? incoming != null && remoteSeconds > 0
        : previous['remote'] != remoteSeconds;
    if (localSeconds == remoteSeconds) {
      localChanged = remoteChanged = false;
    }
    if (choice == 'local') {
      localChanged = true;
      remoteChanged = false;
    }
    if (choice == 'remote') {
      localChanged = false;
      remoteChanged = true;
    }
    if (localChanged && remoteChanged) {
      // Sessions wait as well: they carry a position.
      conflicts.add(book.id);
      return;
    }
    int agreed;
    if (remoteChanged) {
      if (isBookOpen(book.id)) {
        issues[book.id] =
            'Remote progress is ready. Close this book to apply it safely.';
        return;
      }
      // A network response must never overwrite progress changed meanwhile.
      final current = await library.getBook(book.id);
      if (current == null ||
          current.lastPositionMs != book.lastPositionMs ||
          current.lastPositionFilePath != book.lastPositionFilePath) {
        conflicts.add(book.id);
        return;
      }
      final target = _trackPosition(tracks, remoteSeconds * 1000);
      await library.updateProgress(
        book.id,
        tracks[target.index].filePath,
        Duration(milliseconds: target.offset),
        Duration(milliseconds: _bookMs(tracks, target.index, target.offset)),
        Duration(milliseconds: total),
        isPlaying: false,
      );
      agreed = remoteSeconds;
    } else {
      agreed = localSeconds;
    }

    // Listening since sync was enabled, once per local history row.
    final since = _enabled[connection.id] ?? 0;
    final history =
        await (library.db.select(library.db.listeningHistory)..where(
              (h) =>
                  h.bookId.equals(book.id) &
                  h.endedAtMs.isNotNull() &
                  h.startedAtMs.isBiggerOrEqualValue(since) &
                  h.listenedMs.isBiggerThanValue(0),
            ))
            .get();
    var uploaded = false;
    for (final row in history) {
      final id = _uuid.v5(
        Namespace.url.value,
        'crisperplayer:history:${row.id}',
      );
      if (sessions.contains(id)) continue;
      await client.syncSession(
        id: id,
        itemPath: link.itemId,
        title: book.title,
        author: book.author,
        bookDuration: Duration(milliseconds: total),
        start: Duration(milliseconds: row.startMs),
        end: Duration(milliseconds: row.endMs),
        listened: Duration(milliseconds: row.listenedMs),
        startedAt: DateTime.fromMillisecondsSinceEpoch(row.startedAtMs),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(row.endedAtMs!),
      );
      sessions.add(id);
      uploaded = true;
    }

    if (localChanged || uploaded || (incoming == null && agreed > 0)) {
      await client.setProgress(
        link.itemId,
        position: Duration(seconds: agreed),
        duration: Duration(milliseconds: total),
        finished: book.isFinished,
      );
      final confirmed = await client.progress(link.itemId);
      if (confirmed == null ||
          (confirmed.position.inMilliseconds / 1000).round() != agreed) {
        throw StateError('Audiobookshelf did not keep this position. Retry.');
      }
    }
    record(agreed);
    conflicts.remove(book.id);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }

  Future<void> shutdown() async {
    dispose();
    await _pending;
  }
}
