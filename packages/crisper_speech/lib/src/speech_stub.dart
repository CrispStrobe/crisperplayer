import 'models.dart';

/// Not available here.
abstract final class CrisperSpeech {
  static Future<bool> prepare({String? libraryPath}) async => false;
  static bool get available => false;
  static SpeechRun start({
    required String model,
    required String audio,
    String language = 'auto',
  }) => throw UnsupportedError('Transcription is not available here');
  static Future<void> excludeFromBackup(String path) async {}
}
