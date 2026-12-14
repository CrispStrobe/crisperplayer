/// On-device transcription and text embeddings on Android and iOS.
library;

export 'src/speech_stub.dart' if (dart.library.ffi) 'src/speech.dart';
export 'src/models.dart';
