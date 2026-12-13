import 'package:flutter/foundation.dart';

/// What the progress-sync panel and the CLI need from a server's progress
/// exchange (Plex, Audiobookshelf). Each is an opt-in three-way merge per
/// connection; concurrent changes are held as conflicts for a choice.
abstract interface class ProgressSync implements Listenable {
  Set<String> get enabled;
  Set<String> get conflicts;
  Map<String, String> get issues;
  Future<void> init();
  Future<void> setEnabled(String connectionId, bool enabled);
  Future<Map<String, Object?>> synchronize({String? bookId, String? choice});
}
