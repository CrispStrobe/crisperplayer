import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:crisper_audio/crisper_audio.dart';
import 'package:crisperplayer/services/audio/native_audio_backend.dart';
import 'package:crisperplayer/services/server/stream_proxy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState, PlayerState;

import 'support/audio_fixture.dart';

void main() {
  final library = Platform.environment['CRISPER_AUDIO_LIBRARY_PATH'];
  if (Platform.environment['CRISPER_REQUIRE_NATIVE_AUDIO'] == '1' &&
      library == null) {
    throw StateError('Native CI requires CRISPER_AUDIO_LIBRARY_PATH');
  }
  final skip = library == null
      ? 'Requires the controlled native audio library'
      : false;
  late Directory directory;
  setUp(() {
    directory = Directory.systemTemp.createTempSync('crisper-backend-test-');
  });
  tearDown(() => directory.deleteSync(recursive: true));

  test(
    'real native source events are ordered and completion retains play intent',
    () async {
      final first = await writeTestWav(
        File('${directory.path}/first.wav'),
        seconds: 1,
      );
      final second = await writeTestWav(
        File('${directory.path}/second.wav'),
        seconds: 2,
      );
      final player = NativeAudioPlayer(
        libraryPath: library,
        testOutput: true,
        bufferFrames: 1024,
      );
      final backend = NativeAudioBackend(player: player);
      addTearDown(backend.dispose);
      final events = <String>[];
      final errors = <Object>[];
      final states = <PlayerState>[];
      var ready = false;
      var newSourceObservedWhileReady = false;
      final subscriptions = [
        backend.states.listen((state) {
          states.add(state);
          ready = state.processingState == ProcessingState.ready;
          events.add(
            'state:${state.processingState.name}:${backend.currentIndex}',
          );
        }, onError: errors.add),
        backend.indices.listen((index) => events.add('index:$index')),
        backend.durations.listen(
          (duration) => events.add('duration:${duration!.inMicroseconds}'),
        ),
        backend.positions.listen((position) {
          events.add(
            'position:${backend.currentIndex}:${position.inMicroseconds}',
          );
          if (backend.currentIndex == 1 && position == Duration.zero) {
            newSourceObservedWhileReady |= ready;
          }
        }),
      ];
      addTearDown(() async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      });
      await backend.load(
        [first.path, second.path],
        index: 0,
        position: Duration.zero,
      );
      await backend.play();
      var presented = 0;
      for (
        var i = 0;
        i < 200 && player.state != NativeAudioState.completed;
        i++
      ) {
        presented += await player.pump(511);
      }
      expect(presented, 16000 + 32000);
      expect(backend.currentIndex, 1);
      expect(backend.duration, const Duration(seconds: 2));
      expect(backend.position, const Duration(seconds: 2));
      expect(states.last.processingState, ProcessingState.completed);
      expect(states.last.playing, isTrue);
      expect(backend.playing, isTrue);
      expect(
        newSourceObservedWhileReady,
        isFalse,
        reason:
            'The coordinator must leave ready before seeing a new source position',
      );
      final previousEnd = events.indexOf('position:0:1000000');
      final loading = events.indexOf('state:loading:0', previousEnd);
      final nextIndex = events.indexOf('index:1');
      final nextDuration = events.indexOf('duration:2000000');
      final nextPosition = events.indexOf('position:1:0');
      final nextReady = events.indexOf('state:ready:1');
      expect(previousEnd, greaterThanOrEqualTo(0));
      expect(loading, greaterThan(previousEnd));
      expect(nextIndex, greaterThan(loading));
      expect(nextDuration, greaterThan(nextIndex));
      expect(nextPosition, greaterThan(nextDuration));
      expect(nextReady, greaterThan(nextPosition));
      expect(errors, isEmpty);
      await backend.pause();
      expect(states.last.playing, isFalse);
    },
    skip: skip,
  );

  test(
    'adapter suppresses superseded transport, preserving real failures',
    () async {
      final file = await writeTestWav(
        File('${directory.path}/source.wav'),
        seconds: 1,
      );
      final player = NativeAudioPlayer(libraryPath: library, testOutput: true);
      final backend = NativeAudioBackend(player: player);
      addTearDown(backend.dispose);
      final errors = <Object>[];
      final subscription = backend.states.listen((_) {}, onError: errors.add);
      addTearDown(subscription.cancel);
      final obsolete = backend.load(
        [file.path],
        index: 0,
        position: Duration.zero,
      );
      final current = backend.load(
        [file.path],
        index: 0,
        position: const Duration(milliseconds: 250),
      );
      await Future.wait([obsolete, current]);
      expect(backend.position, const Duration(milliseconds: 250));
      expect(errors, isEmpty);
      await expectLater(
        backend.load(
          ['${directory.path}/missing.wav'],
          index: 0,
          position: Duration.zero,
        ),
        throwsA(isA<NativeAudioError>()),
      );
      expect(errors, hasLength(1));
      expect(backend.playing, isFalse);
      await expectLater(backend.play(), throwsA(isA<NativeAudioError>()));
      expect(errors, hasLength(1));
    },
    skip: skip,
  );

  test(
    'a streamed book plays and seeks through the loopback relay, with the '
    'server credentials only on the relayed requests; a stall is resumed',
    () async {
      final wav = await writeTestWav(
        File('${directory.path}/remote.wav'),
        seconds: 600,
      );
      final bytes = wav.readAsBytesSync();
      final auth = <String?>[];
      var served = 0, requests = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((r) async {
        requests++;
        auth.add(r.headers.value('authorization'));
        final m = RegExp(
          r'bytes=(\d+)-(\d*)',
        ).firstMatch(r.headers.value('range') ?? '')!;
        final from = int.parse(m[1]!);
        final to = m[2]!.isEmpty
            ? bytes.length - 1
            : int.parse(m[2]!).clamp(0, bytes.length - 1);
        r.response
          ..statusCode = 206
          ..headers.set('content-range', 'bytes $from-$to/${bytes.length}')
          ..contentLength = to - from + 1;
        if (requests == 3) {
          // Half the answer, then silence: the relay's idle timeout ends it.
          r.response.add(bytes.sublist(from, from + (to - from) ~/ 2));
          await r.response.flush();
          await Future<void>.delayed(const Duration(seconds: 3));
          return;
        }
        served += to - from + 1;
        r.response.add(bytes.sublist(from, to + 1));
        await r.response.close();
      });
      StreamProxy.instance.idleTimeout = const Duration(milliseconds: 500);
      addTearDown(
        () => StreamProxy.instance.idleTimeout = const Duration(seconds: 20),
      );
      final url = await StreamProxy.instance.register(
        Uri.parse('http://127.0.0.1:${server.port}/book/remote.wav'),
        {'Authorization': 'Basic c2VjcmV0'},
        name: 'remote.wav',
      );
      final player = NativeAudioPlayer(libraryPath: library, testOutput: true);
      final backend = NativeAudioBackend(player: player);
      addTearDown(backend.dispose);
      expect(backend.supportsRemoteStreams, isTrue);
      await backend.load(
        [url.toString()],
        index: 0,
        position: const Duration(seconds: 500),
      );
      expect(backend.duration, const Duration(seconds: 600));
      expect(backend.position, const Duration(seconds: 500));
      await backend.play();
      var presented = 0;
      // Through the stall (request 3) and on: two seconds of real decoding.
      for (var i = 0; i < 400 && presented < 32000; i++) {
        presented += await player.pump(800);
      }
      expect(presented, greaterThanOrEqualTo(32000));
      expect(
        backend.position,
        greaterThanOrEqualTo(const Duration(seconds: 502)),
      );
      await backend.seek(const Duration(seconds: 10), index: 0);
      expect(backend.position, const Duration(seconds: 10));
      await backend.pause();
      // A seek fetches only what is near it, never the whole recording.
      expect(served, lessThan(bytes.length ~/ 5));
      expect(requests, greaterThanOrEqualTo(3));
      expect(auth.toSet(), {'Basic c2VjcmV0'});
      expect(url.host, '127.0.0.1');
      expect(url.toString(), isNot(contains('c2VjcmV0')));
    },
    skip: skip,
  );

  test('a radio station plays through the relay with its titles; it has no '
      'duration, cannot seek, and completes when it goes off air', () async {
    final audio = File(
      'packages/crisper_audio/test/fixtures/stereo_lc.aac',
    ).readAsBytesSync();
    const interval = 8000;
    final asked = <String?>[];
    final offAir = Completer<void>();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((r) async {
      asked.add(r.headers.value('icy-metadata'));
      r.response.headers
        ..set('content-type', 'audio/aac')
        ..set('icy-metaint', '$interval');
      for (var i = 0; i + interval <= audio.length; i += interval) {
        r.response.add(audio.sublist(i, i + interval));
        final text = utf8.encode("StreamTitle='Title ${i ~/ interval}';");
        r.response.add([2, ...text, ...List.filled(32 - text.length, 0)]);
      }
      await r.response.flush();
      await offAir.future;
      await r.response.close();
    });
    final url = await StreamProxy.instance.register(
      Uri.parse('http://127.0.0.1:${server.port}/live.aac'),
      const {},
      name: 'live.aac',
    );
    final player = NativeAudioPlayer(libraryPath: library, testOutput: true);
    final backend = NativeAudioBackend(player: player);
    addTearDown(backend.dispose);
    expect(backend.supportsLiveStreams, isTrue);
    final titles = <String?>[];
    final states = <ProcessingState>[];
    final a = backend.liveTitles.listen(titles.add);
    final b = backend.states.listen((s) => states.add(s.processingState));
    addTearDown(a.cancel);
    addTearDown(b.cancel);
    await backend.loadLive(url);
    expect(backend.duration, isNull);
    await backend.play();
    var presented = 0;
    for (var i = 0; i < 400 && presented < 60000; i++) {
      presented += await player.pump(800);
    }
    expect(presented, greaterThanOrEqualTo(60000));
    expect(backend.position, greaterThan(const Duration(seconds: 1)));
    expect(asked, ['1']);
    expect(titles.first, 'Title 0');
    // Refused without disturbing playback.
    await expectLater(backend.seek(Duration.zero), throwsUnsupportedError);
    // Quiet, but still on air: waiting, not finished.
    for (var i = 0; i < 100; i++) {
      await player.pump(800);
    }
    expect(states.last, ProcessingState.buffering);
    offAir.complete();
    for (var i = 0; i < 200 && !states.contains(ProcessingState.completed);) {
      await player.pump(800);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      i++;
    }
    expect(states, contains(ProcessingState.completed));
  }, skip: skip);

  for (final file in ['stereo.opus', 'stereo_vorbis.ogg']) {
    test('an Ogg station ($file) is kept: it plays, and plays again from '
        'a second in', () async {
      final audio = File(
        'packages/crisper_audio/test/fixtures/$file',
      ).readAsBytesSync();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((r) async {
        r.response.headers.set('content-type', 'application/ogg');
        // The file once, then silence on air: an endless station.
        r.response.add(audio);
        await r.response.flush();
        await Future<void>.delayed(const Duration(seconds: 30));
        await r.response.close();
      });
      final url = Uri.parse('http://127.0.0.1:${server.port}/live.ogg');
      final player = NativeAudioPlayer(libraryPath: library, testOutput: true);
      final backend = NativeAudioBackend(player: player);
      addTearDown(backend.dispose);
      Future<int> play(int frames) async {
        await backend.play();
        var presented = 0;
        for (var i = 0; i < 400 && presented < frames; i++) {
          presented += await player.pump(800);
        }
        return presented;
      }

      await backend.loadLive(url);
      expect(backend.recording, isNotNull);
      final rate = file.endsWith('.opus') ? 48000 : 44100;
      expect(await play(rate * 2), greaterThanOrEqualTo(rate * 2));
      // Back to one second in: the relay starts with the stream's headers.
      await backend.stop();
      await backend.loadLiveAt(url, const Duration(seconds: 1));
      // Listening starts with the kept piece that holds that second.
      final from = backend.liveHeard!;
      expect(from.inMilliseconds, closeTo(1000, 600));
      expect(await play(rate), greaterThanOrEqualTo(rate));
      expect(
        (backend.liveHeard! - from).inMilliseconds,
        greaterThanOrEqualTo(990),
      );
    }, skip: skip);
  }

  for (final file in ['stereo_pcm16.flac', 'stereo_pcm16.oga']) {
    test('a FLAC station ($file) plays through the relay, not kept', () async {
      final audio = File(
        'packages/crisper_audio/test/fixtures/$file',
      ).readAsBytesSync();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((r) async {
        r.response.headers.set(
          'content-type',
          file.endsWith('.oga') ? 'audio/ogg' : 'audio/flac',
        );
        r.response.add(audio);
        await r.response.flush();
        await Future<void>.delayed(const Duration(seconds: 30));
        await r.response.close();
      });
      final player = NativeAudioPlayer(libraryPath: library, testOutput: true);
      final backend = NativeAudioBackend(player: player);
      addTearDown(backend.dispose);
      await backend.loadLive(
        Uri.parse('http://127.0.0.1:${server.port}/live.flac'),
      );
      expect(backend.recording, isNull);
      await backend.play();
      var presented = 0;
      for (var i = 0; i < 400 && presented < 88200; i++) {
        presented += await player.pump(800);
      }
      expect(presented, greaterThanOrEqualTo(88200));
    }, skip: skip);
  }

  test('stopping a station ends the download behind the relay', () async {
    final audio = File(
      'packages/crisper_audio/test/fixtures/stereo_lc.aac',
    ).readAsBytesSync();
    final dropped = Completer<void>();
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((socket) {
      unawaited(socket.done.then((_) {}, onError: (Object _) {}));
      socket.listen(
        (_) {},
        onError: (Object _) {},
        onDone: () {
          if (!dropped.isCompleted) dropped.complete();
        },
      );
      socket.add(
        ascii.encode('HTTP/1.0 200 OK\r\ncontent-type: audio/aac\r\n\r\n'),
      );
      final timer = Timer.periodic(const Duration(milliseconds: 20), (t) {
        if (dropped.isCompleted) return t.cancel();
        socket.add(audio);
      });
      addTearDown(timer.cancel);
    });
    final url = await StreamProxy.instance.register(
      Uri.parse('http://127.0.0.1:${server.port}/live.aac'),
      const {},
      name: 'live.aac',
    );
    final player = NativeAudioPlayer(libraryPath: library, testOutput: true);
    final backend = NativeAudioBackend(player: player);
    addTearDown(backend.dispose);
    await backend.loadLive(url);
    await backend.play();
    await player.pump(800);
    expect(dropped.isCompleted, isFalse);
    await backend.stop();
    // A pause keeps receiving, so that play can continue; closing ends it.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(dropped.isCompleted, isFalse);
    backend.endRecording();
    await dropped.future.timeout(const Duration(seconds: 5));
  }, skip: skip);

  test('remote URLs are relayed; files and loopback URLs are not', () async {
    expect(await NativeAudioBackend.playable('/books/a.m4b'), '/books/a.m4b');
    const local = 'http://127.0.0.1:9/x/a.m4b';
    expect(await NativeAudioBackend.playable(local), local);
    final relayed = Uri.parse(
      await NativeAudioBackend.playable(
        'https://abs.example.org/api/items/1/file/2?token=not-in-the-url',
      ),
    );
    expect(relayed.scheme, 'http');
    expect(relayed.host, '127.0.0.1');
    expect(relayed.toString(), isNot(contains('not-in-the-url')));
  });

  test(
    'initialization failure is replayed to a later coordinator subscriber',
    () async {
      final player = NativeAudioPlayer(
        libraryPath: '${directory.path}/missing-native-library',
      );
      // Library open can fail inside the player constructor, before the adapter
      // and PlaybackService have had a chance to attach stream listeners.
      final backend = NativeAudioBackend(player: player);
      addTearDown(backend.dispose);
      final errors = <Object>[];
      final states = <PlayerState>[];
      final subscription = backend.states.listen(
        states.add,
        onError: errors.add,
      );
      addTearDown(subscription.cancel);
      await Future<void>.delayed(Duration.zero);
      expect(states.last.processingState, ProcessingState.idle);
      expect(states.last.playing, isFalse);
      expect(errors, hasLength(1));
      expect(errors.single, isA<NativeAudioError>());
      await expectLater(backend.play(), throwsA(isA<NativeAudioError>()));
      expect(errors, hasLength(1));
    },
  );
}
