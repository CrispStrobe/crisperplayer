import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'transcription/transcription_service.dart' show TranscriberSetup;
import 'transcription/passage_search_service.dart' show EmbedderSetup;

class SettingsService extends ChangeNotifier {
  final SharedPreferences _p;
  SettingsService(this._p);

  void _changed(Future<bool> write) {
    notifyListeners();
  }

  double get playbackSpeed =>
      (_p.getDouble('playback_speed') ?? 1.0).clamp(0.5, 3.0);
  set playbackSpeed(double v) =>
      _changed(_p.setDouble('playback_speed', v.clamp(0.5, 3.0)));
  bool get listeningJournalEnabled =>
      _p.getBool('listening_journal_enabled') ?? false;
  set listeningJournalEnabled(bool value) =>
      _changed(_p.setBool('listening_journal_enabled', value));
  String get desktopSpeedProcessing {
    final value = _p.getString('desktop_speed_processing') ?? 'sonic';
    // Older Automatic/Legacy/atempo choices belonged to the retired mpv path.
    // Keep an existing portable choice and otherwise adopt the speech default.
    return _desktopProcessors.contains(value) ? value : 'sonic';
  }

  set desktopSpeedProcessing(String value) {
    if (!_desktopProcessors.contains(value)) {
      throw const FormatException('Unknown desktop speed processing mode');
    }
    _changed(_p.setString('desktop_speed_processing', value));
  }

  String get appleSpeedProcessing {
    final value = _p.getString('apple_speed_processing') ?? 'timeDomain';
    return _appleProcessors.contains(value) ? value : 'timeDomain';
  }

  set appleSpeedProcessing(String value) {
    if (!_appleProcessors.contains(value)) {
      throw const FormatException('Unknown Apple speed processing mode');
    }
    _changed(_p.setString('apple_speed_processing', value));
  }

  static const _desktopProcessors = ['sonic', 'wsola', 'signalsmith', 'bungee'];
  static const _appleProcessors = [
    'timeDomain',
    'spectral',
    'sonic',
    'wsola',
    'signalsmith',
    'bungee',
  ];

  String get androidSpeedProcessing {
    final value = _p.getString('android_speed_processing') ?? 'sonic';
    return ['sonic', 'bungee', 'signalsmith', 'wsola'].contains(value)
        ? value
        : 'sonic';
  }

  set androidSpeedProcessing(String value) {
    if (!['sonic', 'bungee', 'signalsmith', 'wsola'].contains(value)) {
      throw const FormatException('Unknown Android speed processing mode');
    }
    _changed(_p.setString('android_speed_processing', value));
  }

  /// Storage limit for automatic podcast downloads, in MB.
  int get podcastStorageLimitMb =>
      _p.getInt('podcast_storage_limit_mb') ?? 1024;
  set podcastStorageLimitMb(int value) =>
      _changed(_p.setInt('podcast_storage_limit_mb', value));

  /// Station logos come from each station's own server, so loading them
  /// tells that server your IP address. Off until the listener opts in.
  bool get showStationLogos => _p.getBool('show_station_logos') ?? false;
  set showStationLogos(bool value) =>
      _changed(_p.setBool('show_station_logos', value));
  bool get showWaveform => _p.getBool('show_waveform') ?? true;
  set showWaveform(bool value) => _changed(_p.setBool('show_waveform', value));
  double get volume => (_p.getDouble('volume') ?? 1.0).clamp(0.0, 1.0);
  double get unmutedVolume {
    final value = _p.getDouble('unmuted_volume') ?? 1.0;
    return value > 0 && value <= 1 ? value : 1;
  }

  set volume(double v) {
    final volume = v.clamp(0.0, 1.0);
    if (volume > 0) {
      _p.setDouble('unmuted_volume', volume);
    }
    _changed(_p.setDouble('volume', volume));
  }

  Duration get autoBookmarkInterval => Duration(
    seconds: (_p.getInt('auto_bookmark_sec') ?? 300).clamp(1, 86400),
  );
  set autoBookmarkInterval(Duration d) =>
      _changed(_p.setInt('auto_bookmark_sec', d.inSeconds.clamp(1, 86400)));
  bool get autoBookmarkEnabled => _p.getBool('auto_bookmark_enabled') ?? true;
  set autoBookmarkEnabled(bool v) =>
      _changed(_p.setBool('auto_bookmark_enabled', v));
  Duration get sleepTimerDefault =>
      Duration(minutes: _p.getInt('sleep_default_min') ?? 0);
  set sleepTimerDefault(Duration d) =>
      _changed(_p.setInt('sleep_default_min', d.inMinutes));
  bool get skipSilence => _p.getBool('skip_silence') ?? false;
  set skipSilence(bool v) => _changed(_p.setBool('skip_silence', v));
  int get seekSeconds {
    final v = _p.getInt('seek_sec') ?? 30;
    return [10, 15, 30, 60].contains(v) ? v : 30;
  }

  set seekSeconds(int v) => _changed(_p.setInt('seek_sec', v));
  String get themeMode {
    final v = _p.getString('theme_mode') ?? 'system';
    return ['system', 'light', 'dark'].contains(v) ? v : 'system';
  }

  set themeMode(String v) => _changed(_p.setString('theme_mode', v));
  String get libraryView {
    final value = _p.getString('library_view') ?? 'auto';
    return ['auto', 'grid', 'list'].contains(value) ? value : 'auto';
  }

  set libraryView(String value) {
    if (!['auto', 'grid', 'list'].contains(value)) {
      throw const FormatException('libraryView must be auto, grid, or list');
    }
    _changed(_p.setString('library_view', value));
  }

  int get smartRewindSeconds =>
      (_p.getInt('smart_rewind_sec') ?? 5).clamp(0, 60);
  set smartRewindSeconds(int v) =>
      _changed(_p.setInt('smart_rewind_sec', v.clamp(0, 60)));
  int get smartRewindAfterSeconds =>
      (_p.getInt('smart_rewind_after_sec') ?? 60).clamp(0, 86400);
  set smartRewindAfterSeconds(int v) =>
      _changed(_p.setInt('smart_rewind_after_sec', v.clamp(0, 86400)));
  double get boostDb => (_p.getDouble('boost_db') ?? 0).clamp(0, 12);
  set boostDb(double value) =>
      _changed(_p.setDouble('boost_db', value.clamp(0, 12)));
  String get equalizer {
    final value = _p.getString('equalizer') ?? 'off';
    return ['off', 'speech', 'warm', 'bass-reduction'].contains(value)
        ? value
        : 'off';
  }

  set equalizer(String value) => _changed(_p.setString('equalizer', value));
  bool get resumeOnLaunch => _p.getBool('resume_on_launch') ?? true;
  set resumeOnLaunch(bool v) => _changed(_p.setBool('resume_on_launch', v));
  bool get musicShuffle => _p.getBool('music_shuffle') ?? false;
  set musicShuffle(bool v) => _changed(_p.setBool('music_shuffle', v));
  String get musicRepeatMode {
    final value = _p.getString('music_repeat_mode') ?? 'off';
    return ['off', 'all', 'one'].contains(value) ? value : 'off';
  }

  set musicRepeatMode(String value) {
    if (!['off', 'all', 'one'].contains(value)) {
      throw const FormatException('musicRepeatMode must be off, all, or one');
    }
    _changed(_p.setString('music_repeat_mode', value));
  }

  String get credentialStorageMode {
    final value = _p.getString('credential_storage_mode') ?? 'system';
    return ['system', 'keychain', 'session'].contains(value) ? value : 'system';
  }

  set credentialStorageMode(String value) {
    if (!['system', 'keychain', 'session'].contains(value)) {
      throw const FormatException('Unknown credential storage mode');
    }
    _changed(_p.setString('credential_storage_mode', value));
  }

  String get credentialKeychainPath =>
      _p.getString('credential_keychain_path') ?? '';

  set credentialKeychainPath(String value) =>
      _changed(_p.setString('credential_keychain_path', value.trim()));

  bool get onboardingDone =>
      _p.getBool('onboarding_done') ??
      _p.getBool('onboarding_completed') ??
      false;
  set onboardingDone(bool v) {
    _p.setBool('onboarding_completed', v);
    _changed(_p.setBool('onboarding_done', v));
  }

  /// On-device transcription (CP-11): the user's own CrispASR program and
  /// model, by path. Paths only; nothing is downloaded or bundled.
  TranscriberSetup get transcriberSetup => TranscriberSetup(
    executable: _p.getString('transcriber_executable') ?? '',
    model: _p.getString('transcriber_model') ?? '',
    language: _p.getString('transcriber_language') ?? 'auto',
  );
  set transcriberSetup(TranscriberSetup value) {
    _p.setString('transcriber_executable', value.executable);
    _p.setString('transcriber_model', value.model);
    _changed(_p.setString('transcriber_language', value.language));
  }

  /// Search by meaning (CP-12): the user's own CrispEmbed program and a
  /// text-embedding model, by path.
  EmbedderSetup get embedderSetup => EmbedderSetup(
    executable: _p.getString('embedder_executable') ?? '',
    model: _p.getString('embedder_model') ?? '',
  );
  set embedderSetup(EmbedderSetup value) {
    _p.setString('embedder_executable', value.executable);
    _changed(_p.setString('embedder_model', value.model));
  }
}
