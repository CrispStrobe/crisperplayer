import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart' hide Hmac;
import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../../models/listening_journal.dart';
import '../db/app_database.dart';
import '../library_service.dart';
import '../server/credential_store.dart';
import '../server/remote_library_service.dart';
import 'bookmark_record.dart';
import 'coverage_record.dart';
import 'journal_record.dart';
import 'progress_record.dart';
import 'queue_record.dart';

Future<List<int>> _deriveProgressKey(Map<String, Object> values) async {
  final key =
      await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 210000,
        bits: 256,
      ).deriveKey(
        secretKey: SecretKey(utf8.encode(values['passphrase'] as String)),
        nonce: values['salt'] as List<int>,
      );
  return key.extractBytes();
}

/// Opt-in encrypted progress files in a user's own cloud folder. Each device
/// writes unique snapshots, retains its two newest and deletes only its own
/// older files after verifying the new upload. No accounts or hosted backend.
class FolderProgressService extends ChangeNotifier {
  final RemoteLibraryService remote;
  final LibraryService library;
  final ServerCredentialStore credentials;
  final bool Function(String) isBookOpen;
  final Map<String, ProgressRecord> _records = {};

  /// Manual bookmarks by id, with tombstones; [_present] are the ids that
  /// existed in this library at the last sync, so a missing one was deleted.
  final Map<String, BookmarkRecord> _bookmarks = {};
  final Set<String> _present = {};

  /// The Up next queue: the current synced version, and the version this
  /// device last agreed on (the base for merging concurrent changes).
  QueueRecord? _queue, _queueBase;

  /// Books this device could see at its last sync. One that appears later
  /// (imported since) is missing from the local queue because it was not
  /// here, not because it was removed.
  final Set<String> _queueSeen = {};

  /// Opt-in listening-map roaming: the synced coverage per book, and the
  /// coverage this device had at its last sync (coverage only grows, so
  /// less than that means the history was cleared here).
  bool shareCoverage = false;
  final Map<String, CoverageRecord> _coverage = {};
  final Map<String, CoverageRecord> _coverageSeen = {};

  /// Opt-in listening-journal roaming: the shared entries per book, and the
  /// entry ids this device had at its last sync (fewer means a clear).
  bool shareJournal = false;
  Map<String, JournalBookRecord> _journal = {};
  final Map<String, Set<String>> _journalSeen = {};

  /// After turning coverage or journal sharing off, the next upload removes every
  /// older snapshot of this device, so no copy of the map stays behind.
  bool _purgeOlder = false;
  final Map<String, dynamic> _fingerprints = {};
  final Map<String, String> _bookKeys = {};
  final Map<String, List<ProgressRecord>> conflicts = {};
  final Map<String, String> issues = {};
  final _keys = <String, SecretKey>{};
  String? connectionId;
  String folder = '', _passphrase = '', _published = '';
  String _device = const Uuid().v4();
  int _generation = 0;
  List<int> _salt = List.generate(16, (_) => Random.secure().nextInt(256));
  bool _disposed = false;
  Future<void>? _loading;
  Future<void> _pending = Future.value();
  Timer? _timer;
  bool _automaticRunning = false;
  FolderProgressService(
    this.library,
    this.remote, {
    ServerCredentialStore? credentials,
    bool Function(String)? isBookOpen,
  }) : credentials =
           credentials ??
           KeychainCredentialStore(key: 'crisperplayer.progress.folder'),
       isBookOpen = isBookOpen ?? ((_) => false);
  bool get enabled => connectionId != null;
  Future<File> _file() async =>
      File('${(await library.storageDirectory()).path}/folder-progress.json');
  Future<void> init() => _loading ??= _load();
  Future<void> _load() async {
    final config = await credentials.read();
    if (config != null) {
      final data = jsonDecode(config) as Map;
      connectionId = data['connectionId'] as String?;
      folder = data['folder'] as String? ?? '';
      _passphrase = data['passphrase'] as String? ?? '';
    }
    final file = await _file();
    if (await file.exists()) {
      if (await file.length() > 16 * 1024 * 1024) {
        throw const FormatException('Progress journal too large');
      }
      final data = jsonDecode(await file.readAsString()) as Map;
      _device = data['device'] as String;
      if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(_device)) {
        throw const FormatException('Invalid device identity');
      }
      _generation = data['generation'] as int;
      if (data['salt'] != null) {
        _salt = base64Decode(data['salt'] as String);
        if (_salt.length != 16) {
          throw const FormatException('Invalid sync salt');
        }
      }
      _published = data['published'] as String;
      _fingerprints.addAll(
        (data['fingerprints'] as Map).cast<String, dynamic>(),
      );
      for (final e in (data['records'] as Map).entries) {
        _records[e.key as String] = ProgressRecord.fromJson(
          (e.value as Map).cast<String, dynamic>(),
        );
      }
      // Absent in journals written before bookmark sync.
      for (final e in ((data['bookmarks'] as Map?) ?? const {}).entries) {
        _bookmarks[e.key as String] = BookmarkRecord.fromJson(
          (e.value as Map).cast<String, dynamic>(),
        );
      }
      _present.addAll(((data['present'] as List?) ?? const []).cast<String>());
      // Absent in journals written before queue sync.
      if (data['queue'] is Map) {
        _queue = QueueRecord.fromJson(
          (data['queue'] as Map).cast<String, dynamic>(),
        );
      }
      shareCoverage = data['shareCoverage'] == true;
      _purgeOlder = data['purgeOlder'] == true;
      for (final e in ((data['coverage'] as Map?) ?? const {}).entries) {
        _coverage[e.key as String] = CoverageRecord.fromJson(
          (e.value as Map).cast<String, dynamic>(),
        );
      }
      shareJournal = data['shareJournal'] == true;
      for (final e in ((data['journal'] as Map?) ?? const {}).entries) {
        _journal[e.key as String] = JournalBookRecord.fromJson(
          (e.value as Map).cast<String, dynamic>(),
        );
      }
      for (final e in ((data['journalSeen'] as Map?) ?? const {}).entries) {
        _journalSeen[e.key as String] = {...(e.value as List).cast<String>()};
      }
      for (final e in ((data['coverageSeen'] as Map?) ?? const {}).entries) {
        _coverageSeen[e.key as String] = CoverageRecord.fromJson(
          (e.value as Map).cast<String, dynamic>(),
        );
      }
      _queueSeen.addAll(
        ((data['queueSeen'] as List?) ?? const []).cast<String>(),
      );
      if (data['queueBase'] is Map) {
        _queueBase = QueueRecord.fromJson(
          (data['queueBase'] as Map).cast<String, dynamic>(),
        );
      }
    }
  }

  Future<void> _save() async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(
      jsonEncode({
        'device': _device,
        'salt': base64Encode(_salt),
        'generation': _generation,
        'published': _published,
        'fingerprints': _fingerprints,
        'records': {for (final e in _records.entries) e.key: e.value.toJson()},
        'bookmarks': {
          for (final e in _bookmarks.entries) e.key: e.value.toJson(),
        },
        'present': _present.toList(),
        'queue': ?_queue?.toJson(),
        'queueBase': ?_queueBase?.toJson(),
        'queueSeen': _queueSeen.toList(),
        'shareCoverage': shareCoverage,
        'purgeOlder': _purgeOlder,
        'coverage': {
          for (final e in _coverage.entries) e.key: e.value.toJson(),
        },
        'shareJournal': shareJournal,
        'journal': {for (final e in _journal.entries) e.key: e.value.toJson()},
        'journalSeen': {
          for (final e in _journalSeen.entries) e.key: e.value.toList(),
        },
        'coverageSeen': {
          for (final e in _coverageSeen.entries) e.key: e.value.toJson(),
        },
      }),
      flush: true,
    );
    await temp.rename(file.path);
  }

  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _pending.then((_) async {
      if (_disposed) throw StateError('Progress sync is shutting down');
      return action();
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> configure({
    String? connectionId,
    String folder = '',
    String passphrase = '',
  }) => _serial(() async {
    await init();
    await remote.init();
    if (connectionId != null) {
      if (passphrase.length < 12) {
        throw const FormatException(
          'Use the same sync passphrase of at least 12 characters on every device.',
        );
      }
      final connection = remote.connections
          .where(
            (c) =>
                c.id == connectionId &&
                {'webdav', 'nextcloud', 'filen', 'internxt'}.contains(c.kind),
          )
          .firstOrNull;
      if (connection == null) {
        throw const FormatException(
          'Select Nextcloud, WebDAV, Filen or Internxt.',
        );
      }
      final client = remote.createClient(connection);
      try {
        await client.browse(folder);
      } finally {
        client.close();
      }
    }
    await credentials.write(
      jsonEncode({
        'connectionId': connectionId,
        'folder': folder,
        'passphrase': passphrase,
      }),
    );
    if (this.connectionId != connectionId || this.folder != folder) {
      _published = '';
    }
    this.connectionId = connectionId;
    this.folder = folder;
    _passphrase = passphrase;
    _keys.clear();
    await _save();
    if (!_disposed) notifyListeners();
  });

  /// Shares the listening map with the other devices (off by default).
  /// Turning it off forgets the shared map here and removes this device's
  /// older snapshots at the next sync; the local map stays.
  Future<void> setShareCoverage(bool share) => _serial(() async {
    await init();
    if (shareCoverage == share) return;
    shareCoverage = share;
    _coverage.clear();
    _coverageSeen.clear();
    if (!share) _purgeOlder = true;
    await _save();
    if (!_disposed) notifyListeners();
  });

  /// Shares the listening journal with the other devices (off by default).
  /// Turning it off forgets the shared entries here and removes this
  /// device's older snapshots at the next sync; the local journal stays.
  Future<void> setShareJournal(bool share) => _serial(() async {
    await init();
    if (shareJournal == share) return;
    shareJournal = share;
    _journal = {};
    _journalSeen.clear();
    if (!share) _purgeOlder = true;
    await _save();
    if (!_disposed) notifyListeners();
  });

  void start() {
    _timer ??= Timer.periodic(const Duration(minutes: 1), (_) {
      if (_automaticRunning || _disposed) return;
      _automaticRunning = true;
      synchronize().whenComplete(() => _automaticRunning = false).ignore();
    });
  }

  Future<String> _identity(Book book, List<BookTrack> tracks) async {
    final hashes = <String>[];
    for (final track in tracks) {
      final file = File(track.filePath);
      final stat = await file.stat();
      if (stat.type != FileSystemEntityType.file) {
        throw const FormatException('Audio is unavailable');
      }
      final stamp = '${stat.size}:${stat.modified.microsecondsSinceEpoch}';
      final saved = _fingerprints[file.path] as Map?;
      String hash;
      if (saved?['stamp'] == stamp) {
        hash = saved!['hash'] as String;
      } else {
        hash = (await sha256.bind(file.openRead()).first).toString();
        if ((await file.stat()).modified != stat.modified ||
            await file.length() != stat.size) {
          throw const FormatException('Audio changed during fingerprinting');
        }
        _fingerprints[file.path] = {'stamp': stamp, 'hash': hash};
      }
      hashes.add(hash);
    }
    return sha256.convert(utf8.encode(jsonEncode(hashes))).toString();
  }

  Future<SecretKey> _key(List<int> salt) async {
    final id = base64Encode(salt);
    final existing = _keys[id];
    if (existing != null) return existing;
    final bytes = await compute(_deriveProgressKey, <String, Object>{
      'passphrase': _passphrase,
      'salt': salt,
    });
    if (_keys.length >= 128) _keys.remove(_keys.keys.first);
    return _keys[id] = SecretKey(bytes);
  }

  Future<List<int>> _encrypt(List<int> bytes) async {
    // A random per-device salt permits safe key reuse with fresh GCM nonces.
    final salt = _salt;
    final box = await AesGcm.with256bits().encrypt(
      bytes,
      secretKey: await _key(salt),
      aad: utf8.encode('crisperplayer-progress-v1'),
    );
    return utf8.encode(
      jsonEncode({
        'format': 'crisperplayer-progress-v1',
        'salt': base64Encode(salt),
        'nonce': base64Encode(box.nonce),
        'ciphertext': base64Encode(box.cipherText),
        'mac': base64Encode(box.mac.bytes),
      }),
    );
  }

  Future<Map<String, dynamic>> _decrypt(List<int> bytes) async {
    final envelope = jsonDecode(utf8.decode(bytes)) as Map;
    if (envelope['format'] != 'crisperplayer-progress-v1') {
      throw const FormatException('Unknown encrypted progress format');
    }
    final salt = base64Decode(envelope['salt'] as String),
        nonce = base64Decode(envelope['nonce'] as String),
        mac = base64Decode(envelope['mac'] as String);
    if (salt.length != 16 || nonce.length != 12 || mac.length != 16) {
      throw const FormatException('Invalid encryption envelope');
    }
    final plain = await AesGcm.with256bits().decrypt(
      SecretBox(
        base64Decode(envelope['ciphertext'] as String),
        nonce: nonce,
        mac: Mac(mac),
      ),
      secretKey: await _key(salt),
      aad: utf8.encode('crisperplayer-progress-v1'),
    );
    return (jsonDecode(utf8.decode(plain)) as Map).cast<String, dynamic>();
  }

  static String candidateId(ProgressRecord record) =>
      sha256.convert(utf8.encode(jsonEncode(record.toJson()))).toString();
  Future<Map<String, Object?>> synchronize({
    String? resolveBookId,
    String? choice,
  }) => _serial(() async {
    await init();
    if (!enabled) return status();
    await remote.init();
    final connection = remote.connections
        .where((c) => c.id == connectionId)
        .firstOrNull;
    if (connection == null) {
      issues['sync'] =
          'The sync connection was removed. Reconfigure progress sync.';
      return status();
    }
    final client = remote.createClient(connection);
    final stage = await Directory.systemTemp.createTemp('crisper-progress-');
    try {
      issues.clear();
      conflicts.clear();
      final books = await library.allBooks();
      final locals = <String, ({Book book, List<BookTrack> tracks})>{};
      for (final book in books) {
        final tracks = await library.db.tracksFor(book.id);
        if (tracks.isEmpty ||
            tracks.any((t) => t.durationMs == null || t.durationMs! <= 0)) {
          continue;
        }
        final key = await _identity(book, tracks);
        _bookKeys[book.id] = key;
        locals[key] = (book: book, tracks: tracks);
        var index = tracks.indexWhere(
          (t) => t.filePath == book.lastPositionFilePath,
        );
        if (index < 0) index = 0;
        final durations = tracks.map((t) => t.durationMs!).toList();
        final position = book.lastPositionMs.clamp(0, durations[index]);
        final old = _records[key];
        if (old == null) {
          // A fresh unplayed import must not compete with established progress.
          if (index != 0 || position != 0 || book.lastPlayedAtMs != null) {
            _records[key] = ProgressRecord(
              {_device: 1},
              index,
              position,
              durations,
            );
          }
        } else if (book.lastPlayedAtMs == null && index == 0 && position == 0) {
          if (!isBookOpen(book.id) && await _apply(book, tracks, old)) {
            locals[key] = (
              book: (await library.getBook(book.id))!,
              tracks: tracks,
            );
          }
        } else if (old.index != index || old.positionMs != position) {
          _records[key] = old.change(_device, index, position, durations);
        }
      }
      await _scanBookmarks(locals);
      var queueChanged = await _scanQueue(locals);
      if (shareCoverage) await _scanCoverage(locals);
      final coverageChanged = <String>{};
      if (shareJournal) await _scanJournal(locals);
      final journalChanged = <String>{};
      // Dirty progress and vector clocks survive even if every network call fails.
      await _save();
      final entries = await client.browse(folder);
      final pattern = RegExp(
        r'^crisper-state-([a-f0-9-]{36})-([0-9]+)[.]json$',
      );
      final snapshots =
          <String, List<({String path, String name, int generation})>>{};
      for (final entry in entries) {
        final match = pattern.firstMatch(entry.name);
        if (entry.type != 'file' || match == null) continue;
        snapshots.putIfAbsent(match[1]!, () => []).add((
          path: entry.path,
          name: entry.name,
          generation: int.parse(match[2]!),
        ));
      }
      if (snapshots.length > 100) {
        throw const FormatException('Too many sync devices');
      }
      for (final group in snapshots.values) {
        group.sort((a, b) => b.generation.compareTo(a.generation));
        final file = File(p.join(stage.path, 'incoming.json'));
        if (await file.exists()) await file.delete();
        await client.download(group.first.path, file, limit: 5 * 1024 * 1024);
        final incoming = await _decrypt(await file.readAsBytes());
        final match = pattern.firstMatch(group.first.name)!;
        if (incoming['device'] != match[1] ||
            incoming['generation'] != group.first.generation ||
            incoming['schema'] != 1) {
          throw const FormatException('Snapshot identity mismatch');
        }
        final rows = incoming['books'] as Map;
        if (rows.length > 10000) {
          throw const FormatException('Too many progress records');
        }
        await _receiveBookmarks(incoming['bookmarks'], locals);
        queueChanged = _receiveQueue(incoming['queue']) || queueChanged;
        if (shareCoverage) {
          coverageChanged.addAll(_receiveCoverage(incoming['coverage']));
        }
        if (shareJournal) {
          journalChanged.addAll(_receiveJournal(incoming['journal']));
        }
        for (final entry in rows.entries) {
          final key = entry.key as String;
          if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(key)) {
            throw const FormatException('Invalid book identity');
          }
          final record = ProgressRecord.fromJson(
            (entry.value as Map).cast<String, dynamic>(),
          );
          final local = _records[key];
          final book = locals[key];
          if (local != null && local.sameClock(record)) {
            if (!local.samePosition(record)) {
              throw const FormatException('Inconsistent progress clocks');
            }
            continue;
          }
          if (local != null && local.dominates(record)) continue;
          if (local != null &&
              !record.dominates(local) &&
              !local.samePosition(record)) {
            if (book != null) {
              conflicts.putIfAbsent(book.book.id, () => []).add(record);
            }
            continue;
          }
          if (book != null) {
            if (isBookOpen(book.book.id)) {
              issues[book.book.id] =
                  'Close this book to apply incoming progress.';
              continue;
            }
            if (!await _apply(book.book, book.tracks, record)) {
              conflicts.putIfAbsent(book.book.id, () => []).add(record);
              continue;
            }
          }
          if (book != null) {
            locals[key] = (
              book: (await library.getBook(book.book.id))!,
              tracks: book.tracks,
            );
          }
          _records[key] = local != null && !record.dominates(local)
              ? local.change(
                  _device,
                  record.index,
                  record.positionMs,
                  record.durations,
                  record,
                )
              : record;
        }
        await _save();
      }
      if (resolveBookId != null && choice != null) {
        final key = _bookKeys[resolveBookId],
            candidates = conflicts[resolveBookId] ?? [];
        final book = key == null ? null : locals[key];
        if (key == null || book == null || candidates.isEmpty) {
          throw const FormatException(
            'This conflict no longer exists. Sync and review again.',
          );
        }
        var selected = _records[key]!;
        if (choice != 'local') {
          selected = candidates.firstWhere(
            (r) => candidateId(r) == choice,
            orElse: () => throw const FormatException(
              'Remote position changed. Review the conflict again.',
            ),
          );
          if (isBookOpen(resolveBookId) ||
              !await _apply(book.book, book.tracks, selected)) {
            throw StateError('Close the book before applying remote progress.');
          }
        }
        var resolved = _records[key]!.change(
          _device,
          selected.index,
          selected.positionMs,
          selected.durations,
          selected,
        );
        for (final record in candidates) {
          resolved = resolved.change(
            _device,
            resolved.index,
            resolved.positionMs,
            resolved.durations,
            record,
          );
        }
        _records[key] = resolved;
        conflicts.remove(resolveBookId);
      }
      if (queueChanged) await _applyQueue(locals);
      if (shareCoverage) await _applyCoverage(locals, coverageChanged);
      if (shareJournal) await _applyJournal(locals, journalChanged);
      // Records for books imported since they arrived.
      for (final e in _bookmarks.entries) {
        if (!_present.contains(e.key)) {
          await _applyBookmark(e.key, e.value, locals);
        }
      }
      final rows = {for (final e in _records.entries) e.key: e.value.toJson()};
      final marks = {
        for (final e in _bookmarks.entries) e.key: e.value.toJson(),
      };
      final queue = _queue?.toJson();
      final coverage = shareCoverage
          ? {
              for (final e in _coverage.entries)
                if (!e.value.isEmpty || e.value.clears.isNotEmpty)
                  e.key: e.value.toJson(),
            }
          : null;
      final journal = shareJournal
          ? {
              for (final e in _journal.entries)
                if (e.value.entries.isNotEmpty || e.value.clearedBeforeMs > 0)
                  e.key: e.value.toJson(),
            }
          : null;
      final digest = sha256
          .convert(
            utf8.encode(jsonEncode([rows, marks, ?queue, ?coverage, ?journal])),
          )
          .toString();
      if ((digest != _published || _purgeOlder) &&
          (rows.isNotEmpty ||
              marks.isNotEmpty ||
              queue != null ||
              (coverage?.isNotEmpty ?? false) ||
              (journal?.isNotEmpty ?? false) ||
              _purgeOlder)) {
        _generation++;
        await _save();
        final name = 'crisper-state-$_device-$_generation.json';
        final bytes = await _encrypt(
          utf8.encode(
            jsonEncode({
              'schema': 1,
              'device': _device,
              'generation': _generation,
              'books': rows,
              // Older clients read only `books` and ignore these.
              'bookmarks': marks,
              'queue': ?queue,
              'coverage': ?coverage,
              'journal': ?journal,
            }),
          ),
        );
        await client.putMetadata(folder, name, bytes);
        final created = (await client.browse(
          folder,
        )).where((e) => e.name == name).toList();
        if (created.length != 1) {
          throw const FormatException('Uploaded progress file is ambiguous');
        }
        final check = File(p.join(stage.path, 'verify.json'));
        await client.download(
          created.single.path,
          check,
          limit: 5 * 1024 * 1024,
        );
        final verified = await _decrypt(await check.readAsBytes());
        if (jsonEncode(verified['books']) != jsonEncode(rows) ||
            jsonEncode(verified['bookmarks']) != jsonEncode(marks) ||
            jsonEncode(verified['queue']) != jsonEncode(queue) ||
            jsonEncode(verified['coverage']) != jsonEncode(coverage) ||
            jsonEncode(verified['journal']) != jsonEncode(journal)) {
          throw const FormatException('Progress upload verification failed');
        }
        _published = digest;
        await _save();
        // Keep the previous good snapshot as a fallback; never delete another
        // device's files or any filename outside this device's exact prefix.
        final older = snapshots[_device] ?? [];
        // After sharing was turned off, no older copy may keep the map.
        for (final entry in older.skip(_purgeOlder ? 0 : 1)) {
          await client.deleteMetadata(folder, entry.name);
        }
        if (_purgeOlder) {
          _purgeOlder = false;
          await _save();
        }
      }
      // Every change up to here was merged and published: the next
      // concurrent change merges against this.
      _queueBase = _queue;
      _queueSeen
        ..clear()
        ..addAll(locals.keys);
      await _save();
    } catch (_) {
      issues['sync'] =
          'Could not sync progress. Check the connection and shared passphrase. Local progress is safe.';
    } finally {
      client.close();
      await stage.delete(recursive: true);
    }
    if (!_disposed) notifyListeners();
    return status();
  });

  /// Records a local change to the Up next queue. Only books with a sync
  /// identity take part; queued books another device has (and this one
  /// does not, or did not at its last sync) keep their place in the synced
  /// list. True if the synced queue holds a book that has just arrived here
  /// and so still needs to be added to the local queue.
  Future<bool> _scanQueue(
    Map<String, ({Book book, List<BookTrack> tracks})> locals,
  ) async {
    final keyOf = {for (final e in locals.entries) e.value.book.id: e.key};
    final local = [
      for (final row in await library.db.queue()) ?keyOf[row.bookId],
    ];
    final queue = _queue;
    if (queue == null) {
      if (local.isNotEmpty) {
        _queue = QueueRecord(clock: {_device: 1}, items: local);
      }
      return false;
    }
    final queued = local.toSet();
    bool foreign(String item) =>
        !queued.contains(item) &&
        (!locals.containsKey(item) || !_queueSeen.contains(item));
    final seen = [
      for (final item in queue.items)
        if (!foreign(item)) item,
    ];
    final arrived = queue.items.any(
      (item) => locals.containsKey(item) && foreign(item),
    );
    if (seen.length == local.length &&
        List.generate(
          local.length,
          (i) => i,
        ).every((i) => seen[i] == local[i])) {
      return arrived;
    }
    _queue = queue.change(
      _device,
      QueueRecord.weave(
        local,
        queue.items,
        foreign,
      ).take(QueueRecord.maxItems).toList(),
    );
    return arrived;
  }

  /// Takes in another device's queue; true if this device's version changed.
  bool _receiveQueue(Object? data) {
    if (data == null) return false; // a snapshot from before queue sync
    if (data is! Map) throw const FormatException('Invalid queue record');
    final incoming = QueueRecord.fromJson(data.cast<String, dynamic>());
    final local = _queue;
    if (local == null || incoming.dominates(local)) {
      _queue = incoming;
      return true;
    }
    if (local.dominates(incoming)) return false;
    if (local.sameClock(incoming)) {
      if (local.sameItems(incoming)) return false;
      // Same history, different lists (two devices merged differently):
      // the fixed content rule settles it the same way everywhere.
      final winner = QueueRecord.pick(local, incoming);
      if (identical(winner, local)) return false;
      _queue = winner;
      return true;
    }
    _queue = QueueRecord.merge(local, incoming, _queueBase);
    return true;
  }

  /// Makes the local queue match the synced one. Queued books without a
  /// sync identity (for example not yet measured) keep their place.
  Future<void> _applyQueue(
    Map<String, ({Book book, List<BookTrack> tracks})> locals,
  ) async {
    final queue = _queue;
    if (queue == null) return;
    final keyed = {for (final e in locals.entries) e.value.book.id: e.key};
    final current = [for (final row in await library.db.queue()) row.bookId];
    final next = QueueRecord.weave(
      [for (final item in queue.items) ?locals[item]?.book.id],
      current,
      (id) => !keyed.containsKey(id),
    );
    if (next.length != current.length ||
        List.generate(
          next.length,
          (i) => i,
        ).any((i) => next[i] != current[i])) {
      await library.db.replaceQueue(next);
    }
  }

  /// The local journal entries of [local], by id, with track indexes.
  Future<Map<String, JournalEntryRecord>> _localJournal(
    ({Book book, List<BookTrack> tracks}) local,
  ) async {
    final index = {for (final t in local.tracks) t.filePath: t.trackIndex};
    final db = library.db;
    final rows = await (db.select(
      db.listeningJournal,
    )..where((r) => r.bookId.equals(local.book.id))).get();
    return {
      for (final row in rows)
        if (index[row.filePath] case final i?)
          if (row.targetFilePath == null || index[row.targetFilePath] != null)
            if (JournalEntryRecord.idPattern.hasMatch(row.id))
              row.id: JournalEntryRecord(
                kind: row.kind,
                index: i,
                startMs: row.startMs,
                endMs: row.endMs,
                targetIndex: row.targetFilePath == null
                    ? null
                    : index[row.targetFilePath],
                targetPositionMs: row.targetPositionMs,
                startedAtMs: row.startedAtMs,
                endedAtMs: row.endedAtMs,
                utcOffsetMinutes: row.utcOffsetMinutes,
                speed: row.speed,
                reason: row.reason,
              ),
    };
  }

  /// Adds this device's entries, or records a clear when entries that were
  /// here at the last sync are gone.
  Future<void> _scanJournal(
    Map<String, ({Book book, List<BookTrack> tracks})> locals,
  ) async {
    for (final MapEntry(key: key, value: local) in locals.entries) {
      final entries = await _localJournal(local);
      var record = _journal[key] ?? const JournalBookRecord();
      final seen = _journalSeen[key];
      if (seen != null && seen.any((id) => !entries.containsKey(id))) {
        // Entries recorded after the clear survive it.
        final cut = entries.isEmpty
            ? DateTime.now().millisecondsSinceEpoch
            : entries.values.map((e) => e.startedAtMs).reduce(min);
        record = record.cleared(cut);
      }
      record = record.adding(entries);
      if (record.entries.isNotEmpty || record.clearedBeforeMs > 0) {
        _journal[key] = record;
      }
    }
    _journal = JournalBookRecord.trim(_journal);
  }

  /// Takes in another device's journal; returns the books that changed.
  Set<String> _receiveJournal(Object? data) {
    if (data == null) return const {}; // not shared by that device
    if (data is! Map || data.length > 10000) {
      throw const FormatException('Invalid journal records');
    }
    final changed = <String>{};
    for (final entry in data.entries) {
      final key = entry.key;
      if (key is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(key)) {
        throw const FormatException('Invalid book identity');
      }
      final incoming = JournalBookRecord.fromJson(
        (entry.value as Map).cast<String, dynamic>(),
      );
      final local = _journal[key];
      final merged = local == null
          ? incoming
          : JournalBookRecord.merge(local, incoming);
      if (local != null && merged.same(local)) continue;
      _journal[key] = merged;
      changed.add(key);
    }
    _journal = JournalBookRecord.trim(_journal);
    return changed;
  }

  /// Makes each changed book's local journal match the shared one: a clear
  /// elsewhere removes older entries here; new or grown entries are saved.
  Future<void> _applyJournal(
    Map<String, ({Book book, List<BookTrack> tracks})> locals,
    Set<String> changed,
  ) async {
    final db = library.db;
    for (final MapEntry(key: key, value: local) in locals.entries) {
      final record = _journal[key];
      if (record == null) continue;
      if (changed.contains(key)) {
        if (record.clearedBeforeMs > 0) {
          await (db.delete(db.listeningJournal)..where(
                (r) =>
                    r.bookId.equals(local.book.id) &
                    r.startedAtMs.isSmallerThanValue(record.clearedBeforeMs),
              ))
              .go();
        }
        final here = await _localJournal(local);
        for (final MapEntry(key: id, value: e) in record.entries.entries) {
          final mine = here[id];
          if (mine != null &&
              mine.endedAtMs >= e.endedAtMs &&
              mine.endMs >= e.endMs) {
            continue;
          }
          if (e.index >= local.tracks.length ||
              (e.targetIndex ?? 0) >= local.tracks.length) {
            continue;
          }
          try {
            await db.saveJournalEntry(
              ListeningJournalEntry.fromJson({
                'id': id,
                'bookId': local.book.id,
                'kind': e.kind,
                'bookTitle': local.book.title,
                'filePath': local.tracks[e.index].filePath,
                'startMs': e.startMs,
                'endMs': e.endMs,
                if (e.targetIndex != null)
                  'targetFilePath': local.tracks[e.targetIndex!].filePath,
                'targetPositionMs': ?e.targetPositionMs,
                'startedAtMs': e.startedAtMs,
                'endedAtMs': e.endedAtMs,
                'utcOffsetMinutes': e.utcOffsetMinutes,
                'speed': e.speed,
                'reason': ?e.reason,
              }),
              restoring: true,
            );
          } on FormatException {
            // An entry this version cannot represent stays where it is.
          }
        }
      }
      _journalSeen[key] = (await _localJournal(local)).keys.toSet();
    }
  }

  /// The local listening map of [book], by track index.
  Future<Map<int, List<Span>>> _localCoverage(
    ({Book book, List<BookTrack> tracks}) local,
  ) async {
    final index = {for (final t in local.tracks) t.filePath: t.trackIndex};
    final spans = <int, List<Span>>{};
    for (final range in await library.db.coverageFor(local.book.id)) {
      final i = index[range.filePath];
      if (i == null) continue;
      spans.putIfAbsent(i, () => []).add((
        start: range.startMs,
        end: range.endMs,
      ));
    }
    return {
      for (final e in spans.entries) e.key: CoverageRecord.normalize(e.value),
    };
  }

  /// Adds what was heard here since the last sync, or records a clear when
  /// coverage that was here then is gone now.
  Future<void> _scanCoverage(
    Map<String, ({Book book, List<BookTrack> tracks})> locals,
  ) async {
    for (final MapEntry(key: key, value: local) in locals.entries) {
      final spans = await _localCoverage(local);
      final now = CoverageRecord(tracks: spans);
      final record = _coverage[key] ?? const CoverageRecord();
      final seen = _coverageSeen[key];
      final next = seen != null && !now.covers(seen)
          ? record.cleared(_device, spans)
          : record.adding(spans);
      if (!next.isEmpty || next.clears.isNotEmpty) _coverage[key] = next;
    }
  }

  /// Takes in another device's coverage; returns the books that changed.
  Set<String> _receiveCoverage(Object? data) {
    if (data == null) return const {}; // not shared by that device
    if (data is! Map || data.length > 10000) {
      throw const FormatException('Invalid coverage records');
    }
    final changed = <String>{};
    for (final entry in data.entries) {
      final key = entry.key;
      if (key is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(key)) {
        throw const FormatException('Invalid book identity');
      }
      final incoming = CoverageRecord.fromJson(
        (entry.value as Map).cast<String, dynamic>(),
      );
      final local = _coverage[key];
      final merged = local == null
          ? incoming
          : CoverageRecord.merge(local, incoming);
      if (local != null &&
          merged.sameClears(local) &&
          local.covers(merged) &&
          merged.covers(local)) {
        continue;
      }
      _coverage[key] = merged;
      changed.add(key);
    }
    return changed;
  }

  /// Makes each book's local map match the synced one: new ranges are
  /// added; after a clear on another device, the map is replaced.
  Future<void> _applyCoverage(
    Map<String, ({Book book, List<BookTrack> tracks})> locals,
    Set<String> changed,
  ) async {
    for (final MapEntry(key: key, value: local) in locals.entries) {
      final record = _coverage[key];
      if (record == null) continue;
      if (changed.contains(key)) {
        final spans = await _localCoverage(local);
        final db = library.db;
        if (!record.covers(CoverageRecord(tracks: spans))) {
          await (db.delete(
            db.playbackCoverage,
          )..where((r) => r.bookId.equals(local.book.id))).go();
        }
        for (final MapEntry(key: index, value: ranges)
            in record.tracks.entries) {
          if (index >= local.tracks.length) continue;
          final track = local.tracks[index];
          for (final s in ranges) {
            final end = min(s.end, track.durationMs!);
            if (end <= s.start) continue;
            await db.mergeCoverageRange(
              bookId: local.book.id,
              filePath: track.filePath,
              startMs: s.start,
              endMs: end,
            );
          }
        }
      }
      // What this device holds now, which a later scan compares against.
      _coverageSeen[key] = CoverageRecord(tracks: await _localCoverage(local));
    }
  }

  /// Records local bookmark additions, edits and deletions as changes.
  Future<void> _scanBookmarks(
    Map<String, ({Book book, List<BookTrack> tracks})> locals,
  ) async {
    final seen = <String>{};
    for (final MapEntry(key: key, value: local) in locals.entries) {
      final rows = await library.db.bookmarksFor(local.book.id);
      for (final row in rows.where((r) => r.kind == 'manual')) {
        final index = local.tracks.indexWhere(
          (t) => t.filePath == row.filePath,
        );
        if (index < 0 || !BookmarkRecord.idPattern.hasMatch(row.id)) continue;
        seen.add(row.id);
        final old = _bookmarks[row.id];
        final current = BookmarkRecord(
          clock: old?.clock ?? const {},
          book: key,
          title: row.title,
          note: row.note,
          index: index,
          positionMs: row.positionMs,
          createdAtMs: row.createdAtMs,
        );
        if (old == null) {
          _bookmarks[row.id] = current.withClock({_device: 1});
        } else if (old.deleted) {
          // Deleted elsewhere and not yet removed here.
          await library.db.deleteBookmark(row.id);
          seen.remove(row.id);
        } else if (!old.sameContent(current)) {
          _bookmarks[row.id] = old.change(_device, current);
        }
      }
    }
    for (final id in _present.difference(seen)) {
      final old = _bookmarks[id];
      // Only a deletion inside a book that is still here is shared; removing
      // a whole book from one device deletes no bookmark elsewhere.
      if (old != null && !old.deleted && locals.containsKey(old.book)) {
        _bookmarks[id] = old.change(
          _device,
          BookmarkRecord(clock: const {}, book: old.book, deleted: true),
        );
      }
    }
    _present
      ..clear()
      ..addAll(seen);
  }

  Future<void> _receiveBookmarks(
    Object? data,
    Map<String, ({Book book, List<BookTrack> tracks})> locals,
  ) async {
    if (data == null) return; // a snapshot from before bookmark sync
    if (data is! Map || data.length > 100000) {
      throw const FormatException('Invalid bookmark records');
    }
    for (final entry in data.entries) {
      final id = entry.key;
      if (id is! String || !BookmarkRecord.idPattern.hasMatch(id)) {
        throw const FormatException('Invalid bookmark id');
      }
      final record = BookmarkRecord.fromJson(
        (entry.value as Map).cast<String, dynamic>(),
      );
      final local = _bookmarks[id];
      if (local != null &&
          (local.sameClock(record) || local.dominates(record))) {
        continue;
      }
      final result = local == null || record.dominates(local)
          ? record
          : BookmarkRecord.merge(local, record);
      _bookmarks[id] = result;
      await _applyBookmark(id, result, locals);
    }
  }

  /// Makes this library match [record] if its book is here.
  Future<void> _applyBookmark(
    String id,
    BookmarkRecord record,
    Map<String, ({Book book, List<BookTrack> tracks})> locals,
  ) async {
    final local = locals[record.book];
    if (local == null) return;
    if (record.deleted) {
      await library.db.deleteBookmark(id);
      _present.remove(id);
      return;
    }
    if (record.index >= local.tracks.length) return;
    final tracks = local.tracks;
    final position = record.positionMs.clamp(
      0,
      tracks[record.index].durationMs!,
    );
    await library.db
        .into(library.db.bookmarks)
        .insertOnConflictUpdate(
          Bookmark(
            id: id,
            bookId: local.book.id,
            title: record.title,
            note: record.note,
            kind: 'manual',
            filePath: tracks[record.index].filePath,
            positionMs: position,
            bookPositionMs:
                tracks
                    .take(record.index)
                    .fold<int>(0, (n, t) => n + t.durationMs!) +
                position,
            createdAtMs: record.createdAtMs,
          ),
        );
    _present.add(id);
  }

  Future<bool> _apply(
    Book book,
    List<BookTrack> tracks,
    ProgressRecord record,
  ) async {
    if (record.durations.length != tracks.length ||
        record.index >= tracks.length ||
        List.generate(
          tracks.length,
          (i) => (record.durations[i] - tracks[i].durationMs!).abs(),
        ).any((v) => v > 2000)) {
      return false;
    }
    final current = await library.getBook(book.id);
    if (current == null ||
        current.lastPositionMs != book.lastPositionMs ||
        current.lastPositionFilePath != book.lastPositionFilePath) {
      return false;
    }
    final position = record.positionMs.clamp(
      0,
      tracks[record.index].durationMs!,
    );
    final total = tracks.fold<int>(0, (n, t) => n + t.durationMs!);
    final elapsed =
        tracks.take(record.index).fold<int>(0, (n, t) => n + t.durationMs!) +
        position;
    await library.updateProgress(
      book.id,
      tracks[record.index].filePath,
      Duration(milliseconds: position),
      Duration(milliseconds: elapsed),
      Duration(milliseconds: total),
      isPlaying: false,
    );
    await (library.db.update(
      library.db.books,
    )..where((t) => t.id.equals(book.id))).write(
      BooksCompanion(
        lastPlayedAtMs: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    return true;
  }

  Map<String, Object?> status() => {
    'enabled': enabled,
    'connectionId': connectionId,
    'folder': folder,
    'shareCoverage': shareCoverage,
    'shareJournal': shareJournal,
    'issues': Map.of(issues),
    'conflicts': {
      for (final e in conflicts.entries)
        e.key: [
          for (final record in e.value)
            {
              'choice': candidateId(record),
              'index': record.index,
              'positionMs': record.positionMs,
            },
        ],
    },
  };
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _keys.clear();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> shutdown() async {
    dispose();
    await _pending;
    _keys.clear();
  }
}
