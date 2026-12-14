/// Stable, secret-free identity of a track that is streamed from a saved
/// server connection: `crisper-remote://<connection id>/<server path>`.
///
/// It is stored where a downloaded track keeps its file path, so progress,
/// bookmarks, chapters and coverage refer to it the same way. It never
/// contains credentials or a playable URL; the short-lived authorized URL is
/// resolved from it at play time and is never stored.
class StreamLocator {
  static const scheme = 'crisper-remote';

  final String connectionId;
  final String path;

  const StreamLocator(this.connectionId, this.path);

  static bool isLocator(String value) => value.startsWith('$scheme://');

  static StreamLocator? tryParse(String value) {
    if (!isLocator(value)) return null;
    final rest = value.substring(scheme.length + 3);
    final slash = rest.indexOf('/');
    if (slash <= 0) return null;
    final connectionId = Uri.decodeComponent(rest.substring(0, slash));
    final path = Uri.decodeFull(rest.substring(slash));
    if (!RegExp(r'^[A-Za-z0-9-]{1,64}$').hasMatch(connectionId) ||
        path.contains('..') ||
        path.contains('\n')) {
      return null;
    }
    return StreamLocator(connectionId, path);
  }

  /// Removes credentials that a resolved stream URL may carry (Subsonic
  /// salted tokens, Audiobookshelf and Plex tokens, API keys) from text that could
  /// reach the screen, logs or diagnostics, such as a player error.
  static String redact(String text) => text.replaceAllMapped(
    RegExp(
      r'([?&](?:token|apiKey|api_key|X-Plex-Token|t|s|p|u)=)[^&\s"\x27)]+',
    ),
    (m) => '${m[1]}…',
  );

  @override
  String toString() =>
      '$scheme://${Uri.encodeComponent(connectionId)}${Uri.encodeFull(path.startsWith('/') ? path : '/$path')}';
}

/// A track a server can stream: its server path, a display name and, when
/// the server knows it, its duration.
typedef StreamTrack = ({String path, String name, Duration? duration});
