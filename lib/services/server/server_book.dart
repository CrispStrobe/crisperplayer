import 'dart:io';

import 'package:crisp_storage/crisp_storage.dart' show RemoteEntry;

import 'stream_locator.dart';

/// What a media server knows about one book or album, applied after its
/// tracks are downloaded. Chapters are in book time, in server order.
class ServerBook {
  final String title;
  final String author;
  final List<({Duration start, Duration end, String title})> chapters;

  /// Import as a music album (track navigation) instead of an audiobook.
  final bool music;

  const ServerBook({
    required this.title,
    required this.author,
    this.chapters = const [],
    this.music = false,
  });
}

/// A media server this app speaks directly (rather than through the shared
/// storage package), browsed as folders and downloaded file by file.
abstract interface class AppServerClient {
  Future<List<RemoteEntry>> browse(String path);
  Future<List<RemoteEntry>> tracks(String path);
  Future<ServerBook> book(String path);
  Future<void> download(
    String path,
    File output, {
    void Function(int)? onBytes,
    int limit,
  });
  void close();

  /// The playable tracks of a book/album in order, with server durations.
  Future<List<StreamTrack>> streamTracks(String path);

  /// A short-lived, authorized URL for one track from [streamTracks]. It may
  /// carry a token, so it is handed to the player and never stored or shown.
  Future<Uri> streamUrl(String trackPath);
}
