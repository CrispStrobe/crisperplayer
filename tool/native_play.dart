// Plays a file, URL or radio station through the native Windows/Linux audio
// backend, without Flutter: for trying real servers and real output devices.
//
//   dart run tool/native_play.dart [--live] [--start SECONDS]
//       [--seconds N] [--seek SECONDS] FILE_OR_URL...
//
// Set CRISPER_AUDIO_LIBRARY_PATH to the native library. Remote URLs go through
// the app's loopback relay. Prints one JSON line per source; exits 1 if any
// failed. `dart compile exe --target-os linux` makes a standalone binary.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crisper_audio/crisper_audio.dart';
import 'package:crisperplayer/services/server/stream_proxy.dart';

Future<void> main(List<String> args) async {
  var live = false;
  var start = 0, seconds = 5;
  int? seek;
  final sources = <String>[];
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--live':
        live = true;
      case '--start':
        start = int.parse(args[++i]);
      case '--seconds':
        seconds = int.parse(args[++i]);
      case '--seek':
        seek = int.parse(args[++i]);
      default:
        sources.add(args[i]);
    }
  }
  if (sources.isEmpty) {
    stderr.writeln(
      'usage: native_play [--live] [--start S] [--seconds N] [--seek S] '
      'FILE_OR_URL...',
    );
    exit(64);
  }
  var failed = false;
  for (final source in sources) {
    final result = await _play(source, live, start, seconds, seek);
    failed |= result['error'] != null;
    stdout.writeln(jsonEncode(result));
  }
  exit(failed ? 1 : 0);
}

Future<Map<String, Object?>> _play(
  String source,
  bool live,
  int start,
  int seconds,
  int? seek,
) async {
  final player = NativeAudioPlayer();
  final errors = <Object>[];
  final titles = <String>{};
  final subscriptions = [
    player.errors.listen(errors.add, onError: errors.add),
    player.snapshots.listen((s) {
      if (s.title != null) titles.add(s.title!);
    }, onError: errors.add),
  ];
  final clock = Stopwatch()..start();
  final result = <String, Object?>{'source': source};
  try {
    final uri = Uri.tryParse(source);
    var target = source;
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      target = (await StreamProxy.instance.register(
        uri,
        const {},
        name: 'audio',
        live: live,
      )).toString();
    }
    if (live) {
      await player.loadLive(Uri.parse(target));
    } else {
      await player.load([target], position: Duration(seconds: start));
    }
    result['openMs'] = clock.elapsedMilliseconds;
    await player.play();
    await Future<void>.delayed(Duration(seconds: seconds));
    if (seek != null) {
      clock.reset();
      await player.seek(Duration(seconds: seek));
      result['seekMs'] = clock.elapsedMilliseconds;
      await Future<void>.delayed(Duration(seconds: seconds));
    }
    final s = player.snapshot;
    result.addAll({
      'format': s.format,
      'rate': s.sampleRate,
      'channels': s.channels,
      'state': s.state.name,
      'position': s.position.inMilliseconds / 1000,
      'duration': s.duration.inMilliseconds / 1000,
      if (live) 'titles': titles.toList(),
    });
    if (errors.isNotEmpty) result['error'] = '${errors.first}';
  } catch (error) {
    result['error'] = '$error';
  }
  for (final s in subscriptions) {
    await s.cancel();
  }
  await player.dispose();
  return result;
}
