// Builds assets/radio/stations.tsv.gz, the bundled offline station catalogue,
// from the Radio Browser directory. Its station data is public domain
// ("Data license: public domain"). Only the *address* of each station's own
// logo is kept (HTTPS only); no logo images or broadcast content are bundled.
//
//   dart run tool/build_radio_catalogue.dart [--limit 30000] [--input FILE]
//
// --input reads a saved /json/stations/search response instead of fetching.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

const _server = 'https://all.api.radio-browser.info';
const _output = 'assets/radio/stations.tsv.gz';

/// Column order of each data row; the loader checks this header.
const columns = [
  'uuid',
  'name',
  'url',
  'homepage',
  'tags',
  'countrycode',
  'language',
  'codec',
  'bitrate',
  'hls',
  'favicon',
];

Future<void> main(List<String> args) async {
  var limit = 30000;
  String? input;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--limit':
        limit = int.parse(args[++i]);
      case '--input':
        input = args[++i];
      default:
        stderr.writeln('Unknown argument ${args[i]}');
        exitCode = 64;
        return;
    }
  }
  final String body;
  if (input != null) {
    body = await File(input).readAsString();
  } else {
    final url = Uri.parse('$_server/json/stations/search').replace(
      queryParameters: {
        'hidebroken': 'true',
        'order': 'clickcount',
        'reverse': 'true',
        'limit': '$limit',
      },
    );
    stderr.writeln('Fetching $url');
    final response = await http.get(
      url,
      headers: {'User-Agent': 'CrisperPlayer-catalogue-build'},
    );
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }
    body = utf8.decode(response.bodyBytes);
  }
  final stations = (jsonDecode(body) as List).cast<Map<String, dynamic>>();
  stations.sort(
    (a, b) => ((b['clickcount'] as num?) ?? 0).compareTo(
      (a['clickcount'] as num?) ?? 0,
    ),
  );
  String clean(Object? value) =>
      '${value ?? ''}'.replaceAll(RegExp(r'\s+'), ' ').trim();
  final seen = <String>{};
  final rows = <String>[];
  for (final s in stations) {
    if (rows.length >= limit) break;
    if (s['lastcheckok'] != 1) continue;
    final uuid = clean(s['stationuuid']);
    final name = clean(s['name']);
    final url = clean(
      (s['url_resolved'] as String?)?.isNotEmpty == true
          ? s['url_resolved']
          : s['url'],
    );
    final parsed = Uri.tryParse(url);
    if (uuid.isEmpty ||
        name.isEmpty ||
        parsed == null ||
        !{'http', 'https'}.contains(parsed.scheme) ||
        parsed.host.isEmpty ||
        parsed.userInfo.isNotEmpty ||
        !seen.add(uuid)) {
      continue;
    }
    rows.add(
      [
        uuid,
        name,
        url,
        clean(s['homepage']),
        clean(s['tags']).split(',').map((t) => t.trim()).take(8).join(','),
        clean(s['countrycode']).toUpperCase(),
        clean(s['language']),
        clean(s['codec']),
        clean(s['bitrate']),
        s['hls'] == 1 ? '1' : '',
        _logo(clean(s['favicon'])),
      ].join('\t'),
    );
  }
  final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
  final text = StringBuffer()
    ..writeln('#source\tRadio Browser (radio-browser.info)')
    ..writeln('#license\tpublic domain station data')
    ..writeln('#snapshot\t$today')
    ..writeln('#columns\t${columns.join('\t')}');
  for (final row in rows) {
    text.writeln(row);
  }
  final file = File(_output);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(
    GZipCodec(level: 9).encode(utf8.encode(text.toString())),
  );
  stderr.writeln(
    'Wrote ${rows.length} stations (${await file.length() ~/ 1024} KiB) '
    'to $_output, snapshot $today',
  );
}

/// A station's own logo address, kept only when it is a plain HTTPS URL.
String _logo(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      value.length > 300) {
    return '';
  }
  return value;
}
