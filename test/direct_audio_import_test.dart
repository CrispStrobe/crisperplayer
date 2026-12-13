import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/services/db/app_database.dart';
import 'package:crisperplayer/services/library_service.dart';
import 'package:crisperplayer/services/transfer/direct_audio_import.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'support/audio_fixture.dart';

/// Translate the fixture's HTTPS origin to a loopback server at the transport
/// boundary. The downloader still validates every public and redirected URL.
class _LoopbackClient extends http.BaseClient {
  final int port;
  final List<Uri> requests;
  final _client = IOClient();
  _LoopbackClient(this.port, this.requests);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request.url);
    final local = request.url.replace(
      scheme: 'http',
      host: '127.0.0.1',
      port: port,
    );
    final mapped =
        http.AbortableRequest(
            request.method,
            local,
            abortTrigger: (request as http.AbortableRequest).abortTrigger,
          )
          ..followRedirects = request.followRedirects
          ..headers.addAll(request.headers);
    return _client.send(mapped);
  }

  @override
  void close() => _client.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late HttpServer server;
  late Directory root, staging;
  late AppDatabase db;
  late LibraryService library;
  late List<int> wav;
  late List<Uri> requests;
  late Completer<void> releaseServer;
  const origin = 'https://audio.example';
  const signature = 'private-value-12345';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('crisper-direct-test-');
    staging = await Directory('${root.path}/stage').create();
    final fixture = await writeTestWav(
      File('${root.path}/fixture.wav'),
      seconds: 1,
    );
    wav = await fixture.readAsBytes();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    library = LibraryService(
      db,
      storageDirectory: () async => root,
      probeDuration: (_) async => const Duration(seconds: 1),
    );
    requests = [];
    releaseServer = Completer<void>();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final response = request.response;
      response.headers.contentType = ContentType.binary;
      try {
        switch (request.uri.pathSegments.first) {
          case 'redirect':
            response.statusCode = HttpStatus.temporaryRedirect;
            response.headers.set('location', '/audio/download');
          case 'loop':
            response.statusCode = HttpStatus.movedPermanently;
            response.headers.set('location', '/loop');
          case 'external':
            response.statusCode = HttpStatus.found;
            response.headers.set(
              'location',
              'https://elsewhere.example/audio?token=$signature',
            );
          case 'downgrade':
            response.statusCode = HttpStatus.found;
            response.headers.set('location', 'http://audio.example/audio');
          case 'html':
            response.headers.contentType = ContentType.html;
            response.write('<!doctype html><title>Sign in</title>');
          case 'fake':
            response.headers.contentType = ContentType('audio', 'mpeg');
            response.write('<html>this is really an error page</html>');
          case 'truncate':
            final socket = await response.detachSocket(writeHeaders: false);
            socket.write(
              'HTTP/1.1 200 OK\r\nContent-Length: 40000\r\nConnection: close\r\n\r\n',
            );
            socket.add(wav);
            await socket.flush();
            socket.destroy();
            return;
          case 'chunked':
            response.bufferOutput = false;
            response.add(wav);
          case 'slow':
            response.bufferOutput = false;
            response.headers.contentLength = wav.length;
            response.add(wav.sublist(0, 32));
            await response.flush();
            await releaseServer.future;
            response.add(wav.sublist(32));
          case 'error':
            response.statusCode = HttpStatus.forbidden;
            response.write('private URL: $signature');
          default:
            response.headers.contentLength = wav.length;
            response.headers.contentType = ContentType.binary;
            response.add(wav);
        }
        await response.close();
      } on IOException {
        // Cancellation and byte-limit tests close the downstream socket.
      } on StateError {
        // The downstream response may already be closed.
      }
    });
  });
  tearDown(() async {
    if (!releaseServer.isCompleted) releaseServer.complete();
    await server.close(force: true);
    await db.close();
    await root.delete(recursive: true);
  });
  DirectAudioImport job({
    int maxBytes = 1024 * 1024,
    Duration? timeout,
    bool crossOrigin = false,
  }) => DirectAudioImport(
    library,
    allowCrossOriginRedirects: crossOrigin,
    temporaryDirectory: staging,
    clientFactory: () => _LoopbackClient(server.port, requests),
    maxBytes: maxBytes,
    timeout: timeout ?? const Duration(seconds: 5),
  );
  final failsSafely = throwsA(
    isA<DirectAudioImportException>().having(
      (e) => e.toString(),
      'redacted message',
      isNot(contains(signature)),
    ),
  );

  test(
    'signed HTTPS WAV redirects into one offline book; URL stays transient',
    () async {
      final transfer = job();
      final sizes = <int>[];
      final id = await transfer.importUrl(
        '$origin/redirect/$signature?signature=$signature',
        title: 'An offline book',
        onProgress: (bytes, total) {
          sizes.add(bytes);
          expect(total, wav.length);
        },
        onImporting: () => expect(transfer.cancel(), isFalse),
      );
      expect(sizes.first, 0);
      expect(sizes.last, wav.length);
      expect(requests.map((u) => u.host), everyElement('audio.example'));
      expect(requests.last.query, isEmpty);
      expect((await db.getBook(id))!.title, 'An offline book');
      final path = (await db.tracksFor(id)).single.filePath;
      expect(await File(path).readAsBytes(), wav);
      expect(jsonEncode(await db.exportAllJson()), isNot(contains(signature)));
      expect(await staging.list().isEmpty, isTrue);
      expect(transfer.cancel(), isFalse);
    },
  );

  test('a finite chunked response imports without an invented total', () async {
    final totals = <int?>[];
    final id = await job().importUrl(
      '$origin/chunked',
      onProgress: (_, total) => totals.add(total),
    );
    expect(totals, isNotEmpty);
    expect(totals, everyElement(isNull));
    final track = (await db.tracksFor(id)).single;
    expect(await File(track.filePath).readAsBytes(), wav);
    expect(await staging.list().isEmpty, isTrue);
  });

  test(
    'a stalled response times out and removes its staging directory',
    () async {
      final transfer = job(timeout: const Duration(milliseconds: 500));
      await expectLater(
        transfer.importUrl('$origin/slow?token=$signature'),
        throwsA(
          isA<DirectAudioImportException>().having(
            (e) => e.message,
            'message',
            contains('timed out'),
          ),
        ),
      );
      expect(await db.allBooks, isEmpty);
      expect(await staging.list().isEmpty, isTrue);
    },
  );

  test(
    'invalid input does not connect; redirects cannot leave HTTPS origin',
    () async {
      for (final url in [
        'http://audio.example/book.wav',
        'https://name:$signature@audio.example/book.wav',
        '$origin/audio#fragment',
        'file:///audio.wav',
      ]) {
        await expectLater(job().importUrl(url), failsSafely);
      }
      expect(requests, isEmpty);
      for (final path in ['external', 'downgrade', 'loop']) {
        await expectLater(
          job().importUrl('$origin/$path?token=$signature'),
          failsSafely,
        );
      }
      expect(
        requests.where((u) => u.host != 'audio.example' || u.scheme != 'https'),
        isEmpty,
      );
      expect(requests.where((u) => u.path == '/loop'), hasLength(6));
      expect(await db.allBooks, isEmpty);
      expect(await staging.list().isEmpty, isTrue);
    },
  );

  test('podcast mode follows HTTPS redirects to another host only', () async {
    final id = await job(
      crossOrigin: true,
    ).importUrl('$origin/external?token=$signature');
    expect(id, isNotNull);
    expect(requests.last.host, 'elsewhere.example');
    expect(requests.last.scheme, 'https');
    await expectLater(
      job(crossOrigin: true).importUrl('$origin/downgrade'),
      failsSafely,
    );
    expect(requests.where((u) => u.scheme != 'https'), isEmpty);
  });

  test(
    'declared and chunked byte limits, short bodies, web pages and HTTP failures leave no book',
    () async {
      for (final path in ['audio', 'chunked']) {
        await expectLater(
          job(maxBytes: 512).importUrl('$origin/$path'),
          failsSafely,
        );
      }
      for (final path in ['truncate', 'html', 'fake/claimed.mp3', 'error']) {
        await expectLater(
          job().importUrl('$origin/$path?token=$signature'),
          failsSafely,
        );
      }
      expect(await db.allBooks, isEmpty);
      expect(await staging.list().isEmpty, isTrue);
    },
  );

  test(
    'cancelling a stalled transfer interrupts the socket and cleans partial audio',
    () async {
      final downloading = Completer<void>();
      final transfer = job();
      final result = transfer.importUrl(
        '$origin/slow?token=$signature',
        onProgress: (received, _) {
          if (received > 0 && !downloading.isCompleted) downloading.complete();
        },
      );
      final completion = expectLater(
        result,
        throwsA(
          isA<DirectAudioImportException>().having(
            (e) => e.message,
            'message',
            contains('cancelled'),
          ),
        ),
      );
      await downloading.future.timeout(const Duration(seconds: 3));
      expect(transfer.cancel(), isTrue);
      await completion.timeout(const Duration(seconds: 3));
      expect(transfer.canCancel, isFalse);
      expect(await db.allBooks, isEmpty);
      expect(await staging.list().isEmpty, isTrue);
    },
  );
}
