import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:go_router/go_router.dart';
import '../providers/providers.dart';
import '../services/audio/playback_service.dart';
import '../services/audio/speed_processing.dart';
import '../services/db/app_database.dart';
import '../services/settings_service.dart';
import '../utils/platform_utils.dart';
import '../services/transcription/passage_search_service.dart';
import '../services/transcription/transcription_service.dart';
import '../widgets/about_app_dialog.dart';
import '../widgets/embedder_setup_dialog.dart';
import '../widgets/phone_model_setup.dart';
import '../widgets/transcriber_setup_dialog.dart';
import '../widgets/credential_storage_sheet.dart';
import '../widgets/listening_journal_view.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final db = ref.watch(appDatabaseProvider);
    final supportsSkipSilence = ref.watch(playbackProvider).supportsSkipSilence;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Playback',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            title: const Text('Default speed'),
            subtitle: Text('${settings.playbackSpeed.toStringAsFixed(2)}x'),
            trailing: SizedBox(
              width: 160,
              child: Slider(
                value: settings.playbackSpeed,
                min: 0.5,
                max: 3.0,
                divisions: 10,
                label: '${settings.playbackSpeed}x',
                onChanged: (v) {
                  settings.playbackSpeed = v;
                },
              ),
            ),
          ),
          ListTile(
            title: const Text('Voice boost'),
            subtitle: const Text('Available on Android'),
            trailing: SizedBox(
              width: 160,
              child: Slider(
                value: settings.boostDb,
                min: 0,
                max: 12,
                divisions: 12,
                label: '${settings.boostDb.toStringAsFixed(0)} dB',
                onChanged: isAndroid ? (v) => settings.boostDb = v : null,
              ),
            ),
          ),
          ListTile(
            title: const Text('Equalizer'),
            subtitle: const Text('Available on Android'),
            trailing: DropdownButton<String>(
              value: settings.equalizer,
              items: const [
                DropdownMenuItem(value: 'off', child: Text('Off')),
                DropdownMenuItem(
                  value: 'speech',
                  child: Text('Speech clarity'),
                ),
                DropdownMenuItem(value: 'warm', child: Text('Warm')),
                DropdownMenuItem(
                  value: 'bass-reduction',
                  child: Text('Reduce bass'),
                ),
              ],
              onChanged: isAndroid
                  ? (v) {
                      if (v != null) settings.equalizer = v;
                    }
                  : null,
            ),
          ),
          if (ref.watch(playbackProvider).audioEffectsError != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(ref.watch(playbackProvider).audioEffectsError!),
            ),
          SwitchListTile(
            key: const ValueKey('settings-skip-silence'),
            title: const Text('Skip silence'),
            subtitle: supportsSkipSilence
                ? null
                : Text(
                    SpeedProcessing.supportsAndroidChoice()
                        ? 'Available with Sonic. Your saved preference is kept.'
                        : 'Available on Android',
                  ),
            value: supportsSkipSilence && settings.skipSilence,
            onChanged: supportsSkipSilence
                ? (v) {
                    settings.skipSilence = v;
                  }
                : null,
          ),
          ListTile(
            title: const Text('Seek interval'),
            subtitle: Text('${settings.seekSeconds}s'),
            trailing: DropdownButton<int>(
              value: settings.seekSeconds,
              items: const [
                DropdownMenuItem(value: 10, child: Text('10s')),
                DropdownMenuItem(value: 15, child: Text('15s')),
                DropdownMenuItem(value: 30, child: Text('30s')),
                DropdownMenuItem(value: 60, child: Text('60s')),
              ],
              onChanged: (v) {
                if (v != null) {
                  settings.seekSeconds = v;
                }
              },
            ),
          ),
          ListTile(
            title: const Text('Smart rewind amount'),
            subtitle: const Text('Rewind when resuming after a longer pause'),
            trailing: DropdownButton<int>(
              value: settings.smartRewindSeconds,
              items: [
                for (final n in {
                  0,
                  3,
                  5,
                  10,
                  15,
                  30,
                  60,
                  settings.smartRewindSeconds,
                }.toList()..sort())
                  DropdownMenuItem(
                    value: n,
                    child: Text(n == 0 ? 'Off' : '${n}s'),
                  ),
              ],
              onChanged: (v) {
                if (v != null) settings.smartRewindSeconds = v;
              },
            ),
          ),
          ListTile(
            title: const Text('Rewind after a pause longer than'),
            trailing: DropdownButton<int>(
              value: settings.smartRewindAfterSeconds,
              items: [
                for (final n in {
                  0,
                  30,
                  60,
                  120,
                  300,
                  600,
                  settings.smartRewindAfterSeconds,
                }.toList()..sort())
                  DropdownMenuItem(value: n, child: Text('${n}s')),
              ],
              onChanged: (v) {
                if (v != null) settings.smartRewindAfterSeconds = v;
              },
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Bookmarks & history',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ListeningJournalRecordingControl(
            playback: ref.watch(playbackProvider),
            settings: settings,
          ),
          ListTile(
            leading: const Icon(Icons.event_note_outlined),
            title: const Text('Open listening journal'),
            subtitle: const Text('Browse dated playback, stops, and jumps'),
            trailing: const Icon(Icons.chevron_right, size: 16),
            onTap: () => context.push('/history'),
          ),
          ListTile(
            key: const Key('settings-read-aloud'),
            leading: const Icon(Icons.record_voice_over),
            title: const Text('Read aloud'),
            subtitle: const Text(
              'EPUB, PDF and text files, read by a device voice',
            ),
            onTap: () => context.push('/texts'),
          ),
          if (TranscriptionService.supported)
            ListTile(
              key: const Key('settings-transcription'),
              leading: const Icon(Icons.subtitles_outlined),
              title: const Text('On-device transcription'),
              subtitle: Text(
                ref.watch(speechModelsProvider) != null
                    ? ref.watch(settingsProvider).transcriberSetup.model == ''
                          ? 'Choose a model'
                          : 'Ready'
                    : ref.watch(settingsProvider).transcriberSetup.isComplete
                    ? 'CrispASR is set up'
                    : 'Choose a CrispASR program and model',
              ),
              onTap: () {
                final settings = ref.read(settingsProvider);
                final models = ref.read(speechModelsProvider);
                models == null
                    ? showTranscriberSetup(context, settings)
                    : showPhoneTranscriberSetup(context, settings, models);
              },
            ),
          if (PassageSearchService.supported)
            ListTile(
              key: const Key('settings-meaning-search'),
              leading: const Icon(Icons.manage_search),
              title: const Text('Search by meaning'),
              subtitle: Text(
                ref.watch(embeddingModelsProvider) != null
                    ? ref.watch(settingsProvider).embedderSetup.model == ''
                          ? 'Choose a model'
                          : 'Ready'
                    : ref.watch(settingsProvider).embedderSetup.isComplete
                    ? 'CrispEmbed is set up'
                    : 'Choose a CrispEmbed program and model',
              ),
              onTap: () {
                final settings = ref.read(settingsProvider);
                final models = ref.read(embeddingModelsProvider);
                models == null
                    ? showEmbedderSetup(context, settings)
                    : showPhoneEmbedderSetup(context, settings, models);
              },
            ),
          ListTile(
            key: const Key('settings-shortcuts'),
            leading: const Icon(Icons.add_link),
            title: const Text('Shortcuts to other services'),
            subtitle: const Text('Links that open in the provider’s app'),
            onTap: () => context.push('/shortcuts'),
          ),
          SwitchListTile(
            title: const Text('Auto-bookmark'),
            subtitle: const Text('Save position every 5 min & on pause'),
            value: settings.autoBookmarkEnabled,
            onChanged: (v) {
              settings.autoBookmarkEnabled = v;
            },
          ),
          SwitchListTile(
            title: const Text('Resume on launch'),
            value: settings.resumeOnLaunch,
            onChanged: (v) {
              settings.resumeOnLaunch = v;
            },
          ),
          _PodcastStorageTile(settings: settings),
          SwitchListTile(
            key: const ValueKey('show-station-logos'),
            secondary: const Icon(Icons.image_outlined),
            title: const Text('Show station logos and podcast artwork'),
            subtitle: const Text(
              'Images load from each station\'s or publisher\'s server, which '
              'then sees your IP address. Off: an initial or icon is shown.',
            ),
            value: settings.showStationLogos,
            onChanged: (v) => settings.showStationLogos = v,
          ),
          ListTile(
            leading: const Icon(Icons.history, size: 20),
            title: const Text('Clear listening history'),
            subtitle: const Text(
              'Remove sessions, listening map, Return Trail & journal',
            ),
            trailing: const Icon(Icons.chevron_right, size: 16),
            onTap: () =>
                _confirmClearHistory(context, ref.read(playbackProvider)),
          ),
          ListTile(
            leading: const Icon(Icons.bookmark_remove, size: 20),
            title: const Text('Clear bookmarks'),
            subtitle: const Text('Remove all auto & manual bookmarks'),
            trailing: const Icon(Icons.chevron_right, size: 16),
            onTap: () => _confirmClearBookmarks(context, db),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Credentials',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.key_outlined, size: 20),
            title: const Text('Credential storage'),
            subtitle: Text(
              switch (settings.credentialStorageMode) {
                'keychain' =>
                  settings.credentialKeychainPath.isEmpty
                      ? 'Keychain file not selected'
                      : 'Keychain file · ${settings.credentialKeychainPath}',
                'session' => 'This session only',
                _ => 'System secure storage · no login keychain',
              },
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right, size: 16),
            onTap: () => showCredentialStorageSheet(context, settings),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Data', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: const Icon(Icons.upload_file, size: 20),
            title: const Text('Export library (JSON)'),
            subtitle: const Text(
              'Books, bookmarks, listening map & journal → .json',
            ),
            trailing: const Icon(Icons.chevron_right, size: 16),
            onTap: () => _exportDb(context, db),
          ),
          ListTile(
            leading: const Icon(Icons.download, size: 20),
            title: const Text('Import library (JSON)'),
            subtitle: const Text('Restore from previously exported file'),
            trailing: const Icon(Icons.chevron_right, size: 16),
            onTap: () => _importDb(context, db),
          ),
          ListTile(
            leading: const Icon(Icons.restart_alt, size: 20),
            title: const Text('Reset onboarding'),
            subtitle: const Text('Show onboarding again on next launch'),
            onTap: () => _resetOnboarding(context, settings),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Servers',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          if (!kIsWeb)
            ListTile(
              leading: const Icon(Icons.wifi),
              title: const Text('Upload from browser'),
              subtitle: const Text(
                'Send audiobooks over your local Wi-Fi network',
              ),
              onTap: () => context.push('/settings/upload'),
            ),
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: const Text('Servers & NAS'),
            subtitle: const Text(
              'Plex, WebDAV, SFTP and SMB offline libraries',
            ),
            onTap: () => context.push('/settings/sync'),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Appearance',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            title: const Text('Theme'),
            subtitle: Text(settings.themeMode),
            trailing: DropdownButton<String>(
              value: settings.themeMode,
              items: const [
                DropdownMenuItem(value: 'system', child: Text('System')),
                DropdownMenuItem(value: 'light', child: Text('Light')),
                DropdownMenuItem(value: 'dark', child: Text('Dark')),
              ],
              onChanged: (v) {
                if (v != null) {
                  settings.themeMode = v;
                }
              },
            ),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About CrisperPlayer'),
            subtitle: const Text('Version, contact, privacy and licenses'),
            onTap: () => showAppAboutDialog(context),
          ),
          ListTile(
            leading: const Icon(Icons.article_outlined),
            title: const Text('Open-source licenses'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'CrisperPlayer',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Your library and listening progress stay on this device. Server connections download audio from the sources you configure.',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(
                  context,
                ).textTheme.bodySmall?.color?.withValues(alpha: 0.6),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _confirmClearHistory(
    BuildContext context,
    PlaybackService playback,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Clear listening history?'),
        content: const Text(
          'Playback will pause. Permanently delete all listening sessions, '
          'the listening map, Return Trail passages, and the optional dated '
          'journal? Your books and bookmarks are kept. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await playback.clearListeningHistory();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Listening history cleared')),
          );
        }
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not clear listening history: $error'),
            ),
          );
        }
      }
    }
  }

  Future<void> _confirmClearBookmarks(
    BuildContext context,
    AppDatabase db,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear bookmarks?'),
        content: const Text(
          'This will delete all bookmarks (manual & auto). This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await db.clearAllBookmarks();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Bookmarks cleared')));
      }
    }
  }

  Future<void> _exportDb(BuildContext context, AppDatabase db) async {
    try {
      final data = await db.exportAllJson();
      final jsonStr = const JsonEncoder.withIndent('  ').convert(data);
      final countBooks = (data['books'] as List).length;
      final countBms = (data['bookmarks'] as List).length;
      final countHist = (data['history'] as List).length;
      final countJournal = (data['listeningJournal'] as List? ?? []).length;
      if (kIsWeb) {
        if (!context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Export preview'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Books: $countBooks • Bookmarks: $countBms • Sessions: $countHist '
                    '• Journal entries: $countJournal',
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    jsonStr.substring(
                      0,
                      jsonStr.length > 4000 ? 4000 : jsonStr.length,
                    ),
                    style: const TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        );
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final file = File(
        '${dir.path}/crisperplayer_export_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(jsonStr);
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path)],
            text: 'CrisperPlayer export — $countBooks books',
          ),
        );
      } catch (_) {}
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported $countBooks books to ${file.path}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }

  Future<void> _importDb(BuildContext context, AppDatabase db) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty) return;
      final data =
          jsonDecode(utf8.decode(await files.first.readAsBytes()))
              as Map<String, dynamic>;
      if (data['books'] is! List) {
        throw const FormatException('Missing books in library export');
      }
      final books = (data['books'] as List).length;
      final bookmarks = (data['bookmarks'] as List? ?? []).length;
      final history = (data['history'] as List? ?? []).length;
      final journal = (data['listeningJournal'] as List? ?? []).length;
      if (!context.mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Import library?'),
          content: Text(
            'Merge $books books, $bookmarks bookmarks, $history listening sessions, '
            'and $journal journal entries? '
            'Matching IDs will be updated. Audio files must still be accessible on this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Import'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
      await db.importAllJson(data);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Imported $books books')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Import failed: $e')));
      }
    }
  }

  Future<void> _resetOnboarding(BuildContext context, dynamic settings) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset onboarding?'),
        content: const Text(
          'Onboarding will show again when you restart the app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      settings.onboardingDone = false;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Onboarding will show on next launch')),
        );
      }
    }
  }
}

/// The storage limit for automatic podcast downloads, with current usage.
class _PodcastStorageTile extends ConsumerStatefulWidget {
  final SettingsService settings;
  const _PodcastStorageTile({required this.settings});
  @override
  ConsumerState<_PodcastStorageTile> createState() =>
      _PodcastStorageTileState();
}

class _PodcastStorageTileState extends ConsumerState<_PodcastStorageTile> {
  static const _limits = [250, 500, 1024, 2048, 5120, 10240];
  int? _usedBytes;

  @override
  void initState() {
    super.initState();
    Future(() async {
      try {
        final used = await ref.read(podcastServiceProvider).downloadedBytes();
        if (mounted) setState(() => _usedBytes = used);
      } catch (_) {
        // Usage is informative only.
      }
    });
  }

  static String _size(int mb) => mb >= 1024
      ? '${(mb / 1024).toStringAsFixed(mb % 1024 == 0 ? 0 : 1)} GB'
      : '$mb MB';

  @override
  Widget build(BuildContext context) {
    final limit = widget.settings.podcastStorageLimitMb;
    final used = _usedBytes;
    return ListTile(
      key: const ValueKey('podcast-storage-limit'),
      leading: const Icon(Icons.download_for_offline_outlined),
      title: const Text('Podcast download limit'),
      subtitle: Text(
        'Automatic downloads stop at this size'
        '${used == null ? '' : ' · ${_size((used / (1024 * 1024)).round())} used'}. '
        'Nothing is deleted automatically.',
      ),
      trailing: DropdownButton<int>(
        value: _limits.contains(limit) ? limit : null,
        hint: Text(_size(limit)),
        onChanged: (v) {
          if (v != null) {
            setState(() => widget.settings.podcastStorageLimitMb = v);
          }
        },
        items: [
          for (final l in _limits)
            DropdownMenuItem(value: l, child: Text(_size(l))),
        ],
      ),
    );
  }
}
