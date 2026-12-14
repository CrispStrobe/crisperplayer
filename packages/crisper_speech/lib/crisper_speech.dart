/// On-device transcription of audio files on Android and iOS.
library;

export 'src/speech_stub.dart' if (dart.library.ffi) 'src/speech.dart';
export 'src/models.dart';
