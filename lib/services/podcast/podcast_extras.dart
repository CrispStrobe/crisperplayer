import 'dart:convert';

/// One chapter from a Podcasting 2.0 JSON chapters file.
class EpisodeChapter {
  final Duration start;
  final String title;
  const EpisodeChapter(this.start, this.title);
}

/// One timed line of a transcript.
class TranscriptCue {
  final Duration start;
  final Duration end;
  final String text;
  final String speaker;
  const TranscriptCue(this.start, this.end, this.text, {this.speaker = ''});

  List<Object> toJson() => [
    start.inMilliseconds,
    end.inMilliseconds,
    speaker,
    text,
  ];

  static TranscriptCue? fromJson(Object? value) {
    if (value is! List || value.length != 4) return null;
    final [s, e, speaker, text] = value;
    if (s is! int || e is! int || speaker is! String || text is! String) {
      return null;
    }
    return TranscriptCue(
      Duration(milliseconds: s),
      Duration(milliseconds: e),
      text,
      speaker: speaker,
    );
  }
}

/// Parsers for the auxiliary files a feed may link with `podcast:chapters`
/// and `podcast:transcript`. They never throw on content: anything that
/// cannot be read yields an empty list, and the episode stays playable.
abstract final class PodcastExtras {
  /// Transcript formats with timing, best first. Plain text and HTML carry
  /// no timing and are not used.
  static const transcriptTypes = [
    'text/vtt',
    'application/x-subrip',
    'application/srt',
    'application/json',
  ];

  /// Chapters with a start time and a title, in order. Entries marked
  /// `"toc": false` are not part of the table of contents and are skipped.
  static List<EpisodeChapter> parseChapters(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return const [];
    }
    final list = json is Map ? json['chapters'] : null;
    if (list is! List) return const [];
    final out = <EpisodeChapter>[];
    for (final c in list) {
      if (c is! Map || c['toc'] == false) continue;
      final start = c['startTime'];
      final title = c['title'];
      if (start is! num || start < 0 || title is! String) continue;
      final t = title.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (t.isEmpty) continue;
      out.add(
        EpisodeChapter(Duration(milliseconds: (start * 1000).round()), t),
      );
    }
    out.sort((a, b) => a.start.compareTo(b.start));
    // Two chapters at the same moment: keep the first.
    final seen = <Duration>{};
    return [
      for (final c in out)
        if (seen.add(c.start)) c,
    ];
  }

  /// Parses a transcript of [type] (one of [transcriptTypes]).
  static List<TranscriptCue> parseTranscript(String text, String type) {
    final t = type.toLowerCase();
    final cues = t == 'application/json'
        ? _json(text)
        : _cues(text.replaceAll('\r\n', '\n').replaceAll('\r', '\n'));
    return _merge(cues);
  }

  static final _timing = RegExp(
    r'((?:\d+:)?\d{1,2}:\d{2}[.,]\d{1,3})\s*-->\s*((?:\d+:)?\d{1,2}:\d{2}[.,]\d{1,3})',
  );

  static Duration? _time(String value) {
    final parts = value.replaceAll(',', '.').split(':');
    final seconds = double.tryParse(parts.last);
    if (seconds == null) return null;
    var total = seconds;
    var unit = 60;
    for (final p in parts.reversed.skip(1)) {
      final n = int.tryParse(p);
      if (n == null) return null;
      total += n * unit;
      unit *= 60;
    }
    return Duration(milliseconds: (total * 1000).round());
  }

  /// WebVTT and SRT share the timing line; everything up to the next blank
  /// line is the cue text. `<v Speaker>` voice tags give the speaker.
  static List<TranscriptCue> _cues(String text) {
    final out = <TranscriptCue>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final m = _timing.firstMatch(lines[i]);
      if (m == null) continue;
      final start = _time(m[1]!);
      final end = _time(m[2]!);
      final body = <String>[];
      while (i + 1 < lines.length && lines[i + 1].trim().isNotEmpty) {
        body.add(lines[++i].trim());
      }
      if (start == null || end == null || body.isEmpty) continue;
      var joined = body.join(' ');
      var speaker = '';
      final voice = RegExp(r'^<v(?:\.[^ >]*)?\s+([^>]+)>').firstMatch(joined);
      if (voice != null) speaker = voice[1]!.trim();
      joined = joined
          .replaceAll(RegExp(r'<[^>]*>'), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      // "Speaker: text" is a common SRT convention.
      final colon = RegExp(
        r'^([A-Z][\w .\-]{0,30}):\s+(.+)$',
      ).firstMatch(joined);
      if (speaker.isEmpty && colon != null) {
        speaker = colon[1]!;
        joined = colon[2]!;
      }
      if (joined.isEmpty) continue;
      out.add(TranscriptCue(start, end, _entities(joined), speaker: speaker));
    }
    return out;
  }

  static String _entities(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&nbsp;', ' ');

  /// The Podcasting 2.0 JSON transcript: `{"segments": [{"startTime",
  /// "endTime", "body", "speaker"}]}`, often one word per segment.
  static List<TranscriptCue> _json(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return const [];
    }
    final segments = json is Map ? json['segments'] : null;
    if (segments is! List) return const [];
    final out = <TranscriptCue>[];
    for (final s in segments) {
      if (s is! Map) continue;
      final start = s['startTime'];
      final end = s['endTime'];
      final body = s['body'];
      if (start is! num || end is! num || body is! String) continue;
      final t = body.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (t.isEmpty) continue;
      out.add(
        TranscriptCue(
          Duration(milliseconds: (start * 1000).round()),
          Duration(milliseconds: (end * 1000).round()),
          t,
          speaker: s['speaker'] is String
              ? (s['speaker'] as String).trim()
              : '',
        ),
      );
    }
    return out;
  }

  /// Joins word-level pieces into readable lines: same speaker, no long
  /// pause, until a sentence ends or the line grows long.
  static List<TranscriptCue> _merge(List<TranscriptCue> cues) {
    cues.sort((a, b) => a.start.compareTo(b.start));
    final out = <TranscriptCue>[];
    for (final c in cues) {
      final last = out.isEmpty ? null : out.last;
      final joinable =
          last != null &&
          last.speaker == c.speaker &&
          c.start - last.end < const Duration(milliseconds: 1500) &&
          last.text.length < 160 &&
          !RegExp(r'[.!?…]["”’)]?$').hasMatch(last.text) &&
          (c.text.length < 25 || last.text.length < 25);
      if (joinable) {
        out[out.length - 1] = TranscriptCue(
          last.start,
          c.end > last.end ? c.end : last.end,
          '${last.text} ${c.text}',
          speaker: last.speaker,
        );
      } else {
        out.add(c);
      }
    }
    return out;
  }

  /// The cue playing at [position], or -1.
  static int cueAt(List<TranscriptCue> cues, Duration position) {
    var lo = 0;
    var hi = cues.length - 1;
    var found = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (cues[mid].start <= position) {
        found = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return found;
  }
}
