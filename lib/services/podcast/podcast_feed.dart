import 'package:xml/xml.dart';

import 'podcast_extras.dart';

/// One audio episode from a publisher's RSS feed.
class FeedEpisode {
  /// Identity within this feed: the GUID when present, otherwise the
  /// enclosure locator. Callers scope it to the subscription.
  final String key;
  final String title;
  final Uri enclosure;
  final String mimeType;
  final int? lengthBytes;
  final DateTime? published;
  final Duration? duration;
  final String description;

  /// Podcasting 2.0 `podcast:chapters` (JSON chapters), if linked.
  final Uri? chapters;

  /// The best timed `podcast:transcript` (WebVTT, SRT or JSON), if linked.
  final Uri? transcript;
  final String transcriptType;
  final String transcriptLanguage;

  const FeedEpisode({
    required this.key,
    required this.title,
    required this.enclosure,
    this.mimeType = '',
    this.lengthBytes,
    this.published,
    this.duration,
    this.description = '',
    this.chapters,
    this.transcript,
    this.transcriptType = '',
    this.transcriptLanguage = '',
  });
}

class FeedChannel {
  final String title;
  final String author;
  final String description;
  final Uri? link;
  final Uri? image;

  /// The content license the publisher declares with Podcasting 2.0
  /// `<podcast:license>` ("cc-by-4.0", "CC BY 4.0"), or empty. Absent does
  /// not mean the show cannot be listened to; it means no reuse license.
  final String license;
  final Uri? licenseUrl;

  /// Episodes in feed order. Malformed items are skipped, never fatal.
  final List<FeedEpisode> episodes;
  final int skippedItems;

  const FeedChannel({
    required this.title,
    this.author = '',
    this.description = '',
    this.link,
    this.image,
    this.license = '',
    this.licenseUrl,
    this.episodes = const [],
    this.skippedItems = 0,
  });
}

class PodcastFeedException implements Exception {
  final String message;
  const PodcastFeedException(this.message);
  @override
  String toString() => message;
}

/// RSS 2.0 parsing with the iTunes namespace fields publishers commonly use.
/// Only `<enclosure>` audio is accepted; video and non-HTTP(S) items are
/// skipped. Repeated keys within one feed keep the first item.
abstract final class PodcastFeed {
  static const _itunes = 'http://www.itunes.com/dtds/podcast-1.0.dtd';
  static const _podcast = 'https://podcastindex.org/namespace/1.0';

  static FeedChannel parse(String text, {Uri? base}) {
    final XmlDocument document;
    try {
      document = XmlDocument.parse(text);
    } on XmlException catch (error) {
      throw PodcastFeedException('The feed is not valid XML: ${error.message}');
    }
    final rss = document.rootElement;
    if (rss.name.local != 'rss') {
      throw const PodcastFeedException('This is not an RSS podcast feed');
    }
    final channel = rss.getElement('channel');
    if (channel == null) {
      throw const PodcastFeedException('The feed has no channel');
    }
    final episodes = <FeedEpisode>[];
    final keys = <String>{};
    var skipped = 0;
    for (final item in channel.findElements('item')) {
      final episode = _episode(item, base);
      if (episode == null || !keys.add(episode.key)) {
        skipped++;
        continue;
      }
      episodes.add(episode);
    }
    final title = _text(channel, 'title');
    return FeedChannel(
      title: title.isEmpty ? (base?.host ?? 'Podcast') : title,
      author: _first([
        _text(channel, 'author', namespace: _itunes),
        _text(channel, 'managingEditor'),
      ]),
      description: _first([
        _text(channel, 'summary', namespace: _itunes),
        _text(channel, 'description'),
      ]),
      link: _http(_text(channel, 'link'), base),
      image: _http(
        channel.getElement('image', namespace: _itunes)?.getAttribute('href') ??
            channel.getElement('image')?.getElement('url')?.innerText ??
            '',
        base,
      ),
      license: _text(channel, 'license', namespace: _podcast),
      licenseUrl: _http(
        channel
                .getElement('license', namespace: _podcast)
                ?.getAttribute('url') ??
            '',
        base,
      ),
      episodes: episodes,
      skippedItems: skipped,
    );
  }

  static FeedEpisode? _episode(XmlElement item, Uri? base) {
    final enclosure = item.getElement('enclosure');
    if (enclosure == null) return null;
    final url = _http(enclosure.getAttribute('url') ?? '', base);
    if (url == null) return null;
    final type = (enclosure.getAttribute('type') ?? '').trim().toLowerCase();
    // Declared audio is accepted; generic types (octet-stream, empty) need an
    // audio file extension; any other declared type (video) is skipped.
    final generic = type.isEmpty || type == 'application/octet-stream';
    if (!type.startsWith('audio/') && !(generic && _audioPath(url))) {
      return null;
    }
    final guid = _text(item, 'guid');
    final title = _first([
      _text(item, 'title'),
      _text(item, 'title', namespace: _itunes),
    ]);
    final length = int.tryParse(enclosure.getAttribute('length') ?? '');
    final chapters = item.getElement('chapters', namespace: _podcast);
    // Timed formats only, in order of preference; captions before others.
    XmlElement? transcript;
    var rank = PodcastExtras.transcriptTypes.length;
    for (final t in item.findElements('transcript', namespace: _podcast)) {
      final type = (t.getAttribute('type') ?? '').trim().toLowerCase();
      final r = PodcastExtras.transcriptTypes.indexOf(type);
      if (r < 0 || _http(t.getAttribute('url') ?? '', base) == null) continue;
      if (r < rank) {
        rank = r;
        transcript = t;
      }
    }
    return FeedEpisode(
      key: guid.isNotEmpty ? 'guid:$guid' : 'url:$url',
      title: title.isEmpty ? url.pathSegments.lastOrNull ?? 'Episode' : title,
      enclosure: url,
      mimeType: type,
      lengthBytes: length != null && length > 0 ? length : null,
      published: parseRfc822(_text(item, 'pubDate')),
      duration: parseDuration(_text(item, 'duration', namespace: _itunes)),
      description: _first([
        _text(item, 'summary', namespace: _itunes),
        _text(item, 'description'),
      ]),
      chapters: chapters == null
          ? null
          : _http(chapters.getAttribute('url') ?? '', base),
      transcript: transcript == null
          ? null
          : _http(transcript.getAttribute('url') ?? '', base),
      transcriptType:
          transcript?.getAttribute('type')?.trim().toLowerCase() ?? '',
      transcriptLanguage: transcript?.getAttribute('language')?.trim() ?? '',
    );
  }

  static const _audioExtensions = {
    'mp3',
    'm4a',
    'm4b',
    'aac',
    'ogg',
    'oga',
    'opus',
    'flac',
    'wav',
  };

  static bool _audioPath(Uri url) {
    final last = url.pathSegments.lastOrNull ?? '';
    final dot = last.lastIndexOf('.');
    return dot >= 0 &&
        _audioExtensions.contains(last.substring(dot + 1).toLowerCase());
  }

  static Uri? _http(String value, Uri? base) {
    final parsed = Uri.tryParse(value.trim());
    if (parsed == null || value.trim().isEmpty) return null;
    final url = parsed.hasScheme ? parsed : base?.resolveUri(parsed);
    if (url == null ||
        (url.scheme != 'http' && url.scheme != 'https') ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty) {
      return null;
    }
    return url.removeFragment();
  }

  static String _text(XmlElement parent, String name, {String? namespace}) =>
      (parent.getElement(name, namespace: namespace)?.innerText ?? '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();

  static String _first(List<String> values) =>
      values.firstWhere((v) => v.isNotEmpty, orElse: () => '');

  /// `HH:MM:SS`, `MM:SS` or plain seconds, as iTunes `<duration>` allows.
  static Duration? parseDuration(String value) {
    if (value.isEmpty) return null;
    final parts = value.split(':');
    if (parts.length > 3) return null;
    var seconds = 0;
    for (final part in parts) {
      final n = int.tryParse(part.trim().split('.').first);
      if (n == null || n < 0) return null;
      seconds = seconds * 60 + n;
    }
    return seconds > 0 ? Duration(seconds: seconds) : null;
  }

  static const _months = {
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  /// RFC 822 dates as used by RSS (`Tue, 10 Jun 2003 04:00:00 GMT`).
  static DateTime? parseRfc822(String value) {
    final match = RegExp(
      r'(\d{1,2})\s+([A-Za-z]{3})[A-Za-z]*\s+(\d{2,4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([+-]\d{4}|[A-Za-z]+)?',
    ).firstMatch(value);
    if (match == null) return DateTime.tryParse(value)?.toUtc();
    final month = _months[match.group(2)!.toLowerCase()];
    if (month == null) return null;
    var year = int.parse(match.group(3)!);
    if (year < 100) year += year < 70 ? 2000 : 1900;
    final utc = DateTime.utc(
      year,
      month,
      int.parse(match.group(1)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.parse(match.group(6) ?? '0'),
    );
    final zone = match.group(7) ?? 'GMT';
    final offset = RegExp(r'^([+-])(\d{2})(\d{2})$').firstMatch(zone);
    if (offset == null) return utc;
    final minutes =
        int.parse(offset.group(2)!) * 60 + int.parse(offset.group(3)!);
    return utc.subtract(
      Duration(minutes: offset.group(1) == '+' ? minutes : -minutes),
    );
  }
}
