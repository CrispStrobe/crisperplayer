@TestOn('mac-os || linux')
library;

import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/services/read_aloud/command_speech_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('speech-'));
  tearDown(() => dir.deleteSync(recursive: true));

  String script(String name, String body) {
    final file = File('${dir.path}/$name')
      ..writeAsStringSync('#!/bin/bash\n$body');
    Process.runSync('chmod', ['+x', file.path]);
    return file.path;
  }

  test('rates map onto each engine', () {
    expect(CommandSpeechEngine.sapiRate(1), 0);
    expect(CommandSpeechEngine.sapiRate(3), 10);
    expect(CommandSpeechEngine.sapiRate(1 / 3), -10);
    expect(CommandSpeechEngine.sapiRate(1.5), 4);
    expect(CommandSpeechEngine.sapiRate(9), 10);
    expect(CommandSpeechEngine.espeakWords(1), 175);
    expect(CommandSpeechEngine.espeakWords(2), 350);
    expect(CommandSpeechEngine.espeakWords(0.1), 80);
  });

  test('voice lists parse', () {
    expect(
      CommandSpeechEngine.parseWindowsVoices(
        'Microsoft Hedda Desktop\tde-DE\r\nMicrosoft Zira Desktop\ten-US\r\n',
      ),
      [
        (
          id: 'Microsoft Hedda Desktop',
          name: 'Microsoft Hedda Desktop',
          language: 'de-DE',
        ),
        (
          id: 'Microsoft Zira Desktop',
          name: 'Microsoft Zira Desktop',
          language: 'en-US',
        ),
      ],
    );
    expect(
      CommandSpeechEngine.parseEspeakVoices(
        'Pty Language       Age/Gender VoiceName          File                 Other Languages\n'
        ' 5  de              --/M      German             gmw/de\n'
        ' 2  en-gb           --/M      English_(Great_Britain) gmw/en           (en 2)\n',
      ),
      [
        (id: 'gmw/de', name: 'German', language: 'de'),
        (id: 'gmw/en', name: 'English (Great Britain)', language: 'en-gb'),
      ],
    );
  });

  test(
    'espeak-ng gets the text on stdin and the voice as one argument',
    () async {
      final log = '${dir.path}/log';
      final engine = CommandSpeechEngine.espeak(
        executable: script(
          'espeak',
          'printf "%s\\n" "\$@" > $log; cat >> $log',
        ),
      );
      final finished = await engine.speak(
        r'Hello "$(rm -rf ~)" world',
        voice: 'gmw/de; echo pwned',
        rate: 1.5,
      );
      expect(finished, isTrue);
      expect(File(log).readAsLinesSync(), [
        '-s',
        '263',
        '-v',
        'gmw/de; echo pwned',
        '--stdin',
        r'Hello "$(rm -rf ~)" world',
      ]);
    },
  );

  test('a stop ends espeak-ng and reports an unfinished sentence', () async {
    final engine = CommandSpeechEngine.espeak(
      executable: script('espeak', 'cat > /dev/null; sleep 30'),
    );
    final speaking = engine.speak('A long sentence.');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await engine.stop();
    expect(await speaking, isFalse);
  });

  test('a failing voice is an error, not a finished sentence', () async {
    final engine = CommandSpeechEngine.espeak(
      executable: script('espeak', 'cat > /dev/null; exit 3'),
    );
    await expectLater(engine.speak('x'), throwsA(isA<ProcessException>()));
    expect(
      await CommandSpeechEngine.espeak(
        executable: '${dir.path}/missing',
      ).voices(),
      isEmpty,
    );
  });

  test(
    'Windows keeps one synthesizer for all sentences and passes data as JSON',
    () async {
      final log = '${dir.path}/log', starts = '${dir.path}/starts';
      // Stands in for powershell.exe: one line in, "done" out.
      final engine = CommandSpeechEngine.windows(
        executable: script(
          'powershell',
          'echo start >> $starts\n'
              'while IFS= read -r line; do echo "\$line" >> $log; echo done; done',
        ),
      );
      expect(
        await engine.speak('First, "quoted".', voice: 'Microsoft Zira Desktop'),
        isTrue,
      );
      expect(await engine.speak('Zweite Ä.', rate: 3), isTrue);
      expect(File(starts).readAsLinesSync(), ['start']);
      final lines = File(log).readAsLinesSync().map(jsonDecode).toList();
      expect(lines, [
        {
          'text': 'First, "quoted".',
          'voice': 'Microsoft Zira Desktop',
          'rate': 0,
        },
        {'text': 'Zweite Ä.', 'rate': 10},
      ]);
      await engine.stop();
      // A stop ends the synthesizer; the next sentence starts a new one.
      expect(await engine.speak('Third.'), isTrue);
      expect(File(starts).readAsLinesSync(), ['start', 'start']);
      await engine.stop();
    },
  );

  test('Windows: a stop while speaking returns false', () async {
    final engine = CommandSpeechEngine.windows(
      executable: script('powershell', 'read -r line; sleep 30'),
    );
    final speaking = engine.speak('Long.');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await engine.stop();
    expect(await speaking, isFalse);
  });

  test('Windows voices come from the installed synthesizer list', () async {
    final engine = CommandSpeechEngine.windows(
      executable: script(
        'powershell',
        r'printf "Microsoft Hedda Desktop\tde-DE\r\n"',
      ),
    );
    expect((await engine.voices()).single.language, 'de-DE');
  });

  final live = Platform.environment['CRISPER_ESPEAK'];
  test(
    'live espeak-ng: lists voices and speaks into a wav file',
    () async {
      final engine = CommandSpeechEngine.espeak(executable: live!);
      final voices = await engine.voices();
      expect(voices.length, greaterThan(20));
      final german = voices.firstWhere((v) => v.language == 'de');
      // A wrapper that writes the audio to a file instead of the speakers.
      final wav = '${dir.path}/out.wav';
      final silent = CommandSpeechEngine.espeak(
        executable: script('espeak', '"$live" -w "$wav" "\$@"'),
      );
      expect(
        await silent.speak('Grüß Gott, schöne Welt.', voice: german.id),
        isTrue,
      );
      expect(File(wav).lengthSync(), greaterThan(20000));
    },
    skip: live == null ? 'set CRISPER_ESPEAK to run' : false,
  );
}
