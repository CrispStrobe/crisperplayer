import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'read_aloud_service.dart';

typedef StartProcess =
    Future<Process> Function(
      String executable,
      List<String> arguments, {
      Map<String, String>? environment,
    });

Future<Process> _start(
  String executable,
  List<String> arguments, {
  Map<String, String>? environment,
}) => Process.start(executable, arguments, environment: environment);

/// Speech through the system's own command-line voice where the app has no
/// native channel: Windows' built-in speech synthesizer (SAPI, through
/// PowerShell) and espeak-ng on Linux. Text always goes in on stdin and the
/// voice name in the environment, never as part of a command line.
class CommandSpeechEngine implements SpeechEngine {
  final bool windows;
  final String executable;
  final StartProcess start;
  Process? _speaking;
  bool _stopped = false;

  CommandSpeechEngine.windows({
    this.executable = 'powershell.exe',
    this.start = _start,
  }) : windows = true;

  CommandSpeechEngine.espeak({
    this.executable = 'espeak-ng',
    this.start = _start,
  }) : windows = false;

  /// The engine for this desktop, or null where the native channel speaks.
  static SpeechEngine? forPlatform() {
    if (Platform.isWindows) return CommandSpeechEngine.windows();
    if (Platform.isLinux) return CommandSpeechEngine.espeak();
    return null;
  }

  static const _utf8 =
      '[Console]::InputEncoding = [Console]::OutputEncoding = '
      '[Text.Encoding]::UTF8; ';
  static const _sapi =
      r'Add-Type -AssemblyName System.Speech; '
      r'$s = New-Object System.Speech.Synthesis.SpeechSynthesizer; ';

  List<String> _powershell(String script) => [
    '-NoProfile',
    '-NonInteractive',
    '-Command',
    '$_utf8$_sapi$script',
  ];

  /// SAPI rate runs −10…10; ±10 is roughly 3× faster or slower.
  static int sapiRate(double rate) =>
      (10 * math.log(rate.clamp(1 / 3, 3)) / math.log(3)).round().clamp(
        -10,
        10,
      );

  /// espeak-ng speaks 175 words a minute by default.
  static int espeakWords(double rate) => (175 * rate).round().clamp(80, 500);

  @override
  Future<List<Voice>> voices() async {
    try {
      final process = windows
          ? await start(
              executable,
              _powershell(
                r'$s.GetInstalledVoices() | Where-Object Enabled | '
                r'ForEach-Object { $_.VoiceInfo.Name + "`t" + '
                r'$_.VoiceInfo.Culture.Name }',
              ),
            )
          : await start(executable, const ['--voices']);
      unawaited(process.stdin.close());
      final out = await process.stdout.transform(utf8.decoder).join();
      await process.stderr.drain<void>();
      if (await process.exitCode != 0) return const [];
      return windows ? parseWindowsVoices(out) : parseEspeakVoices(out);
    } on ProcessException {
      return const [];
    }
  }

  static List<Voice> parseWindowsVoices(String out) => [
    for (final line in const LineSplitter().convert(out))
      if (line.trim().isNotEmpty)
        (
          id: line.split('\t').first.trim(),
          name: line.split('\t').first.trim(),
          language: line.contains('\t') ? line.split('\t')[1].trim() : '',
        ),
  ];

  /// `espeak-ng --voices`: Pty Language Age/Gender VoiceName File Other…
  static List<Voice> parseEspeakVoices(String out) {
    final voices = <Voice>[];
    for (final line in const LineSplitter().convert(out).skip(1)) {
      final cols = line.trim().split(RegExp(r'\s+'));
      if (cols.length < 5) continue;
      voices.add((
        id: cols[4],
        name: cols[3].replaceAll('_', ' '),
        language: cols[1],
      ));
    }
    return voices;
  }

  @override
  Future<bool> speak(String text, {String? voice, double rate = 1.0}) => windows
      ? _speakWindows(text, voice, rate)
      : _speakEspeak(text, voice, rate);

  // One PowerShell stays open while reading, one sentence per line: starting
  // it and loading the synthesizer for every sentence would leave a pause.
  Process? _host;
  StreamIterator<String>? _replies;

  static const _loop =
      r'$s.SetOutputToDefaultAudioDevice(); '
      r'while ($null -ne ($l = [Console]::In.ReadLine())) { '
      r'$m = $l | ConvertFrom-Json; '
      r'try { if ($m.voice) { $s.SelectVoice([string]$m.voice) } } catch {}; '
      r'$s.Rate = [int]$m.rate; $s.Speak([string]$m.text); '
      r'[Console]::Out.WriteLine("done"); [Console]::Out.Flush() }';

  Future<bool> _speakWindows(String text, String? voice, double rate) async {
    _stopped = false;
    var host = _host;
    if (host == null) {
      host = _host = await start(executable, _powershell(_loop));
      _replies = StreamIterator(
        host.stdout.transform(utf8.decoder).transform(const LineSplitter()),
      );
      unawaited(host.stderr.drain<void>());
    }
    final replies = _replies!;
    host.stdin.writeln(
      jsonEncode({'text': text, 'voice': ?voice, 'rate': sapiRate(rate)}),
    );
    try {
      await host.stdin.flush();
    } on Object {
      // Ended already; handled below.
    }
    // The process ending is the answer too: a child it left behind may keep
    // the pipe open long after a stop.
    final more = await Future.any([
      replies.moveNext(),
      host.exitCode.then((_) => false),
    ]);
    if (more && replies.current == 'done') return true;
    if (identical(_host, host)) _host = null;
    if (_stopped) return false;
    throw ProcessException(executable, const [], 'Speech failed', -1);
  }

  Future<bool> _speakEspeak(String text, String? voice, double rate) async {
    await stop();
    _stopped = false;
    final process = await start(executable, [
      '-s',
      '${espeakWords(rate)}',
      if (voice != null) ...['-v', voice],
      '--stdin',
    ]);
    _speaking = process;
    unawaited(process.stdout.drain<void>());
    unawaited(process.stderr.drain<void>());
    try {
      process.stdin.write(text);
      await process.stdin.close();
    } on Object {
      // The process already ended; its exit code tells what happened.
    }
    final code = await process.exitCode;
    if (identical(_speaking, process)) _speaking = null;
    if (_stopped) return false;
    if (code != 0) {
      throw ProcessException(executable, const [], 'Speech failed', code);
    }
    return true;
  }

  @override
  Future<void> stop() async {
    final process = _speaking ?? _host;
    if (process == null) return;
    _stopped = true;
    _speaking = null;
    _host = null;
    process.kill();
    await process.exitCode;
  }
}
