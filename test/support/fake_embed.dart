import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Concepts the fake model "understands": synonyms share a dimension, so a
/// query finds a passage that never uses its words, as a real model would.
const _concepts = [
  {'ship', 'ships', 'boat', 'boats', 'vessel', 'sail'},
  {'storm', 'tempest', 'wind', 'gale'},
  {'bread', 'baking', 'oven', 'loaf'},
  {'letter', 'wrote', 'post', 'mail'},
];

List<double> _vector(String text) {
  final words = text.toLowerCase().split(RegExp(r'[^a-z]+'));
  return [
    for (final concept in _concepts)
      words.where(concept.contains).length.toDouble() + 0.01,
  ];
}

/// A stand-in for `crispembed -m MODEL -f FILE --json`.
class FakeEmbed {
  final calls = <List<String>>[];
  final started = Completer<void>();
  final bool hang;
  final int exitCode;
  FakeEmbed({this.hang = false, this.exitCode = 0});

  Future<Process> start(String executable, List<String> args) async {
    calls.add(args);
    final lines = (await File(
      args[args.indexOf('-f') + 1],
    ).readAsLines()).where((l) => l.isNotEmpty);
    final process = _FakeProcess();
    if (!hang) {
      process.finish(
        exitCode,
        stdout: exitCode == 0
            ? jsonEncode([
                for (final l in lines) {'text': l, 'embedding': _vector(l)},
              ])
            : '',
        stderr: exitCode == 0 ? '' : 'error: not an embedding model',
      );
    }
    if (!started.isCompleted) scheduleMicrotask(started.complete);
    return process;
  }
}

class _FakeProcess implements Process {
  final _exit = Completer<int>();
  final _stderr = StreamController<List<int>>();
  final _stdout = StreamController<List<int>>();

  void finish(int code, {String stdout = '', String stderr = ''}) {
    if (_exit.isCompleted) return;
    if (stdout.isNotEmpty) _stdout.add(utf8.encode(stdout));
    if (stderr.isNotEmpty) _stderr.add(utf8.encode('$stderr\n'));
    _stderr.close();
    _stdout.close();
    _exit.complete(code);
  }

  @override
  Future<int> get exitCode => _exit.future;
  @override
  Stream<List<int>> get stderr => _stderr.stream;
  @override
  Stream<List<int>> get stdout => _stdout.stream;
  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    finish(-15);
    return true;
  }

  @override
  int get pid => 1;
  @override
  IOSink get stdin => throw UnimplementedError();
}
