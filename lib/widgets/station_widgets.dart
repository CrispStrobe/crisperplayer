import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/providers.dart';
import '../services/db/app_database.dart';
import '../services/radio/radio_directory.dart';

/// A saved station seen through the same lens as a directory result, so
/// badges and details look the same everywhere.
DirectoryStation stationView(RadioStation s) => DirectoryStation(
  uuid: s.directoryUuid,
  name: s.name,
  streamUrl: Uri.parse(s.streamUrl),
  homepage: s.homepage,
  tags: [
    for (final t in s.tags.split(','))
      if (t.trim().isNotEmpty) t.trim(),
  ],
  countryCode: s.countryCode,
  language: s.language,
  codec: s.codec,
  bitrate: s.bitrate,
  hls: s.hls,
  logoUrl: s.logoUrl,
);

/// The flag emoji for an ISO 3166 alpha-2 code, or empty.
String countryFlag(String code) {
  final c = code.toUpperCase();
  if (!RegExp(r'^[A-Z]{2}$').hasMatch(c)) return '';
  return String.fromCharCodes(c.codeUnits.map((u) => u - 0x41 + 0x1F1E6));
}

String _codec(DirectoryStation s) {
  final c = s.codec.trim().toUpperCase();
  return c == 'UNKNOWN' ? '' : c;
}

/// "High", "Standard" or "Low" for a bitrate, or empty when unknown. AAC and
/// Opus sound good at lower rates than MP3.
String qualityLabel(DirectoryStation s) {
  if (s.bitrate <= 0) return '';
  final efficient = {'AAC', 'AAC+', 'OPUS', 'OGG'}.contains(_codec(s));
  final r = efficient ? s.bitrate * 1.5 : s.bitrate.toDouble();
  if (_codec(s) == 'FLAC' || r >= 256) return 'High';
  if (r >= 128) return 'Standard';
  return 'Low';
}

/// The station's logo when the listener allows logos, otherwise (or when it
/// fails) a stable colored initial.
class StationAvatar extends ConsumerWidget {
  final DirectoryStation station;
  final double radius;
  const StationAvatar({super.key, required this.station, this.radius = 20});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = station.name.trim();
    final letter = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final hue = (name.hashCode % 360).abs().toDouble();
    final initial = CircleAvatar(
      radius: radius,
      backgroundColor: HSLColor.fromAHSL(1, hue, 0.45, 0.42).toColor(),
      foregroundColor: Colors.white,
      child: Text(letter),
    );
    final logos = ref.watch(stationLogosProvider);
    if (!logos || station.logoUrl.isEmpty) return initial;
    return SizedBox.square(
      dimension: radius * 2,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius / 2),
        child: Image.network(
          station.logoUrl,
          fit: BoxFit.contain,
          cacheWidth: (radius * 4).round(),
          errorBuilder: (_, _, _) => initial,
          frameBuilder: (_, child, frame, sync) =>
              frame == null && !sync ? initial : child,
        ),
      ),
    );
  }
}

/// Compact badges: connection, format, bitrate/quality, HLS.
class StationBadges extends StatelessWidget {
  final DirectoryStation station;
  const StationBadges({super.key, required this.station});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final https = station.streamUrl.scheme == 'https';
    final quality = qualityLabel(station);
    Widget badge(IconData icon, String text, String tip, {Color? color}) =>
        Tooltip(
          message: tip,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              border: Border.all(color: (color ?? cs.outline).withAlpha(140)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: color ?? cs.onSurfaceVariant),
                if (text.isNotEmpty) ...[
                  const SizedBox(width: 3),
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 11,
                      color: color ?? cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
    return Wrap(
      spacing: 4,
      runSpacing: 2,
      children: [
        if (countryFlag(station.countryCode).isNotEmpty)
          Tooltip(
            message: 'Country: ${station.countryCode}',
            child: Text(
              '${countryFlag(station.countryCode)} ${station.countryCode}',
              style: const TextStyle(fontSize: 11),
            ),
          ),
        badge(
          https ? Icons.lock : Icons.lock_open,
          https ? '' : 'HTTP',
          https ? 'Encrypted connection (HTTPS)' : 'Not encrypted (HTTP)',
          color: https ? null : cs.error,
        ),
        if (_codec(station).isNotEmpty)
          badge(Icons.audio_file_outlined, _codec(station), 'Audio format'),
        if (station.bitrate > 0)
          badge(
            quality == 'High'
                ? Icons.high_quality
                : quality == 'Low'
                ? Icons.signal_cellular_alt_1_bar
                : Icons.signal_cellular_alt_2_bar,
            '${station.bitrate}k',
            '$quality quality · ${station.bitrate} kbps',
          ),
        if (station.hls) badge(Icons.stream, 'HLS', 'Adaptive stream (HLS)'),
      ],
    );
  }
}

/// Everything known about a station, with play and save actions.
Future<void> showStationDetails(
  BuildContext context, {
  required DirectoryStation station,
  VoidCallback? onPlay,
  VoidCallback? onSave,
  bool saved = false,
  String source = '',
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => _StationDetails(
    station: station,
    onPlay: onPlay,
    onSave: onSave,
    saved: saved,
    source: source,
  ),
);

class _StationDetails extends StatelessWidget {
  final DirectoryStation station;
  final VoidCallback? onPlay;
  final VoidCallback? onSave;
  final bool saved;
  final String source;
  const _StationDetails({
    required this.station,
    this.onPlay,
    this.onSave,
    required this.saved,
    required this.source,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final https = station.streamUrl.scheme == 'https';
    final quality = qualityLabel(station);
    final homepage = Uri.tryParse(station.homepage);
    Widget row(IconData icon, String label, String value) => value.isEmpty
        ? const SizedBox.shrink()
        : ListTile(
            dense: true,
            leading: Icon(icon),
            title: Text(label),
            subtitle: Text(value),
          );
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Row(
            children: [
              StationAvatar(station: station, radius: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Text(station.name, style: theme.textTheme.titleLarge),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (onPlay != null)
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Play'),
                  onPressed: () {
                    Navigator.pop(context);
                    onPlay!();
                  },
                ),
              const SizedBox(width: 8),
              if (saved)
                const Chip(
                  avatar: Icon(Icons.check_circle, size: 18),
                  label: Text('In your stations'),
                )
              else if (onSave != null)
                OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add to your stations'),
                  onPressed: () {
                    Navigator.pop(context);
                    onSave!();
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          row(
            https ? Icons.lock : Icons.lock_open,
            'Connection',
            https
                ? 'Encrypted (HTTPS)'
                : 'Not encrypted (HTTP): others on the network can see which '
                      'station you listen to',
          ),
          row(
            Icons.audio_file_outlined,
            'Format',
            [
              _codec(station),
              if (station.hls) 'HLS adaptive stream',
            ].where((x) => x.isNotEmpty).join(' · '),
          ),
          row(
            Icons.high_quality,
            'Quality',
            station.bitrate > 0 ? '$quality · ${station.bitrate} kbps' : '',
          ),
          row(
            Icons.place_outlined,
            'Country',
            station.countryCode.isEmpty
                ? ''
                : '${countryFlag(station.countryCode)} ${station.countryCode}',
          ),
          row(Icons.translate, 'Language', station.languages.join(', ')),
          row(Icons.sell_outlined, 'Genres', station.tags.join(', ')),
          ListTile(
            dense: true,
            leading: const Icon(Icons.link),
            title: const Text('Stream'),
            subtitle: Text(station.streamUrl.toString()),
            trailing: IconButton(
              tooltip: 'Copy stream link',
              icon: const Icon(Icons.copy),
              onPressed: () => Clipboard.setData(
                ClipboardData(text: station.streamUrl.toString()),
              ),
            ),
          ),
          if (homepage != null && homepage.hasScheme)
            ListTile(
              dense: true,
              leading: const Icon(Icons.home_outlined),
              title: const Text('Website'),
              subtitle: Text(station.homepage),
              trailing: const Icon(Icons.open_in_new),
              onTap: () =>
                  launchUrl(homepage, mode: LaunchMode.externalApplication),
            ),
          if (source.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(source, style: theme.textTheme.bodySmall),
            ),
        ],
      ),
    );
  }
}
