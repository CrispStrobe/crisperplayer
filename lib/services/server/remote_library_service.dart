import 'package:crisp_storage/crisp_storage.dart'
    show
        StoredList,
        TransferOperation,
        TransferScheduler,
        ScheduledTransfer,
        TransferCancelled;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../library_service.dart';
import 'credential_store.dart';
import 'audiobookshelf_client.dart';
import 'remote_client.dart';
import 'progress_notifications.dart';
import '../db/app_database.dart';

class RemoteDownload {
  final String id, connectionId, path, title, author;
  final bool file;
  String phase = 'paused';
  String? error;
  int bytes = 0;
  RemoteDownload({
    required this.id,
    required this.connectionId,
    required this.path,
    required this.title,
    this.author = '',
    this.file = false,
  });
  Map<String, Object?> toJson() => {
    'id': id,
    'connectionId': connectionId,
    'path': path,
    'title': title,
    'author': author,
    'file': file,
    'phase': phase,
    'error': error,
    'bytes': bytes,
  };
  factory RemoteDownload.fromJson(Map<String, dynamic> row) => RemoteDownload(
    id: row['id'] as String,
    connectionId: row['connectionId'] as String,
    path: row['path'] as String,
    title: row['title'] as String,
    author: row['author'] as String? ?? '',
    file: row['file'] == true,
  );
}

class _DownloadOperation implements TransferOperation {
  final _cancelled = Completer<void>();
  @override
  bool get isCancelled => _cancelled.isCompleted;
  @override
  Future<void> get cancellationFuture => _cancelled.future;
  @override
  bool get isPaused => false;
  @override
  Future<void>? get pauseFuture => null;
  @override
  void cancel() {
    if (!isCancelled) _cancelled.complete();
  }
}

class RemoteLibraryService extends ChangeNotifier {
  final LibraryService library;
  final ServerCredentialStore credentials;
  final List<RemoteConnection> _connections = [];
  final Map<String, RemoteDownload> _downloads = {};
  bool _loaded = false, _disposed = false, _pausing = false;
  late final _progressNotifications = ProgressNotifications(() {
    if (!_disposed) notifyListeners();
  });
  late final _queue = TransferScheduler<_DownloadOperation>(
    maxConcurrent: 1,
    maxRetries: 2,
    onChanged: _changed,
  );
  final _scheduled = <String, _DownloadOperation>{};
  final _preparing = <String>{};
  bool get busy => _queue.hasActive || _queue.pendingCount > 0;
  int get downloadedBytes => _active?.bytes ?? 0;
  RemoteDownload? get _current =>
      _active ??
      (_queue.activeTasks.isEmpty
          ? null
          : _downloads[_queue.activeTasks.first.id]);
  String? get downloadName => _current?.title;
  bool get canPause => ['downloading', 'retrying'].contains(_current?.phase);
  RemoteDownload? _active;
  RemoteClient? _activeClient;
  Future<void>? _loading;
  late final StoredList<RemoteConnection> _profiles = StoredList(
    read: credentials.read,
    write: credentials.write,
    decode: RemoteConnection.fromJson,
    encode: (c) => c.toJson(credentials: true),
  );
  RemoteLibraryService(this.library, {ServerCredentialStore? credentials})
    : credentials = credentials ?? KeychainCredentialStore();
  List<RemoteConnection> get connections => List.unmodifiable(_connections);
  List<RemoteDownload> get downloads => List.unmodifiable(_downloads.values);
  void _changed() {
    _progressNotifications.flush();
  }

  Future<Directory> _root() async =>
      Directory(p.join((await library.storageDirectory()).path, 'downloads'));
  Future<Directory> _directory(String id) async {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(id)) {
      throw const FormatException('Invalid download ID');
    }
    return Directory(p.join((await _root()).path, id));
  }

  Future<void> init() {
    if (_loaded) return Future.value();
    return _loading ??= _load().catchError((Object error) {
      _loading = null;
      throw error;
    });
  }

  Future<void> _load() async {
    final connections = await _profiles.getAll();
    final root = await _root();
    final jobs = <RemoteDownload>[];
    if (await root.exists()) {
      await for (final entry in root.list(followLinks: false)) {
        if (entry is! Directory ||
            !RegExp(r'^[a-f0-9]{64}$').hasMatch(p.basename(entry.path))) {
          continue;
        }
        try {
          final manifest = File(p.join(entry.path, 'job.json'));
          if (await manifest.length() > 64 * 1024) continue;
          final job = RemoteDownload.fromJson(
            (jsonDecode(await manifest.readAsString()) as Map)
                .cast<String, dynamic>(),
          );
          if (job.id != p.basename(entry.path)) continue;
          await for (final part in entry.list(followLinks: false)) {
            if (part is File && RemoteClient.isAudio(part.path)) {
              job.bytes += await part.length();
            }
          }
          jobs.add(job);
        } on IOException {
          /* A damaged disposable transfer cannot affect the library. */
        } on FormatException {
          /* Skip invalid manifests. */
        } on TypeError {
          /* Skip invalid manifests. */
        }
      }
    }
    _connections
      ..clear()
      ..addAll(connections);
    _downloads.addEntries(jobs.map((j) => MapEntry(j.id, j)));
    _loaded = true;
    _changed();
  }

  Future<void> connect({
    required String name,
    required String kind,
    required String url,
    required String secret,
    String username = '',
    bool allowLocalHttp = false,
    bool requireEncryption = true,
    SmbBackend? smbBackend,
    String? hostKey,
    String? twoFactorCode,
  }) async {
    await init();
    if (RemoteConnection.cloudKinds.contains(kind)) {
      secret = await RemoteClient.authenticate(
        kind,
        username,
        secret,
        twoFactorCode,
      );
    }
    final connection = RemoteConnection(
      id: const Uuid().v4(),
      name: name.trim(),
      kind: kind,
      url: url,
      secret: secret,
      username: username,
      allowLocalHttp: allowLocalHttp,
      requireEncryption: requireEncryption,
      smbBackend: smbBackend,
      hostKey: hostKey,
    );
    final client = createClient(connection);
    try {
      await client.browse('');
    } finally {
      client.close();
    }
    await _saveConnections((current) => [...current, connection]);
  }

  Future<void> _saveConnections(
    List<RemoteConnection> Function(List<RemoteConnection>) build,
  ) {
    return _profiles.update(build).then((next) {
      _connections
        ..clear()
        ..addAll(next);
      _changed();
    });
  }

  /// GUI and desktop CLI share this update and credential-store transaction.
  /// Changing transports never changes an active/queued transfer mid-flight.
  Future<void> setSmbBackend(String id, SmbBackend backend) async {
    await init();
    await _saveConnections((current) {
      if (busy) {
        throw const RemoteException(
          'Pause active downloads before changing the SMB transport.',
        );
      }
      final index = current.indexWhere((c) => c.id == id);
      if (index < 0 || current[index].kind != 'smb') {
        throw const FormatException('Choose an SMB connection.');
      }
      return [
        for (final c in current)
          if (c.id == id)
            RemoteConnection.fromJson({
              ...c.toJson(credentials: true),
              'smbBackend': backend.name,
            })
          else
            c,
      ];
    });
  }

  Future<void> disconnect(String id) async {
    await init();
    await _saveConnections((current) {
      if (busy) {
        throw const RemoteException('Wait for the current download to finish.');
      }
      return current.where((c) => c.id != id).toList();
    });
  }

  RemoteClient createClient(
    RemoteConnection connection, {
    DateTime Function()? clock,
  }) => RemoteClient(
    connection,
    clock: clock,
    onSessionChanged: (secret) => _saveConnections(
      (current) => [
        for (final item in current)
          if (item.id == connection.id)
            RemoteConnection.fromJson({
              ...item.toJson(credentials: true),
              'secret': secret,
            })
          else
            item,
      ],
    ),
  );

  RemoteConnection _connection(String id) => _connections.firstWhere(
    (c) => c.id == id,
    orElse: () => throw const RemoteException('Connection was not found.'),
  );
  Future<List<RemoteEntry>> browse(String id, String path) async {
    await init();
    final client = createClient(_connection(id));
    try {
      return await client.browse(path);
    } finally {
      client.close();
    }
  }

  Future<RemoteDownload> _prepare(
    String connectionId,
    String path,
    String title, {
    String author = '',
    bool file = false,
  }) async {
    await init();
    final validation = createClient(_connection(connectionId));
    try {
      validation.uri(path);
    } finally {
      validation.close();
    }
    final id = sha256
        .convert(utf8.encode(jsonEncode([connectionId, path, file])))
        .toString();
    final job =
        _downloads[id] ??
        RemoteDownload(
          id: id,
          connectionId: connectionId,
          path: path,
          title: title,
          author: author,
          file: file,
        );
    if (_scheduled.containsKey(id) || !_preparing.add(id)) {
      throw const RemoteException('This download is already queued.');
    }
    try {
      final directory = await _directory(id);
      await directory.create(recursive: true);
      final temporary = File(p.join(directory.path, 'job.tmp'));
      await temporary.writeAsString(jsonEncode(job.toJson()), flush: true);
      await temporary.rename(p.join(directory.path, 'job.json'));
      _downloads[id] = job;
      return job;
    } finally {
      _preparing.remove(id);
    }
  }

  /// Adds a book or album that plays straight from the server, without
  /// downloading. It is the same library item a later download makes
  /// offline, so adding it twice returns the existing book.
  Future<String> stream(
    String connectionId,
    String path,
    String title, {
    String author = '',
  }) async {
    await init();
    final connection = _connection(connectionId);
    final db = library.db;
    final existing =
        await (db.select(db.remoteLinks)..where(
              (t) =>
                  t.serverUrl.equals(connection.url.toString()) &
                  t.userId.equals('${connection.kind}:${connection.username}') &
                  t.itemId.equals(path),
            ))
            .getSingleOrNull();
    if (existing != null) return existing.bookId;
    final client = createClient(connection);
    try {
      if (!client.canStream) {
        throw const RemoteException(
          'Streaming works with Audiobookshelf and Subsonic servers. '
          'Download from this server instead.',
        );
      }
      final tracks = await client.streamTracks(path);
      if (tracks.isEmpty) {
        throw const RemoteException('No playable tracks were found here.');
      }
      final info = await client.serverBook(path);
      final id = await library.addStreamedBook(
        connectionId: connection.id,
        tracks: tracks,
        title: info != null && info.title.isNotEmpty ? info.title : title,
        author: info != null && info.author.isNotEmpty ? info.author : author,
        music: info?.music ?? false,
        chapters: info?.chapters ?? const [],
      );
      try {
        await db
            .into(db.remoteLinks)
            .insert(
              RemoteLinksCompanion.insert(
                bookId: id,
                serverUrl: connection.url.toString(),
                userId: '${connection.kind}:${connection.username}',
                itemId: path,
              ),
            );
      } catch (_) {
        await library.deleteBook(id);
        rethrow;
      }
      _changed();
      return id;
    } finally {
      client.close();
    }
  }

  /// Queues the download that makes a streamed book available offline. It
  /// stays the same library item, with its place and bookmarks.
  Future<RemoteDownload> downloadStreamed(String bookId) async {
    await init();
    final db = library.db;
    final book = await db.getBook(bookId);
    final link = await (db.select(
      db.remoteLinks,
    )..where((t) => t.bookId.equals(bookId))).getSingleOrNull();
    if (book == null || link == null || !LibraryService.isStreamed(book)) {
      throw const RemoteException('This book is not streamed from a server.');
    }
    final connection = _connections
        .where(
          (c) =>
              c.url.toString() == link.serverUrl &&
              '${c.kind}:${c.username}' == link.userId,
        )
        .firstOrNull;
    if (connection == null) {
      throw const RemoteException(
        'Reconnect the server this book streams from to download it.',
      );
    }
    return startDownload(
      connection.id,
      link.itemId,
      book.title,
      author: book.author,
    );
  }

  /// Short-lived playable URLs for a streamed book's tracks, in track
  /// order. They may carry a token: hand them to the player only.
  Future<List<Uri>> resolveStream(String bookId) async {
    await init();
    final db = library.db;
    final tracks = await db.tracksFor(bookId);
    final locators = [
      for (final t in tracks)
        StreamLocator.tryParse(t.filePath) ??
            (throw StateError('Track ${t.trackIndex} is not streamed')),
    ];
    if (locators.isEmpty) throw StateError('Book has no tracks');
    var connection = _connections
        .where((c) => c.id == locators.first.connectionId)
        .firstOrNull;
    if (connection == null) {
      // The server was removed and added again: find it by its identity.
      final link = await (db.select(
        db.remoteLinks,
      )..where((t) => t.bookId.equals(bookId))).getSingleOrNull();
      connection = link == null
          ? null
          : _connections
                .where(
                  (c) =>
                      c.url.toString() == link.serverUrl &&
                      '${c.kind}:${c.username}' == link.userId,
                )
                .firstOrNull;
    }
    if (connection == null) {
      throw const RemoteException(
        'This book streams from a server that is no longer connected. '
        'Reconnect it, or remove the book.',
      );
    }
    final client = createClient(connection);
    try {
      return [for (final l in locators) await client.streamUrl(l.path)];
    } finally {
      client.close();
    }
  }

  Future<String> download(
    String connectionId,
    String path,
    String title, {
    String author = '',
    bool file = false,
  }) async => _schedule(
    await _prepare(connectionId, path, title, author: author, file: file),
  );
  Future<RemoteDownload> startDownload(
    String connectionId,
    String path,
    String title, {
    String author = '',
    bool file = false,
  }) async {
    final job = await _prepare(
      connectionId,
      path,
      title,
      author: author,
      file: file,
    );
    unawaited(
      _schedule(job).then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    );
    return job;
  }

  Future<String> resume(String id) async {
    await init();
    final job = _downloads[id];
    if (job == null) throw const RemoteException('Download was not found.');
    return _schedule(job);
  }

  Future<void> queueResume(String id) async {
    await init();
    final job = _downloads[id];
    if (job == null) throw const RemoteException('Download was not found.');
    unawaited(
      _schedule(job).then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    );
  }

  Future<void> discard(String id) async {
    await init();
    if (_active?.id == id) {
      throw const RemoteException('Pause the download before discarding it.');
    }
    _queue.cancel(id);
    final directory = await _directory(id);
    if (await directory.exists()) await directory.delete(recursive: true);
    _downloads.remove(id);
    _changed();
  }

  void pauseDownload() {
    if (!busy) return;
    if (!canPause) {
      throw const RemoteException(
        'Finishing the library import. Wait for it to complete.',
      );
    }
    _pausing = true;
    if (_current != null) _scheduled[_current!.id]?.cancel();
    _activeClient?.close();
  }

  void _checkPaused() {
    if (_pausing || _disposed) {
      throw const RemoteException(
        'Download paused. Resume it from Servers & NAS.',
      );
    }
  }

  Future<String> _schedule(RemoteDownload job) {
    if (_scheduled.containsKey(job.id)) {
      throw const RemoteException('This download is already queued.');
    }
    final operation = _DownloadOperation();
    final result = Completer<String>();
    _scheduled[job.id] = operation;
    job.phase = 'queued';
    job.error = null;
    _queue.enqueue(
      ScheduledTransfer(
        id: job.id,
        operation: operation,
        execute: () async {
          try {
            final id = await _perform(job);
            if (!result.isCompleted) result.complete(id);
          } catch (error) {
            if (error is RemoteException &&
                error.retryable &&
                !operation.isCancelled) {
              job.phase = 'retrying';
              _changed();
            }
            rethrow;
          }
        },
        onDone: (error) {
          _scheduled.remove(job.id);
          if (error != null) {
            if (error is TransferCancelled) {
              job.phase = 'paused';
              job.error = null;
            } else {
              job.phase = 'failed';
              job.error = '$error';
            }
            if (!result.isCompleted) {
              result.completeError(
                error is TransferCancelled
                    ? const RemoteException('Download paused.')
                    : error,
              );
            }
          }
          _changed();
        },
      ),
    );
    return result.future;
  }

  Future<String> _perform(RemoteDownload job) async {
    if (_active != null) {
      throw const RemoteException('Another download is in progress.');
    }
    final connection = _connection(job.connectionId);
    _pausing = false;
    _active = job;
    job.phase = 'downloading';
    job.error = null;
    job.bytes = 0;
    final client = _activeClient = createClient(connection);
    _changed();
    final db = library.db;
    String? importedId;
    try {
      final existing =
          await (db.select(db.remoteLinks)..where(
                (t) =>
                    t.serverUrl.equals(connection.url.toString()) &
                    t.userId.equals(
                      '${connection.kind}:${connection.username}',
                    ) &
                    t.itemId.equals(job.path),
              ))
              .getSingleOrNull();
      final existingBook = existing == null
          ? null
          : await db.getBook(existing.bookId);
      final streamed =
          existingBook != null && LibraryService.isStreamed(existingBook);
      if (existing != null && !streamed) {
        await _complete(job);
        return existing.bookId;
      }
      final directory = await _directory(job.id);
      final entries = job.file
          ? [
              RemoteEntry(
                job.path,
                RemoteClient.isAudio(job.title)
                    ? job.title
                    : Uri.parse(job.path).pathSegments.last,
                'file',
              ),
            ]
          : await client.tracks(job.path);
      _checkPaused();
      if (entries.isEmpty) {
        throw const RemoteException(
          'No supported audio files were found here. Open the folder containing the book’s tracks.',
        );
      }
      final files = <String>[];
      var completed = 0;
      for (var i = 0; i < entries.length; i++) {
        _checkPaused();
        final entry = entries[i];
        final name = p
            .basename(entry.name)
            .replaceAll(RegExp(r'[^\w. -]'), '_');
        // Keep the audio extension for native probing.
        final output = File(
          p.join(directory.path, '${i.toString().padLeft(5, '0')}_$name'),
        );
        await client.download(
          entry.path,
          output,
          onBytes: (bytes) {
            _checkPaused();
            job.bytes = completed + bytes;
            _progressNotifications.schedule();
          },
        );
        completed += await output.length();
        files.add(output.path);
      }
      _checkPaused();
      job.phase = 'importing';
      _changed();
      if (streamed) {
        // Same book, now offline: map each streamed track to its file by
        // server path (the connection may have been re-added since).
        final fileByPath = {
          for (var i = 0; i < entries.length; i++)
            client.streamPath(entries[i].path): files[i],
        };
        final tracks = await db.tracksFor(existing!.bookId);
        final downloaded = <String, String>{
          for (final t in tracks)
            t.filePath: ?fileByPath[StreamLocator.tryParse(t.filePath)?.path],
        };
        if (tracks.length != entries.length ||
            downloaded.length != tracks.length) {
          throw const RemoteException(
            'The book changed on the server since it was added. Remove it '
            'and add it again.',
          );
        }
        await library.replaceStreamWithFiles(existing.bookId, downloaded);
        await _complete(job);
        return existing.bookId;
      }
      final serverBook = job.file ? null : await client.serverBook(job.path);
      importedId = serverBook?.music == true
          ? await library.importMusic(
              files,
              albumTitle: serverBook!.title.isEmpty
                  ? job.title
                  : serverBook.title,
              artist: serverBook.author.isEmpty
                  ? (job.author.isEmpty ? null : job.author)
                  : serverBook.author,
            )
          : await library.importFiles(
              files,
              title: job.file
                  ? p.basenameWithoutExtension(job.title)
                  : job.title,
              author: job.author.isEmpty ? null : job.author,
            );
      if (importedId == null) {
        throw const RemoteException('No book was imported.');
      }
      if (serverBook != null && !serverBook.music) {
        await _applyServerBook(importedId, serverBook);
      }
      await db
          .into(db.remoteLinks)
          .insert(
            RemoteLinksCompanion.insert(
              bookId: importedId,
              serverUrl: connection.url.toString(),
              userId: '${connection.kind}:${connection.username}',
              itemId: job.path,
            ),
          );
      await _complete(job);
      return importedId;
    } catch (error) {
      if (importedId != null) await library.deleteBook(importedId);
      job.phase = _pausing || _disposed ? 'paused' : 'failed';
      job.error = job.phase == 'paused' ? null : '$error';
      if (_pausing) throw const RemoteException('Download paused.');
      rethrow;
    } finally {
      client.close();
      _activeClient = null;
      _active = null;
      _changed();
    }
  }

  /// Uses the server's title, author and chapters (in book time, mapped to
  /// the downloaded track each one starts in) for an Audiobookshelf book.
  Future<void> _applyServerBook(String bookId, ServerBook info) async {
    final db = library.db;
    await library.editBook(bookId, {
      if (info.title.isNotEmpty) 'title': info.title,
      if (info.author.isNotEmpty) 'author': info.author,
    });
    if (info.chapters.isEmpty) return;
    final starts = <({int start, String path, int index})>[];
    final tracks = await db.tracksFor(bookId);
    if (tracks.isNotEmpty && tracks.every((t) => t.durationMs != null)) {
      var cursor = 0;
      for (final t in tracks) {
        starts.add((start: cursor, path: t.filePath, index: t.trackIndex));
        cursor += t.durationMs!;
      }
    } else {
      final seen = <int>{};
      for (final c in await db.chaptersFor(bookId)) {
        if (c.filePath != null && seen.add(c.trackIndex)) {
          starts.add((
            start: c.startMs,
            path: c.filePath!,
            index: c.trackIndex,
          ));
        }
      }
      starts.sort((a, b) => a.start.compareTo(b.start));
    }
    if (starts.isEmpty) return;
    await db.replaceChapters(bookId, [
      for (final c in info.chapters)
        () {
          final ms = c.start.inMilliseconds;
          final track = starts.lastWhere(
            (t) => t.start <= ms,
            orElse: () => starts.first,
          );
          return ChaptersCompanion.insert(
            id: const Uuid().v4(),
            bookId: bookId,
            title: c.title,
            startMs: ms,
            endMs: c.end.inMilliseconds,
            filePath: Value(track.path),
            trackIndex: Value(track.index),
          );
        }(),
    ]);
  }

  Future<void> _complete(RemoteDownload job) async {
    final directory = await _directory(job.id);
    // A successfully imported book must survive disposable-cache cleanup errors.
    try {
      if (await directory.exists()) await directory.delete(recursive: true);
    } on IOException {
      /* Retry cleanup on next import. */
    }
    _downloads.remove(job.id);
  }

  Map<String, Object?> status() => {
    'connections': [for (final c in _connections) c.toJson()],
    'loaded': _loaded,
    'downloading': busy,
    'downloadName': downloadName,
    'downloadedBytes': downloadedBytes,
    'canPause': canPause,
    'queuedDownloads': _queue.pendingCount,
    'downloads': [for (final job in downloads) job.toJson()],
  };
  @override
  void dispose() {
    _disposed = true;
    _progressNotifications.dispose();
    _queue.dispose();
    _pausing = true;
    _activeClient?.close();
    super.dispose();
  }
}
