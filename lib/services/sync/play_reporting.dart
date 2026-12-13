import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../models/playback_state.dart';
import '../db/app_database.dart';
import '../library_service.dart';
import '../server/remote_client.dart';
import '../server/remote_library_service.dart';

/// One finished play of a track.
typedef TrackPlay = ({String bookId, int trackIndex, DateTime startedAt});

/// Decides when a track counts as played, from the player's state events:
/// it must be at least 30 seconds long, and at least half of it or four
/// minutes must have been heard (the common scrobbling rule). Only time that
/// actually played counts: seeks, pauses and position jumps add nothing.
/// The play is reported when the track ends, changes, loops or the book
/// changes, at the time listening to it began.
class PlayDetector {
  static const minimumTrack = Duration(seconds: 30);
  static const enough = Duration(minutes: 4);

  final void Function(TrackPlay play) onPlay;
  PlayDetector(this.onPlay);

  String? _book;
  int _index = -1;
  Duration _last = Duration.zero;
  Duration _length = Duration.zero;
  Duration _heard = Duration.zero;
  DateTime? _started;
  bool _wasPlaying = false;

  void observe(String? bookId, PlaybackState state, DateTime at) {
    final playing = state.status == PlaybackStatus.playing;
    final looped =
        bookId == _book &&
        state.currentIndex == _index &&
        _wasPlaying &&
        _length > Duration.zero &&
        state.position < _last - _length * 0.5;
    if (bookId != _book || state.currentIndex != _index || looped) {
      finish();
      _book = bookId;
      _index = state.currentIndex;
      _heard = Duration.zero;
      _started = null;
      _last = state.position;
    }
    if (state.duration > Duration.zero) _length = state.duration;
    if (playing && _wasPlaying) {
      final delta = state.position - _last;
      // Generous for fast speeds, but a seek is never heard time.
      if (delta > Duration.zero && delta <= const Duration(seconds: 10)) {
        _heard += delta;
        _started ??= at.subtract(delta);
      }
    }
    _last = state.position;
    _wasPlaying = playing;
    if (state.status == PlaybackStatus.completed) finish();
  }

  /// Ends the current track's play, reporting it if it qualifies.
  void finish() {
    final book = _book, started = _started;
    if (book != null &&
        started != null &&
        _length >= minimumTrack &&
        (_heard >= _length * 0.5 || _heard >= enough)) {
      onPlay((bookId: book, trackIndex: _index, startedAt: started));
    }
    _heard = Duration.zero;
    _started = null;
  }
}

/// Reports finished plays of music from Subsonic servers (CP-08): opt-in
/// per connection, through `scrobble` only. Plays wait in a durable outbox
/// (`play-reports.json`) until the server accepts them, so a play made
/// offline is reported later, and each is removed as soon as it is
/// accepted, so it is reported once.
class PlayReportingService extends ChangeNotifier {
  final LibraryService library;
  final RemoteLibraryService remote;
  final Set<String> _enabled = {};
  final List<Map<String, dynamic>> _outbox = [];
  final Map<String, String> issues = {};
  late final PlayDetector detector = PlayDetector(_queue);
  Future<void>? _loading;
  Future<void> _pending = Future.value();
  StreamSubscription<PlaybackState>? _states;
  Timer? _timer;
  bool _disposed = false;

  PlayReportingService(this.library, this.remote);

  Set<String> get enabled => Set.unmodifiable(_enabled);
  int get pending => _outbox.length;

  Future<File> _file() async =>
      File('${(await library.storageDirectory()).path}/play-reports.json');

  Future<void> init() => _loading ??= _load();
  Future<void> _load() async {
    final file = await _file();
    if (!await file.exists()) return;
    if (await file.length() > 4 * 1024 * 1024) {
      throw const FormatException('Play report state is too large.');
    }
    final data = jsonDecode(await file.readAsString()) as Map;
    _enabled.addAll((data['enabled'] as List).cast<String>());
    _outbox.addAll(
      (data['outbox'] as List).map((e) => (e as Map).cast<String, dynamic>()),
    );
  }

  Future<void> _save() async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({
        'schema': 1,
        'enabled': _enabled.toList(),
        'outbox': _outbox,
      }),
      flush: true,
    );
    await temporary.rename(file.path);
  }

  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _pending.then((_) => operation());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  /// Follows the player. Plays of other content are ignored when queued.
  void attach(Stream<PlaybackState> states, String? Function() bookId) {
    _states ??= states.listen(
      (state) => detector.observe(bookId(), state, DateTime.now()),
    );
    _timer ??= Timer.periodic(const Duration(minutes: 1), (_) {
      if (!_disposed && _outbox.isNotEmpty) flush().ignore();
    });
  }

  Future<void> setEnabled(String connectionId, bool enabled) =>
      _serial(() async {
        await init();
        await remote.init();
        if (!remote.connections.any(
          (c) => c.id == connectionId && c.kind == 'subsonic',
        )) {
          throw const FormatException('Choose a Subsonic connection.');
        }
        if (enabled) {
          _enabled.add(connectionId);
        } else {
          _enabled.remove(connectionId);
          // Plays not yet sent for this server are dropped with consent.
          final drop = await _linkedTo(connectionId);
          _outbox.removeWhere((e) => drop.contains(e['bookId']));
        }
        await _save();
        if (!_disposed) notifyListeners();
      });

  Future<Set<String>> _linkedTo(String connectionId) async {
    final connection = remote.connections
        .where((c) => c.id == connectionId)
        .firstOrNull;
    if (connection == null) return {};
    final links = await library.db.select(library.db.remoteLinks).get();
    return {
      for (final link in links)
        if (link.serverUrl == connection.url.toString() &&
            link.userId == 'subsonic:${connection.username}')
          link.bookId,
    };
  }

  RemoteConnection? _connectionFor(RemoteLink link) => remote.connections
      .where(
        (c) =>
            _enabled.contains(c.id) &&
            c.kind == 'subsonic' &&
            c.url.toString() == link.serverUrl &&
            'subsonic:${c.username}' == link.userId,
      )
      .firstOrNull;

  void _queue(TrackPlay play) => _serial(() async {
    await init();
    await remote.init();
    final link = await (library.db.select(
      library.db.remoteLinks,
    )..where((t) => t.bookId.equals(play.bookId))).getSingleOrNull();
    if (link == null || _connectionFor(link) == null) return;
    _outbox.add({
      'id': const Uuid().v4(),
      'bookId': play.bookId,
      'track': play.trackIndex,
      'startedAt': play.startedAt.millisecondsSinceEpoch,
    });
    await _save();
    if (!_disposed) notifyListeners();
  }).ignore();

  /// Sends waiting plays. Each is removed once the server accepts it.
  Future<Map<String, Object?>> flush() => _serial(() async {
    await init();
    await remote.init();
    final links = {
      for (final l in await library.db.select(library.db.remoteLinks).get())
        l.bookId: l,
    };
    final songs = <String, List<String>>{};
    for (final entry in List.of(_outbox)) {
      final bookId = entry['bookId'] as String;
      final link = links[bookId];
      final connection = link == null ? null : _connectionFor(link);
      if (link == null || connection == null) {
        _outbox.remove(entry); // book or server gone, or reporting disabled
        continue;
      }
      final client = remote.createClient(connection);
      try {
        final ids = songs[bookId] ??= [
          for (final t in await client.subsonic!.streamTracks(link.itemId))
            t.path.split('/').last,
        ];
        final index = entry['track'] as int;
        final tracks = await library.db.tracksFor(bookId);
        if (ids.length != tracks.length || index >= ids.length) {
          _outbox.remove(entry);
          issues[bookId] =
              'The album changed on the server; a play was not reported.';
          continue;
        }
        await client.subsonic!.scrobble(
          ids[index],
          DateTime.fromMillisecondsSinceEpoch(entry['startedAt'] as int),
        );
        _outbox.remove(entry);
        issues.remove(bookId);
        await _save();
      } catch (_) {
        // Offline or refused: keep it for the next attempt.
        issues[bookId] = 'Plays will be reported when the server is reachable.';
        break;
      } finally {
        client.close();
      }
    }
    await _save();
    if (!_disposed) notifyListeners();
    return status();
  });

  Map<String, Object?> status() => {
    'enabled': _enabled.toList(),
    'pending': _outbox.length,
    'issues': Map.of(issues),
  };

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    _states?.cancel();
    super.dispose();
  }

  Future<void> shutdown() async {
    detector.finish();
    dispose();
    await _pending;
  }
}
