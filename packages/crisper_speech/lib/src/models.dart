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

class SpeechException implements Exception {
  final String message;
  final bool cancelled;
  const SpeechException(this.message, {this.cancelled = false});

  @override
  String toString() => message;
}

/// A Whisper model that can be downloaded: MIT-licensed weights, converted by
/// the whisper.cpp project.
class SpeechModel {
  final String file;
  final String title;
  final String hint;
  final int bytes;
  final String sha256;
  const SpeechModel(this.file, this.title, this.hint, this.bytes, this.sha256);

  /// Pinned to one revision, so that the checksum stays right.
  Uri get url => Uri.parse(
    'https://huggingface.co/ggerganov/whisper.cpp/resolve/'
    '5359861c739e955e79d9a303bcbc70fb988958b1/$file',
  );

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
