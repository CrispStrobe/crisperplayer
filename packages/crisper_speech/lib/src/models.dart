import 'dart:typed_data';

/// A running transcription.
abstract interface class SpeechRun {
  /// CrispASR's `-oj` JSON. Throws [SpeechException] when it failed or was
  /// cancelled.
  Future<String> get result;

  /// How much of the file is done.
  Duration get progress;

  /// Stops within about a second; [result] then throws.
  void cancel();
}

/// Texts being turned into vectors, in their order.
abstract interface class EmbedRun {
  /// Throws [SpeechException] when it failed or was cancelled.
  Future<List<Float32List>> get result;

  /// How many texts are done.
  int get done;
  void cancel();
}

class SpeechException implements Exception {
  final String message;
  final bool cancelled;
  const SpeechException(this.message, {this.cancelled = false});

  @override
  String toString() => message;
}

/// A model that can be downloaded.
class SpeechModel {
  final String file;
  final String title;
  final String hint;
  final int bytes;
  final String sha256;

  /// Pinned to one revision, so that the checksum stays right.
  final String source;
  const SpeechModel(
    this.file,
    this.title,
    this.hint,
    this.bytes,
    this.sha256, {
    this.source = _whisper,
  });

  static const _whisper =
      'ggerganov/whisper.cpp/resolve/5359861c739e955e79d9a303bcbc70fb988958b1';

  Uri get url => Uri.parse('https://huggingface.co/$source/$file');

  /// For search by meaning.
  static const embedding = [
    SpeechModel(
      'multilingual-e5-small-q8_0.gguf',
      'All languages',
      'Also finds passages in another language than the question · MIT',
      131624960,
      '0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8',
      source:
          'cstr/multilingual-e5-small-GGUF/resolve/'
          '178420da727e544c2689e89b6648b205ad176eda',
    ),
    SpeechModel(
      'all-MiniLM-L6-v2-q8_0.gguf',
      'English only',
      'Small and fast · Apache 2.0',
      24701376,
      'bd3daf5b22531e68a696705d98b48079fedf534435dfdad16d250402a5b34a1f',
      source:
          'cstr/all-MiniLM-L6-v2-GGUF/resolve/'
          'f0673ed53d37dfda08c0407b257440450d816980',
    ),
  ];

  /// Whisper models: OpenAI's weights (MIT), converted by whisper.cpp.
  static const all = [
    SpeechModel(
      'ggml-base-q8_0.bin',
      'Standard',
      'Good accuracy for most recordings',
      81768585,
      'c577b9a86e7e048a0b7eada054f4dd79a56bbfa911fbdacf900ac5b567cbb7d9',
    ),
    SpeechModel(
      'ggml-tiny-q5_1.bin',
      'Small',
      'Fastest, with more mistakes',
      32152673,
      '818710568da3ca15689e31a743197b520007872ff9576237bda97bd1b469c3d7',
    ),
    SpeechModel(
      'ggml-small-q5_1.bin',
      'Accurate',
      'Fewest mistakes, several times slower',
      190085487,
      'ae85e4a935d7a567bd102fe55afc16bb595bdb618e11b2fc7591bc08120411bb',
    ),
  ];
}
