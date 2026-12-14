import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';

import 'models.dart';

final class _Job extends Struct {
  @Int32()
  external int cancel;
  @Int32()
  external int progressMs;
}

typedef _TranscribeC =
    Pointer<Utf8> Function(
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Int32,
      Pointer<_Job>,
    );
typedef _Transcribe =
    Pointer<Utf8> Function(
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      int,
      Pointer<_Job>,
    );
typedef _FreeC = Void Function(Pointer<Void>);
typedef _Free = void Function(Pointer<Void>);
typedef _EmbedC =
    Pointer<Float> Function(
      Pointer<Utf8>,
      Pointer<Pointer<Utf8>>,
      Int32,
      Int32,
      Pointer<_Job>,
      Pointer<Int32>,
      Pointer<Pointer<Utf8>>,
    );
typedef _Embed =
    Pointer<Float> Function(
      Pointer<Utf8>,
      Pointer<Pointer<Utf8>>,
      int,
      int,
      Pointer<_Job>,
      Pointer<Int32>,
      Pointer<Pointer<Utf8>>,
    );

/// Where the C functions are: transcribe, free, embed.
typedef _Functions = (int, int, int);

/// The speech recognizer built into the Android and iOS apps.
abstract final class CrisperSpeech {
  static const _channel = MethodChannel('crisper_speech');
  static _Functions? _functions;

  /// Looks for the native code; call once before anything else.
  static Future<bool> prepare({String? libraryPath}) async {
    if (_functions != null) return true;
    try {
      if (Platform.isIOS) {
        final at = await _channel.invokeListMethod<int>('functions');
        if (at != null) _functions = (at[0], at[1], at[2]);
      } else if (Platform.isAndroid || libraryPath != null) {
        // Missing on 32-bit phones.
        final library = DynamicLibrary.open(
          libraryPath ?? 'libcrisper_speech.so',
        );
        _functions = (
          library
              .lookup<NativeFunction<_TranscribeC>>('crisper_speech_transcribe')
              .address,
          library.lookup<NativeFunction<_FreeC>>('crisper_speech_free').address,
          library.lookup<NativeFunction<_EmbedC>>('crisper_embed').address,
        );
      }
    } on Object {
      return false;
    }
    return _functions != null;
  }

  static bool get available => _functions != null;

  /// Transcribes [audio], a file the system can decode. [language] is `auto`
  /// or an ISO 639-1 code.
  static SpeechRun start({
    required String model,
    required String audio,
    String language = 'auto',
  }) {
    final functions = _functions;
    if (functions == null) {
      throw UnsupportedError('Transcription is not available here');
    }
    final job = calloc<_Job>();
    return _Run(
      job,
      _transcribe(functions, model, audio, language, _threads, job.address),
    );
  }

  // Phones have a few fast cores; the slow ones would only hold them up.
  static int get _threads => (Platform.numberOfProcessors ~/ 2).clamp(1, 4);

  /// Turns [texts] into vectors of length 1 with a text-embedding [model].
  static EmbedRun embed({required String model, required List<String> texts}) {
    final functions = _functions;
    if (functions == null) {
      throw UnsupportedError('Search by meaning is not available here');
    }
    final job = calloc<_Job>();
    return _EmbedRun(
      job,
      _embed(functions, model, texts, _threads, job.address),
    );
  }

  /// Keeps a downloaded model out of the iCloud backup.
  static Future<void> excludeFromBackup(String path) async {
    if (Platform.isIOS) await _channel.invokeMethod('excludeFromBackup', path);
  }
}

// Top level, so that the isolate receives these values and nothing else.
Future<String> _transcribe(
  _Functions functions,
  String model,
  String audio,
  String language,
  int threads,
  int job,
) => Isolate.run(() {
  final transcribe = Pointer<NativeFunction<_TranscribeC>>.fromAddress(
    functions.$1,
  ).asFunction<_Transcribe>();
  final free = Pointer<NativeFunction<_FreeC>>.fromAddress(
    functions.$2,
  ).asFunction<_Free>();
  return using((arena) {
    final text = transcribe(
      model.toNativeUtf8(allocator: arena),
      audio.toNativeUtf8(allocator: arena),
      language.toNativeUtf8(allocator: arena),
      threads,
      Pointer.fromAddress(job),
    );
    if (text == nullptr) return '{"error":"Not enough memory"}';
    try {
      // A model can emit a cut-off character.
      final bytes = text.cast<Uint8>().asTypedList(text.length);
      return utf8.decode(bytes, allowMalformed: true);
    } finally {
      free(text.cast());
    }
  });
}, debugName: 'transcription');

final class _Run implements SpeechRun {
  _Run(Pointer<_Job> job, Future<String> text) : _job = job {
    result = text
        .then((text) {
          final answer = jsonDecode(text) as Map;
          if (answer['cancelled'] == true) {
            throw const SpeechException('Cancelled', cancelled: true);
          }
          if (answer['error'] case final String error) {
            throw SpeechException(error);
          }
          return text;
        })
        .whenComplete(() {
          _progress = progress;
          _job = null;
          calloc.free(job);
        });
  }

  Pointer<_Job>? _job;
  Duration _progress = Duration.zero;

  @override
  late final Future<String> result;

  @override
  Duration get progress => switch (_job) {
    final job? => Duration(milliseconds: job.ref.progressMs),
    null => _progress,
  };

  @override
  void cancel() => _job?.ref.cancel = 1;
}

Future<List<Float32List>> _embed(
  _Functions functions,
  String model,
  List<String> texts,
  int threads,
  int job,
) => Isolate.run(() {
  final embed = Pointer<NativeFunction<_EmbedC>>.fromAddress(
    functions.$3,
  ).asFunction<_Embed>();
  final free = Pointer<NativeFunction<_FreeC>>.fromAddress(
    functions.$2,
  ).asFunction<_Free>();
  return using((arena) {
    final lines = arena<Pointer<Utf8>>(texts.length + 1);
    for (final (i, text) in texts.indexed) {
      lines[i] = text.toNativeUtf8(allocator: arena);
    }
    final width = arena<Int32>();
    final error = arena<Pointer<Utf8>>();
    final vectors = embed(
      model.toNativeUtf8(allocator: arena),
      lines,
      texts.length,
      threads,
      Pointer.fromAddress(job),
      width,
      error,
    );
    if (vectors == nullptr) {
      final why = error.value;
      final message = why == nullptr ? 'Not enough memory' : why.toDartString();
      if (why != nullptr) free(why.cast());
      throw SpeechException(message, cancelled: message == 'Cancelled');
    }
    try {
      return [
        for (var i = 0; i < texts.length; i++)
          Float32List.fromList(
            (vectors + i * width.value).asTypedList(width.value),
          ),
      ];
    } finally {
      free(vectors.cast());
    }
  });
}, debugName: 'embedding');

final class _EmbedRun implements EmbedRun {
  _EmbedRun(Pointer<_Job> job, Future<List<Float32List>> vectors) : _job = job {
    result = vectors.whenComplete(() {
      _done = done;
      _job = null;
      calloc.free(job);
    });
  }

  Pointer<_Job>? _job;
  int _done = 0;

  @override
  late final Future<List<Float32List>> result;

  @override
  int get done => _job?.ref.progressMs ?? _done;

  @override
  void cancel() => _job?.ref.cancel = 1;
}
