import 'package:crisp_storage/crisp_storage.dart'
    show SmbBackend, parseSmbBackend;

import '../cli/control_protocol.dart';
import 'catalog/librivox.dart';
import 'podcast/podcast_service.dart';
import 'radio/radio_catalogue.dart';
import 'radio/radio_directory.dart';
import 'radio/radio_service.dart';
import 'radio/station_playlist.dart';
import '../models/listening_journal.dart';
import 'sync/folder_progress_service.dart';
import 'sync/plex_progress_service.dart';
import 'sync/server_progress_service.dart';
import 'sync/play_reporting.dart';
import 'server/remote_library_service.dart';
import 'server/remote_client.dart' show libsmb2Bundled;
import 'server/smb_check.dart';
import 'audio/waveform_service.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'listening_stats.dart';
import 'notes_export.dart';
import 'podcast/podcast_extras.dart' show TranscriptCue;
import 'transcription/passage_search_service.dart';
import 'transcription/transcription_service.dart';
import 'listening_journal_service.dart';

import 'package:path/path.dart' as p;

import 'audio/playback_service.dart';
import 'library_service.dart';
import 'transfer/direct_audio_import.dart';
import 'settings_service.dart';
import 'db/app_database.dart';

/// An authenticated loopback endpoint for the desktop CLI. No database is opened
/// by the client, and imported audio is streamed into the app's sandbox first.
class DesktopControlService {
  final LibraryService library;
  final PlaybackService playback;
  final File descriptor;
  final RemoteLibraryService? remote;
  final PlexProgressService? progressSync;

  /// Audiobookshelf and Jellyfin progress sync, one service per kind.
  final List<ServerProgressService> serverSyncs;
  final PlayReportingService? playReports;
  final FolderProgressService? folderSync;
  final WaveformService waveforms;
  final SmbCheck smbCheck;
  final RadioService radio;
  final RadioDirectory directory;
  final RadioCatalogue catalogue;
  final PodcastService? podcasts;
  final TranscriptionService? transcriber;
  Map<String, Object?>? _asrResult;
  final PassageSearchService? passages;
  Map<String, Object?>? _passageResult;
  final LibriVoxImporter? libriVox;
  final _libriVoxResults = <String, LibriVoxBook>{};
  final String _token = base64Url.encode(
    List<int>.generate(32, (_) => Random.secure().nextInt(256)),
  );
  final Map<String, ({Directory directory, List<String> files})> _batches = {};
  DirectAudioImport? _linkImport;
  Future<String>? _linkResult;
  HttpServer? _server;
  StreamSubscription<HttpRequest>? _requests;
  Future<void> _commands = Future.value();

  DesktopControlService({
    required this.library,
    required this.playback,
    required this.descriptor,
    this.remote,
    this.progressSync,
    this.serverSyncs = const [],
    this.playReports,
    this.folderSync,
    WaveformService? waveforms,
    SmbCheck? smbCheck,
    RadioService? radio,
    RadioDirectory? directory,
    RadioCatalogue? catalogue,
    this.podcasts,
    this.transcriber,
    this.passages,
    this.libriVox,
  }) : waveforms = waveforms ?? WaveformService.shared,
       smbCheck = smbCheck ?? SmbCheck(),
       radio = radio ?? RadioService(library.db),
       directory = directory ?? RadioDirectory(),
       catalogue = catalogue ?? RadioCatalogue();

  Future<void> start() async {
    if (_server != null) throw StateError('Desktop control is already running');
    final server = _server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    server.idleTimeout = const Duration(seconds: 30);
    _requests = server.listen((request) {
      // Transfer pause/status must remain responsive while a download command
      // owns the normal mutation queue. Authentication is still checked below.
      if (request.uri.path == '/transfers' ||
          request.uri.path == '/audio-link' ||
          request.uri.path == '/waveform' ||
          request.uri.path == '/sync' ||
          request.uri.path == '/diagnostics') {
        unawaited(_handle(request));
        return;
      }
      // Serialize CLI mutations, including imports and their responses.
      _commands = _commands.then((_) => _handle(request)).catchError((
        Object error,
      ) {
        // A disconnected client must not break the queue for the next command.
        stderr.writeln('Desktop CLI request failed: $error');
      });
    });
    final temporaryDescriptor = File('${descriptor.path}.$pid.tmp');
    try {
      await descriptor.parent.create(recursive: true);
      // Create privately before writing the bearer token.
      await temporaryDescriptor.writeAsString('');
      if (!Platform.isWindows) {
        final result = await Process.run('/bin/chmod', [
          '600',
          temporaryDescriptor.path,
        ]);
        if (result.exitCode != 0) {
          throw FileSystemException(
            'Could not secure CLI descriptor',
            descriptor.path,
          );
        }
      }
      await temporaryDescriptor.writeAsString(
        jsonEncode({'port': server.port, 'token': _token, 'pid': pid}),
        flush: true,
      );
      await temporaryDescriptor.rename(descriptor.path);
    } catch (_) {
      await dispose();
      rethrow;
    } finally {
      if (await temporaryDescriptor.exists()) {
        await temporaryDescriptor.delete();
      }
    }
  }

  Map<String, Object?> _status() {
    final state = playback.state;
    final station = playback.currentStation;
    return {
      'bookId': playback.currentBookId,
      if (station != null)
        'station': {
          'id': station.id,
          'name': station.name,
          'nowPlaying': playback.liveTitle,
          'reconnecting': playback.isReconnecting,
          'canRewind': playback.canRewindLive,
          'behindMs': playback.liveBehind.inMilliseconds,
        },
      'status': state.status.name,
      'streaming': playback.isStreaming,
      'canStream': playback.canStream,
      'positionMs': playback.bookPosition.inMilliseconds,
      'durationMs': playback.bookDuration?.inMilliseconds,
      'trackIndex': state.currentIndex,
      'speed': state.speed,
      'volume': state.volume,
      'error': state.error,
      'sleepRemainingMs': playback.sleepRemaining.inMilliseconds,
      'sleepEndOfChapter': playback.sleepEndOfChapter,
      'loopStartMs': playback.loopStart?.inMilliseconds,
      'loopEndMs': playback.loopEnd?.inMilliseconds,
      'waitingForChapterEnd': playback.isWaitingForChapterEnd,
      'audioEffectsSupported': playback.supportsAudioEffects,
      'audioEffectsError': playback.audioEffectsError,
      'returnTrail': playback.isReturnTrailActive
          ? {
              'active': true,
              'clipIndex': playback.returnTrailClipIndex,
              'plan': playback.returnTrailPlan!.toJson(),
            }
          : {'active': false},
    };
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    response.headers.contentType = ContentType.json;
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    try {
      if (request.headers.value(HttpHeaders.authorizationHeader) !=
              'Bearer $_token' ||
          request.headers.value('origin') != null) {
        response.statusCode = HttpStatus.forbidden;
        response.write(jsonEncode({'error': 'Unauthorized CLI request'}));
        return;
      }
      if (request.method != 'POST') {
        response.statusCode = HttpStatus.methodNotAllowed;
        response.write(jsonEncode({'error': 'Use POST'}));
        return;
      }
      Object? result;
      if (request.uri.path == '/import') {
        result = await _import(request);
      } else if (request.uri.path == '/command' ||
          request.uri.path == '/transfers' ||
          request.uri.path == '/audio-link' ||
          request.uri.path == '/waveform' ||
          request.uri.path == '/sync' ||
          request.uri.path == '/diagnostics') {
        final bytes = <int>[];
        await for (final chunk in request) {
          bytes.addAll(chunk);
          if (bytes.length > 64 * 1024 * 1024) {
            throw const FormatException('Command is too large');
          }
        }
        final body = jsonDecode(utf8.decode(bytes));
        if (body is! Map<String, dynamic>) {
          throw const FormatException('Expected a command object');
        }
        if (request.uri.path == '/transfers' &&
            !{'server-cancel', 'server-downloads'}.contains(body['command'])) {
          throw const FormatException(
            'Only transfer pause/status can bypass the command queue',
          );
        }
        if (request.uri.path == '/sync' &&
            !independentSyncCommands.contains(body['command'])) {
          throw const FormatException(
            'Only independent sync operations can use this endpoint',
          );
        }
        if ((request.uri.path == '/diagnostics') !=
            diagnosticCommands.contains(body['command'])) {
          throw const FormatException(
            'Diagnostics run only on the diagnostics endpoint',
          );
        }
        if (request.uri.path == '/waveform' && body['command'] != 'waveform') {
          throw const FormatException(
            'Only waveform analysis can bypass this queue',
          );
        }
        if ((request.uri.path == '/audio-link') !=
            audioLinkCommands.contains(body['command'])) {
          throw const FormatException(
            'Use the audio link endpoint for link imports',
          );
        }
        result = await _command(body);
      } else {
        response.statusCode = HttpStatus.notFound;
        result = {'error': 'Unknown endpoint'};
      }
      response.write(jsonEncode(result));
    } catch (error) {
      response.statusCode = HttpStatus.badRequest;
      response.write(jsonEncode({'error': error.toString()}));
    } finally {
      try {
        await response.close();
      } on IOException {
        // A CLI client can disconnect while a command is completing.
      }
    }
  }

  Future<Object?> _import(HttpRequest request) async {
    final name = request.uri.queryParameters['name'];
    if (name == null ||
        name.isEmpty ||
        p.basename(name) != name ||
        !{
          '.m4b',
          '.m4a',
          '.mp3',
          '.flac',
          '.ogg',
          '.wav',
          '.aac',
          '.opus',
          '.wma',
          '.aiff',
          '.aif',
          '.mp2',
          '.mov',
          '.webm',
          '.3gp',
          '.mkv',
          '.mka',
        }.contains(p.extension(name).toLowerCase())) {
      throw const FormatException('An audio filename is required');
    }
    final batch = request.uri.queryParameters['batch'];
    if (batch != null && !_batches.containsKey(batch)) {
      throw const FormatException('Unknown import batch');
    }
    final temp = batch == null
        ? await Directory.systemTemp.createTemp('crisper_cli_')
        : _batches[batch]!.directory;
    try {
      var file = File(p.join(temp.path, name));
      var duplicate = 1;
      while (await file.exists()) {
        file = File(
          p.join(
            temp.path,
            '${p.basenameWithoutExtension(name)}_${duplicate++}${p.extension(name)}',
          ),
        );
      }
      final sink = file.openWrite();
      try {
        await sink.addStream(request);
      } finally {
        await sink.close();
      }
      if (await file.length() == 0) {
        throw const FormatException('Audio file is empty');
      }
      if (batch != null) {
        _batches[batch]!.files.add(file.path);
        return {'staged': p.basename(file.path)};
      }
      final id = await library.importFiles([file.path]);
      return {'bookId': id};
    } finally {
      if (batch == null) await temp.delete(recursive: true);
    }
  }

  Future<Object?> _command(Map<String, dynamic> args) async {
    final command = args['command'];
    final bookId = args['bookId'];
    switch (command) {
      case 'import-url-cancel':
        return {'cancelled': _linkImport?.cancel() ?? false};
      case 'import-url':
        if (_server == null || _linkImport != null) {
          throw StateError('An audio link import cannot start right now.');
        }
        final url = _string(args, 'url');
        final job = DirectAudioImport(library);
        _linkImport = job;
        try {
          final result = _linkResult = job.importUrl(
            url,
            title: args['title'] as String?,
          );
          return {'bookId': await result};
        } finally {
          _linkImport = null;
          _linkResult = null;
        }
      case 'smb-check':
        final engines = args['engines'];
        return smbCheck.run(
          url: _string(args, 'url'),
          username: _string(args, 'username'),
          secret: _string(args, 'secret'),
          requireEncryption: args['requireEncryption'] != false,
          engines: engines == null
              ? [if (libsmb2Bundled) SmbBackend.libsmb2, SmbBackend.rust]
              : [
                  for (final name in engines as List)
                    parseSmbBackend(name) ??
                        (throw FormatException('Unknown SMB engine: $name')),
                ],
          file: args['file'] as String?,
          write: args['write'] == true,
        );
      case 'folder-sync-status' ||
          'folder-sync-configure' ||
          'folder-sync-now' ||
          'folder-sync-coverage' ||
          'folder-sync-journal' ||
          'folder-sync-resolve':
        final service = folderSync;
        if (service == null) {
          throw const FormatException('Folder progress sync is unavailable');
        }
        await service.init();
        if (command == 'folder-sync-coverage') {
          final enabled = args['enabled'];
          if (enabled is! bool) {
            throw const FormatException('enabled must be true or false');
          }
          await service.setShareCoverage(enabled);
        } else if (command == 'folder-sync-journal') {
          final enabled = args['enabled'];
          if (enabled is! bool) {
            throw const FormatException('enabled must be true or false');
          }
          await service.setShareJournal(enabled);
        } else if (command == 'folder-sync-configure') {
          await service.configure(
            connectionId: args['connectionId'] as String?,
            folder: args['folder'] as String? ?? '',
            passphrase: args['passphrase'] as String? ?? '',
          );
        } else if (command == 'folder-sync-now' ||
            command == 'folder-sync-resolve') {
          final id = command == 'folder-sync-resolve'
              ? _string(args, 'bookId')
              : null;
          final choice = command == 'folder-sync-resolve'
              ? _string(args, 'choice')
              : null;
          final reload =
              choice != null &&
              choice != 'local' &&
              playback.currentBookId == id;
          if (reload) await playback.unload();
          try {
            await service.synchronize(resolveBookId: id, choice: choice);
          } finally {
            if (reload) await playback.loadBook(id!);
          }
        }
        return service.status();
      case 'plays-status' || 'plays-enable' || 'plays-flush':
        final reports =
            playReports ??
            (throw const FormatException('Play reporting is unavailable'));
        await reports.init();
        if (command == 'plays-enable') {
          if (args['enabled'] is! bool) {
            throw const FormatException('enabled must be true or false');
          }
          await reports.setEnabled(
            _string(args, 'connectionId'),
            args['enabled'] as bool,
          );
        } else if (command == 'plays-flush') {
          return reports.flush();
        }
        return reports.status();
      case 'sync-status' || 'sync-enable' || 'sync-now' || 'sync-resolve':
        // Plex, Audiobookshelf and Jellyfin share these commands; each
        // service only touches books linked to its own enabled connections.
        final sync = progressSync;
        if (sync == null && serverSyncs.isEmpty) {
          throw const FormatException('Progress sync is unavailable');
        }
        await sync?.init();
        for (final s in serverSyncs) {
          await s.init();
        }
        if (command == 'sync-enable') {
          if (args['enabled'] is! bool) {
            throw const FormatException('enabled must be true or false');
          }
          final id = _string(args, 'connectionId');
          final kind = remote?.connections
              .where((c) => c.id == id)
              .firstOrNull
              ?.kind;
          final target = serverSyncs.where((s) => s.kind == kind).firstOrNull;
          if (target != null) {
            await target.setEnabled(id, args['enabled'] as bool);
          } else {
            if (sync == null) {
              throw const FormatException('Plex progress sync is unavailable');
            }
            await sync.setEnabled(id, args['enabled'] as bool);
          }
        } else if (command == 'sync-now' || command == 'sync-resolve') {
          final id = args['bookId'] as String?;
          final choice = command == 'sync-resolve'
              ? _string(args, 'choice')
              : null;
          final reload = choice == 'remote' && playback.currentBookId == id;
          if (reload) await playback.unload();
          try {
            await sync?.synchronize(bookId: id, choice: choice);
            for (final s in serverSyncs) {
              await s.synchronize(bookId: id, choice: choice);
            }
          } finally {
            if (reload) await playback.loadBook(id!);
          }
        }
        return {
          ...?sync?.status(),
          for (final s in serverSyncs) s.kind: s.status(),
        };
      case 'server-cancel':
        if (remote == null) {
          throw const FormatException('Remote libraries are unavailable');
        }
        remote!.pauseDownload();
        return remote!.status();
      case 'server-downloads':
        if (remote == null) {
          throw const FormatException('Remote libraries are unavailable');
        }
        await remote!.init();
        return remote!.status();
      case 'server-discard':
        if (remote == null) {
          throw const FormatException('Remote libraries are unavailable');
        }
        await remote!.discard(_string(args, 'downloadId'));
        return remote!.status();
      case 'server-resume':
        if (remote == null) {
          throw const FormatException('Remote libraries are unavailable');
        }
        return {'bookId': await remote!.resume(_string(args, 'downloadId'))};
      case 'servers' ||
          'server-connect' ||
          'server-settings' ||
          'server-disconnect' ||
          'server-browse' ||
          'server-download':
        final service = remote;
        if (service == null) {
          throw const FormatException('Remote libraries are unavailable');
        }
        await service.init();
        switch (command) {
          case 'server-settings':
            final id = _string(args, 'connectionId');
            if (args.containsKey('smbBackend')) {
              final backend = parseSmbBackend(args['smbBackend']);
              if (backend == null) {
                throw const FormatException('SMB backend is required.');
              }
              await service.setSmbBackend(id, backend);
            }
            return service.connections.firstWhere((c) => c.id == id).toJson();
          case 'server-connect':
            await service.connect(
              name: _string(args, 'name'),
              kind: _string(args, 'kind'),
              url: args['url'] as String? ?? '',
              secret: _string(args, 'secret'),
              username: args['username'] as String? ?? '',
              allowLocalHttp: args['allowLocalHttp'] == true,
              requireEncryption: args['requireEncryption'] != false,
              smbBackend: parseSmbBackend(args['smbBackend']),
              hostKey: args['hostKey'] as String?,
              twoFactorCode: args['twoFactorCode'] as String?,
            );
          case 'server-disconnect':
            await service.disconnect(_string(args, 'connectionId'));
          case 'server-browse':
            return [
              for (final e in await service.browse(
                _string(args, 'connectionId'),
                args['path'] as String? ?? '',
              ))
                e.toJson(),
            ];
          case 'server-stream':
            final id = await service.stream(
              _string(args, 'connectionId'),
              _string(args, 'path'),
              args['title'] as String? ?? '',
            );
            return {'bookId': id};
          case 'book-download':
            return (await service.downloadStreamed(
              _string(args, 'bookId'),
            )).toJson();
          case 'server-download':
            final path = args['path'];
            if (path is! String) {
              throw const FormatException('path is required');
            }
            if (args['background'] == true) {
              return (await service.startDownload(
                _string(args, 'connectionId'),
                path,
                _string(args, 'title'),
                author: args['author'] as String? ?? '',
                file: args['file'] == true,
              )).toJson();
            }
            return {
              'bookId': await service.download(
                _string(args, 'connectionId'),
                path,
                _string(args, 'title'),
                author: args['author'] as String? ?? '',
                file: args['file'] == true,
              ),
            };
        }
        return service.status();
      case 'import-begin':
        final id = base64Url.encode(
          List.generate(24, (_) => Random.secure().nextInt(256)),
        );
        _batches[id] = (
          directory: await Directory.systemTemp.createTemp('crisper_batch_'),
          files: <String>[],
        );
        return {'batch': id};
      case 'import-commit' || 'import-cancel':
        final batch = args['batch'];
        final staged = _batches.remove(batch);
        if (staged == null) {
          throw const FormatException('Unknown import batch');
        }
        try {
          if (command == 'import-cancel') return {'cancelled': true};
          final paths = staged.files;
          if (paths.isEmpty) {
            throw const FormatException('No audio files uploaded');
          }
          final title = args['title'];
          final author = args['author'];
          if ((title != null && title is! String) ||
              (author != null && author is! String)) {
            throw const FormatException('Invalid book metadata');
          }
          return {
            'bookId': await library.importFiles(
              paths,
              title: title as String?,
              author: author as String?,
              preserveOrder: true,
            ),
          };
        } finally {
          await staged.directory.delete(recursive: true);
        }
      case 'book-edit':
        final changes = args['changes'];
        if (changes is! Map<String, dynamic>) {
          throw const FormatException('changes must be an object');
        }
        await playback.updateBookDetails(_bookId(args), changes);
        return (await library.getBook(_bookId(args)))!.toJson();
      case 'book-cover':
        final image = _string(args, 'base64');
        if (image.length > 14 * 1024 * 1024) {
          throw const FormatException('Cover is too large');
        }
        final id = _bookId(args);
        await library.setCover(id, Uint8List.fromList(base64Decode(image)));
        await playback.updateBookDetails(id, {});
        return {'updated': true};
      case 'book-settings':
        final id = _bookId(args);
        if (args.containsKey('values') || args['reset'] == true) {
          final values = args['values'] ?? <String, dynamic>{};
          if (values is! Map<String, dynamic>) {
            throw const FormatException('values must be an object');
          }
          await playback.updateBookPreferences(
            id,
            values,
            reset: args['reset'] == true,
          );
        }
        return library.preferences(id);
      case 'mark':
        await playback.markBook(_bookId(args), _string(args, 'status'));
      case 'refresh-metadata':
        final id = _bookId(args);
        final updated = await library.refreshMetadata(id);
        await playback.updateBookDetails(id, {});
        return {'refreshed': updated};
      case 'queue':
        final entries = await library.db.queue();
        return [
          for (var i = 0; i < entries.length; i++)
            {
              'position': i + 1,
              'book': (await library.getBook(entries[i].bookId))?.toJson(),
            },
        ];
      case 'queue-add':
        final position = args['position'];
        if (position != null && (position is! int || position < 1)) {
          throw const FormatException('position must be a positive integer');
        }
        await playback.enqueue(
          _bookId(args),
          position: position == null ? null : (position as int) - 1,
        );
      case 'queue-remove':
        await playback.removeFromQueue(_bookId(args));
      case 'queue-play':
        await playback.playNextQueued();
      case 'stats':
        return listeningStats(
          await library.db.select(library.db.listeningHistory).get(),
        );
      case 'refresh-chapters':
        return {'refreshed': await playback.refreshChapters(_bookId(args))};
      case 'chapters':
        final id = _bookId(args);
        return [for (final ch in await library.db.chaptersFor(id)) ch.toJson()];
      case 'chapter':
        final id = _bookId(args);
        final chapters = await library.db.chaptersFor(id);
        final index = _number(args, 'index', 1, chapters.length).toInt() - 1;
        if (playback.currentBookId != id) await playback.loadBook(id);
        await playback.seekChapter(chapters[index]);
      case 'next-chapter':
        await playback.nextChapter();
      case 'previous-chapter':
        await playback.previousChapter();
      case 'next':
        await playback.nextTrack();
      case 'previous':
        await playback.previousTrack();
      case 'skip':
        final seconds = _number(args, 'seconds', -86400, 86400).toInt();
        if (seconds >= 0) {
          await playback.skipForward(seconds);
        } else {
          await playback.skipBack(-seconds);
        }
      case 'stop':
        await playback.stop();
      case 'sleep':
        if (args['cancel'] == true) {
          playback.cancelSleepTimer();
        } else if (args.containsKey('extendSeconds')) {
          final seconds = _number(args, 'extendSeconds', 0.001, 86400);
          playback.extendSleepTimer(
            Duration(milliseconds: (seconds * 1000).round()),
          );
        } else {
          final seconds = _number(args, 'seconds', 0, 86400);
          if (playback.currentBookId == null && !playback.isLive) {
            throw StateError('No book or station loaded');
          }
          playback.setSleepTimer(
            Duration(milliseconds: (seconds * 1000).round()),
            endOfChapter: args['endOfChapter'] == true,
          );
        }
      case 'bookmark-go' || 'bookmark-edit' || 'bookmark-delete':
        final id = _string(args, 'id');
        final rows = await library.db.select(library.db.bookmarks).get();
        final found = rows.where((row) => row.id == id).firstOrNull;
        if (found == null) throw const FormatException('Unknown bookmark ID');
        if (command == 'bookmark-go') {
          await playback.seekBookmark(found);
        }
        if (command == 'bookmark-edit') {
          await playback.bookmarks.update(
            id,
            _string(args, 'title'),
            args.containsKey('note') ? args['note'] as String? : found.note,
          );
        }
        if (command == 'bookmark-delete') {
          await playback.bookmarks.delete(id);
        }
      case 'history':
        return [
          for (final row
              in bookId == null
                  ? await playback.history.recent()
                  : await playback.history.forBook(_string(args, 'bookId')))
            row.toJson(),
        ];
      case 'journal':
        String? optionalText(String key) {
          final value = args[key];
          if (value == null) return null;
          if (value is! String) throw FormatException('$key must be a string');
          return value;
        }
        int? optionalInteger(String key) {
          final value = args[key];
          if (value == null) return null;
          if (value is! int) throw FormatException('$key must be an integer');
          return value;
        }
        final rawPassage = args['passage'];
        if (rawPassage != null && rawPassage is! Map<String, dynamic>) {
          throw const FormatException('passage must be a JSON object');
        }
        final passage = rawPassage == null
            ? null
            : JournalPassageFilter.fromJson(rawPassage as Map<String, dynamic>);
        return (await playback.listeningJournal(
          bookId: optionalText('bookId'),
          fromUtcMs: optionalInteger('fromUtcMs'),
          beforeUtcMs: optionalInteger('beforeUtcMs'),
          passage: passage,
          cursor: optionalText('cursor'),
          limit: optionalInteger('limit') ?? 50,
        )).toJson();
      case 'journal-open':
        final entry = await ListeningJournalService(
          library.db,
        ).getEntry(_string(args, 'id'));
        if (entry == null) throw const FormatException('Unknown journal entry');
        final point = args['point'] ?? 'end';
        if (!['start', 'end', 'target'].contains(point)) {
          throw const FormatException('point must be start, end, or target');
        }
        if (point == 'target' && entry.targetFilePath == null) {
          throw const FormatException('This entry has no jump destination');
        }
        final bookmark = await playback.resumeJournalPosition(
          bookId: entry.bookId,
          filePath: point == 'target' ? entry.targetFilePath! : entry.filePath,
          positionMs: point == 'target'
              ? entry.targetPositionMs!
              : point == 'start'
              ? entry.startMs
              : entry.endMs,
        );
        return {
          'opened': entry.id,
          'paused': true,
          'savedBookmarkId': bookmark,
        };
      case 'clear-journal':
        if (args['confirm'] != true) {
          throw const FormatException('Explicit confirmation is required');
        }
        final requestedBook = args['bookId'];
        if (requestedBook != null && requestedBook is! String) {
          throw const FormatException('bookId must be a string');
        }
        await playback.clearListeningJournal(bookId: requestedBook as String?);
        return {'cleared': 'journal'};
      case 'clear-history' || 'clear-bookmarks':
        if (args['confirm'] != true) {
          throw const FormatException('Explicit confirmation is required');
        }
        if (command == 'clear-history') {
          await playback.clearListeningHistory();
        } else {
          await library.db.clearAllBookmarks();
        }
        return {'cleared': command};
      case 'export':
        await playback.handleAppPaused();
        return library.db.exportAllJson();
      case 'restore':
        final data = args['data'];
        if (data is! Map<String, dynamic>) {
          throw const FormatException('Expected library JSON');
        }
        await playback.unload();
        await library.db.importAllJson(data);
        return {'restored': true};
      case 'settings':
        final settings = playback.settings;
        if (settings == null) throw StateError('Settings are unavailable');
        if (args['key'] == 'listeningJournalEnabled') {
          final value = args['value'];
          if (value is! bool) {
            throw const FormatException('Expected true or false');
          }
          await playback.setListeningJournalEnabled(value);
        } else if (args.containsKey('key')) {
          _setSetting(settings, args);
        }
        return _settings(settings);
      case 'waveform':
        final state = playback.state;
        final waveBook = playback.currentBookId;
        final path = state.currentFile;
        if (path == null) throw StateError('Load a book first');
        final wave = await waveforms.generate(path, state.duration);
        return {
          'scope': 'currentTrack',
          'bookId': waveBook,
          'trackIndex': state.currentIndex,
          ...wave.toJson(),
        };
      case 'status':
        return _status();
      case 'librivox-search':
        final importer =
            libriVox ?? (throw StateError('LibriVox is not available'));
        final field = args['field'] == 'author'
            ? LibriVoxField.author
            : LibriVoxField.title;
        final offset = args['offset'] ?? 0;
        if (offset is! int || offset < 0) {
          throw const FormatException('offset must be a whole number');
        }
        final books = await importer.client.search(
          _string(args, 'query'),
          field: field,
          language: args['language'] is String
              ? args['language'] as String
              : '',
          offset: offset,
        );
        for (final b in books) {
          if (_libriVoxResults.length > 500) _libriVoxResults.clear();
          _libriVoxResults[b.id] = b;
        }
        return [
          for (final b in books)
            {
              'id': b.id,
              'title': b.title,
              'authors': b.authorNames,
              'translators': [for (final t in b.translators) t.name],
              'readers': b.readers,
              'language': b.language,
              'durationSeconds': b.duration.inSeconds,
              'catalogUrl': b.catalogUrl?.toString(),
              'importedBookId': await importer.importedBook(b.id),
            },
        ];
      case 'librivox-import':
        final importer =
            libriVox ?? (throw StateError('LibriVox is not available'));
        final book = _libriVoxResults[_string(args, 'id')];
        if (book == null) {
          throw StateError('Search for the title first (librivox-search)');
        }
        return {'bookId': await importer.import(book)};
      case 'podcasts':
        return [
          for (final p in await _podcasts.podcasts())
            {
              'id': p.id,
              'title': p.title,
              'author': p.author,
              'private': p.isPrivate,
              // A private feed's link is a credential and is never shown.
              if (!p.isPrivate) 'feedUrl': p.feedUrl,
              'lastRefreshedAtMs': p.lastRefreshedAtMs,
              'autoDownload': p.autoDownload,
              if (p.license.isNotEmpty) 'license': p.license,
            },
        ];
      case 'podcast-auto':
        final id = _string(args, 'podcastId');
        if (await _podcasts.podcast(id) == null) {
          throw StateError('Podcast not found');
        }
        final on = args['on'];
        if (on is! bool) throw const FormatException('on must be true/false');
        await _podcasts.setAutoDownload(id, on);
        return {'podcastId': id, 'autoDownload': on};
      case 'podcast-subscribe':
        final podcast = await _podcasts.subscribe(
          _string(args, 'link'),
          private: args['private'] == true,
        );
        return {'id': podcast.id, 'title': podcast.title};
      case 'podcast-refresh':
        final id = args['podcastId'];
        if (id == null) {
          return [for (final r in await _podcasts.refreshAll()) r.toJson()];
        }
        return (await _podcasts.refresh(_string(args, 'podcastId'))).toJson();
      case 'podcast-episodes':
        final id = _string(args, 'podcastId');
        if (await _podcasts.podcast(id) == null) {
          throw StateError('Podcast not found');
        }
        return [
          for (final e in await _podcasts.episodes(id))
            {
              'id': e.id,
              'title': e.title,
              'publishedAtMs': e.publishedAtMs,
              'durationMs': e.durationMs,
              'bookId': e.bookId,
            },
        ];
      case 'podcast-download':
        return {'bookId': await _podcasts.download(_string(args, 'episodeId'))};
      case 'podcast-import-opml':
        final text = _string(args, 'text');
        if (text.length > PodcastService.maxFeedBytes) {
          throw const FormatException('The OPML file is too large');
        }
        return (await _podcasts.importOpml(text)).toJson();
      case 'podcast-export-opml':
        return {'opml': PodcastService.exportOpml(await _podcasts.podcasts())};
      case 'podcast-unsubscribe':
        final id = _string(args, 'podcastId');
        if (await _podcasts.podcast(id) == null) {
          throw StateError('Podcast not found');
        }
        await _podcasts.unsubscribe(id);
        return {'unsubscribed': id};
      case 'radio-list':
        return [for (final s in await radio.stations()) _stationJson(s)];
      case 'radio-add':
        final station = await radio.addFromLink(
          _string(args, 'link'),
          name: args['name'] is String ? args['name'] as String : null,
          favorite: args['favorite'] != false,
        );
        return _stationJson(station);
      case 'radio-import':
        final text = _string(args, 'text');
        if (text.length > StationPlaylist.maxPlaylistBytes) {
          throw const FormatException('The playlist is too large');
        }
        return [
          for (final s in await radio.importPlaylist(text)) _stationJson(s),
        ];
      case 'radio-export':
        final favorites = (await radio.stations()).where((s) => s.favorite);
        return {'m3u': RadioService.exportM3u(favorites)};
      case 'radio-play':
        final station = await radio.station(_string(args, 'stationId'));
        if (station == null) throw StateError('Station not found');
        await playback.playStation(station);
      case 'radio-stop':
        await playback.stopStation();
      case 'radio-rewind':
        final seconds = args['seconds'];
        if (seconds is! int || seconds == 0) {
          throw const FormatException('seconds must be a whole number');
        }
        await playback.rewindLive(Duration(seconds: seconds));
      case 'radio-live':
        await playback.goLive();
      case 'radio-favorite':
        final id = _string(args, 'stationId');
        if (await radio.station(id) == null) {
          throw StateError('Station not found');
        }
        if (args['favorite'] is! bool) {
          throw const FormatException('favorite must be true or false');
        }
        await radio.setFavorite(id, args['favorite'] as bool);
        return _stationJson((await radio.station(id))!);
      case 'radio-rename':
        final id = _string(args, 'stationId');
        if (await radio.station(id) == null) {
          throw StateError('Station not found');
        }
        await radio.rename(id, _string(args, 'name'));
        return _stationJson((await radio.station(id))!);
      case 'radio-delete':
        final id = _string(args, 'stationId');
        if (playback.currentStation?.id == id) await playback.stopStation();
        await radio.delete(id);
        return {'deleted': id};
      case 'radio-search':
        final fieldName = args['field'] ?? 'name';
        final field = DirectoryField.values
            .where((f) => f.name == fieldName)
            .firstOrNull;
        if (field == null) {
          throw const FormatException(
            'field must be name, tag, countryCode or language',
          );
        }
        final offset = args['offset'] ?? 0;
        if (offset is! int || offset < 0) {
          throw const FormatException('offset must be a whole number');
        }
        // Offline by default: the bundled snapshot sends nothing anywhere.
        final results =
            await (args['online'] == true
                ? directory.search
                : catalogue.search)(
              _string(args, 'query'),
              field: field,
              offset: offset,
              httpsOnly: args['httpsOnly'] == true,
            );
        return [
          for (final s in results)
            {
              'uuid': s.uuid,
              'name': s.name,
              'streamUrl': s.streamUrl.toString(),
              'homepage': s.homepage,
              'tags': s.tags,
              'countryCode': s.countryCode,
              'language': s.language,
              'format': s.format,
            },
        ];
      case 'coverage':
        final requestedBook = args['bookId'];
        if (requestedBook != null && requestedBook is! String) {
          throw const FormatException('bookId must be a string');
        }
        return (await playback.listeningCoverage(
          bookId: requestedBook as String?,
        )).toJson();
      case 'coverage-seek':
        final positionMs = args['positionMs'];
        if (positionMs is! int) {
          throw const FormatException('positionMs must be an integer');
        }
        await playback.seekCoverage(
          bookId: _string(args, 'bookId'),
          filePath: _string(args, 'filePath'),
          positionMs: positionMs,
        );
      case 'trail-plan' || 'trail-start':
        final seconds = args.containsKey('seconds')
            ? _number(args, 'seconds', 15, 300)
            : 60.0;
        final expectedBookId = args['bookId'];
        if (expectedBookId != null && expectedBookId is! String) {
          throw const FormatException('bookId must be a string');
        }
        final budget = Duration(milliseconds: (seconds * 1000).round());
        if (command == 'trail-plan') {
          return (await playback.previewReturnTrail(
            budget: budget,
            expectedBookId: expectedBookId as String?,
          )).toJson();
        }
        await playback.startReturnTrail(
          budget: budget,
          expectedBookId: expectedBookId as String?,
        );
      case 'trail-next':
        await playback.nextReturnTrailClip();
      case 'trail-return':
        await playback.finishReturnTrail();
      case 'trail-continue':
        await playback.finishReturnTrail(continueHere: true);
      case 'list':
        return _listBooks(args);
      case 'load' || 'play':
        if (bookId != null) {
          if (bookId is! String || await library.getBook(bookId) == null) {
            throw const FormatException('Unknown book ID');
          }
          await playback.loadBook(bookId);
        }
        if (playback.currentBookId == null) {
          throw StateError('Load a book with play BOOK_ID first');
        }
        if (command == 'play') await playback.play();
      case 'delete':
        if (bookId is! String || await library.getBook(bookId) == null) {
          throw const FormatException('Unknown book ID');
        }
        await library.deleteBook(bookId);
        return {'deleted': bookId};
      case 'pause':
        await playback.pause();
      case 'seek':
        if (playback.currentBookId == null) throw StateError('No book loaded');
        final seconds = _number(args, 'seconds', 0, 2147483647);
        await playback.seekBook(
          Duration(milliseconds: (seconds * 1000).round()),
        );
      case 'speed':
        await playback.setSpeed(_number(args, 'value', 0.5, 3));
      case 'mute':
        await playback.setVolume(0);
      case 'unmute':
        await playback.setVolume(playback.settings?.unmutedVolume ?? 1);
      case 'volume':
        await playback.setVolume(_number(args, 'value', 0, 1));
      case 'bookmark':
        if (playback.currentBookId == null) throw StateError('No book loaded');
        final title = args['title'];
        if (title != null && title is! String) {
          throw const FormatException('Invalid title');
        }
        return {
          'bookmarkId': await playback.addManualBookmark(
            title: title as String?,
            note: args['note'] as String?,
          ),
        };
      case 'loop-a':
        await playback.setLoopStart();
      case 'loop-b':
        await playback.setLoopEnd();
      case 'loop-clear':
        playback.clearLoop();
      case 'notes':
        final id = bookId ?? playback.currentBookId;
        if (id is! String) throw StateError('No book loaded');
        final notes = await bookNotesMarkdown(library.db, id);
        return {'count': notes.count, 'markdown': notes.markdown};
      case 'transcribe':
        final asr =
            transcriber ?? (throw StateError('Transcription is not available'));
        final id = bookId ?? playback.currentBookId;
        if (id is! String) throw StateError('No book loaded');
        if (asr.isRunning) {
          throw StateError('A transcription is already running');
        }
        _asrResult = null;
        // Long work: start it and report through transcribe-status.
        unawaited(
          asr
              .transcribe(id)
              .then(
                (n) => _asrResult = {'bookId': id, 'cues': n},
                onError: (Object e) =>
                    _asrResult = {'bookId': id, 'error': '$e'},
              ),
        );
        return {'started': id};
      case 'transcribe-status':
        final job = transcriber?.job;
        return {
          'running': job != null,
          if (job != null) ...{
            'bookId': job.bookId,
            'track': job.track,
            'tracks': job.tracks,
          },
          'last': _asrResult,
        };
      case 'transcribe-cancel':
        transcriber?.cancel();
        return {'cancelled': true};
      case 'transcript-delete':
        final asr =
            transcriber ?? (throw StateError('Transcription is not available'));
        final id = bookId ?? playback.currentBookId;
        if (id is! String) throw StateError('No book loaded');
        final deleted = await asr.deleteGenerated(id);
        // The meaning index was built from that transcript; drop it too.
        if (deleted) await passages?.delete(id);
        return {'deleted': deleted};
      case 'passage-index':
        final search =
            passages ?? (throw StateError('Passage search is not available'));
        final id = bookId ?? playback.currentBookId;
        if (id is! String) throw StateError('No book loaded');
        if (search.indexing != null) {
          throw StateError('Indexing is already running');
        }
        _passageResult = null;
        unawaited(
          search
              .index(id)
              .then(
                (n) => _passageResult = {'bookId': id, 'passages': n},
                onError: (Object e) =>
                    _passageResult = {'bookId': id, 'error': '$e'},
              ),
        );
        return {'started': id};
      case 'passage-index-status':
        final id = bookId ?? playback.currentBookId;
        return {
          'running': passages?.indexing != null,
          'bookId': ?passages?.indexing,
          'last': _passageResult,
          if (passages != null && id is String)
            'state': (await passages!.state(id)).name,
        };
      case 'passage-index-cancel':
        passages?.cancel();
        return {'cancelled': true};
      case 'passage-index-delete':
        final search =
            passages ?? (throw StateError('Passage search is not available'));
        final id = bookId ?? playback.currentBookId;
        if (id is! String) throw StateError('No book loaded');
        return {'deleted': await search.delete(id)};
      case 'passage-search':
        final search =
            passages ?? (throw StateError('Passage search is not available'));
        final query = args['query'];
        if (query is! String || query.trim().isEmpty) {
          throw const FormatException('passage-search needs a query');
        }
        final limit = args['limit'];
        return [
          for (final hit in await search.search(
            query,
            bookId: bookId as String?,
            limit: limit is int && limit > 0 && limit <= 100 ? limit : 10,
          ))
            hit.toJson(),
        ];
      case 'transcript':
        final id = bookId ?? playback.currentBookId;
        if (id is! String) throw StateError('No book loaded');
        final query = (args['search'] as String?)?.trim().toLowerCase() ?? '';
        final row = await (library.db.select(
          library.db.transcripts,
        )..where((t) => t.bookId.equals(id))).getSingleOrNull();
        final cues = <TranscriptCue>[
          if (row != null)
            for (final c in jsonDecode(row.cuesJson) as List)
              ?TranscriptCue.fromJson(c),
        ];
        return {
          'source': row?.sourceUrl,
          'cues': [
            for (final c in cues)
              if (query.isEmpty || c.text.toLowerCase().contains(query))
                {
                  'startMs': c.start.inMilliseconds,
                  'endMs': c.end.inMilliseconds,
                  'text': c.text,
                },
          ],
        };
      case 'bookmarks':
        final id = bookId ?? playback.currentBookId;
        if (id is! String) throw StateError('No book loaded');
        return [
          for (final bookmark in await playback.bookmarks.forBook(id))
            {
              'id': bookmark.id,
              'title': bookmark.title,
              'positionMs': bookmark.bookPositionMs,
              'kind': bookmark.kind,
              'note': bookmark.note,
              'filePath': bookmark.filePath,
            },
        ];
      default:
        throw FormatException('Unknown command: $command');
    }
    return _status();
  }

  PodcastService get _podcasts =>
      podcasts ?? (throw StateError('Podcasts are not available'));

  Map<String, Object?> _stationJson(RadioStation station) => {
    'id': station.id,
    'name': station.name,
    'streamUrl': station.streamUrl,
    'homepage': station.homepage,
    'favorite': station.favorite,
    'lastPlayedAtMs': station.lastPlayedAtMs,
  };

  Future<List<Map<String, dynamic>>> _listBooks(
    Map<String, dynamic> args,
  ) async {
    final query = args['query'] ?? '';
    final filter = args['filter'] ?? 'all';
    final sort = args['sort'] ?? (filter == 'recent' ? 'lastPlayed' : 'recent');
    if (query is! String ||
        ![
          'all',
          'recent',
          'finished',
          'unfinished',
          'unread',
        ].contains(filter) ||
        ![
          'recent',
          'title',
          'author',
          'series',
          'duration',
          'lastPlayed',
        ].contains(sort)) {
      throw const FormatException('Invalid library query, filter or sort');
    }
    final books = (await library.allBooks())
        .where(
          (book) =>
              (filter != 'finished' || book.isFinished) &&
              (filter != 'unfinished' || !book.isFinished) &&
              (filter != 'unread' ||
                  (!book.isFinished && book.totalProgress == 0)) &&
              (filter != 'recent' || book.lastPlayedAtMs != null) &&
              (args['collection'] == null ||
                  book.collection == args['collection']) &&
              (args['series'] == null || book.series == args['series']) &&
              ('${book.title} ${book.author} ${book.series} ${book.collection}'
                  .toLowerCase()
                  .contains(query.toLowerCase())),
        )
        .toList();
    int compare(Book a, Book b) => switch (sort) {
      'title' => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      'author' => a.author.toLowerCase().compareTo(b.author.toLowerCase()),
      'series' =>
        a.series.toLowerCase() != b.series.toLowerCase()
            ? a.series.toLowerCase().compareTo(b.series.toLowerCase())
            : (a.seriesOrder ?? double.infinity).compareTo(
                b.seriesOrder ?? double.infinity,
              ),
      'duration' => b.totalDurationMs.compareTo(a.totalDurationMs),
      'lastPlayed' => (b.lastPlayedAtMs ?? 0).compareTo(a.lastPlayedAtMs ?? 0),
      _ => b.addedAtMs.compareTo(a.addedAtMs),
    };
    books.sort(compare);
    return [for (final book in books) book.toJson()];
  }

  String _bookId(Map<String, dynamic> args) {
    final id = args['bookId'] ?? playback.currentBookId;
    if (id is! String) {
      throw StateError('Supply a book ID or load a book first');
    }
    return id;
  }

  String _string(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value is! String || value.isEmpty) {
      throw FormatException('$key is required');
    }
    return value;
  }

  Map<String, Object> _settings(SettingsService s) => {
    'playbackSpeed': s.playbackSpeed,
    'desktopSpeedProcessing': s.desktopSpeedProcessing,
    'listeningJournalEnabled': s.listeningJournalEnabled,
    'volume': s.volume,
    'unmutedVolume': s.unmutedVolume,
    'skipSilence': s.skipSilence,
    'boostDb': s.boostDb,
    'equalizer': s.equalizer,
    'seekSeconds': s.seekSeconds,
    'smartRewindSeconds': s.smartRewindSeconds,
    'smartRewindAfterSeconds': s.smartRewindAfterSeconds,
    'autoBookmarkEnabled': s.autoBookmarkEnabled,
    'autoBookmarkIntervalSeconds': s.autoBookmarkInterval.inSeconds,
    'sleepTimerDefaultMinutes': s.sleepTimerDefault.inMinutes,
    'themeMode': s.themeMode,
    'libraryView': s.libraryView,
    'showWaveform': s.showWaveform,
    'resumeOnLaunch': s.resumeOnLaunch,
    'onboardingDone': s.onboardingDone,
  };

  void _setSetting(SettingsService s, Map<String, dynamic> args) {
    final key = _string(args, 'key');
    final value = args['value'];
    switch (key) {
      case 'playbackSpeed':
        s.playbackSpeed = _number(args, 'value', .5, 3);
      case 'desktopSpeedProcessing':
        if (value is! String) {
          throw const FormatException('Expected a processing mode');
        }
        s.desktopSpeedProcessing = value;
      case 'boostDb':
        s.boostDb = _number(args, 'value', 0, 12);
      case 'equalizer':
        if (!['off', 'speech', 'warm', 'bass-reduction'].contains(value)) {
          throw const FormatException('Invalid equalizer preset');
        }
        s.equalizer = value as String;
      case 'volume':
        s.volume = _number(args, 'value', 0, 1);
      case 'autoBookmarkIntervalSeconds':
        s.autoBookmarkInterval = Duration(
          seconds: _number(args, 'value', 1, 86400).toInt(),
        );
      case 'sleepTimerDefaultMinutes':
        s.sleepTimerDefault = Duration(
          minutes: _number(args, 'value', 0, 1440).toInt(),
        );
      case 'smartRewindSeconds':
        s.smartRewindSeconds = _number(args, 'value', 0, 60).toInt();
      case 'smartRewindAfterSeconds':
        s.smartRewindAfterSeconds = _number(args, 'value', 0, 86400).toInt();
      case 'seekSeconds':
        if (![10, 15, 30, 60].contains(value)) {
          throw const FormatException('seekSeconds must be 10, 15, 30, or 60');
        }
        s.seekSeconds = value as int;
      case 'libraryView':
        if (value is! String) {
          throw const FormatException('Expected a layout name');
        }
        s.libraryView = value;
      case 'themeMode':
        if (!['system', 'light', 'dark'].contains(value)) {
          throw const FormatException('Invalid themeMode');
        }
        s.themeMode = value as String;
      case 'showWaveform' ||
          'skipSilence' ||
          'autoBookmarkEnabled' ||
          'resumeOnLaunch' ||
          'onboardingDone':
        if (value is! bool) {
          throw const FormatException('Expected true or false');
        }
        switch (key) {
          case 'showWaveform':
            s.showWaveform = value;
          case 'skipSilence':
            s.skipSilence = value;
          case 'autoBookmarkEnabled':
            s.autoBookmarkEnabled = value;
          case 'resumeOnLaunch':
            s.resumeOnLaunch = value;
          case 'onboardingDone':
            s.onboardingDone = value;
        }
      default:
        throw FormatException('Unknown setting: $key');
    }
  }

  double _number(Map<String, dynamic> args, String key, num min, num max) {
    final value = args[key];
    if (value is! num || !value.isFinite || value < min || value > max) {
      throw FormatException('$key must be between $min and $max');
    }
    return value.toDouble();
  }

  Future<void> dispose() async {
    final server = _server;
    _server = null;
    _linkImport?.cancel();
    final pendingLink = _linkResult;
    await _requests?.cancel();
    await server?.close(force: true);
    if (pendingLink != null) {
      try {
        await pendingLink;
      } catch (_) {
        // The client receives the transfer error; cleanup is complete.
      }
    }
    await _commands;
    for (final batch in _batches.values) {
      if (await batch.directory.exists()) {
        await batch.directory.delete(recursive: true);
      }
    }
    _batches.clear();
    if (await descriptor.exists()) {
      try {
        final data = jsonDecode(await descriptor.readAsString());
        if (data is Map && data['token'] == _token) await descriptor.delete();
      } on FormatException {
        // Do not remove another instance's descriptor.
      }
    }
  }
}
