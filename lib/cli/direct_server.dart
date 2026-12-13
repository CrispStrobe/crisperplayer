import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../services/server/remote_client.dart';

/// `crisperplayer direct …`: talks to a media server straight from the
/// command line, in pure Dart, without the app running and without saving a
/// connection. Useful for scripting and for checking a server before adding
/// it in the app. Secrets are read from stdin, never from arguments.
class DirectServerCommand {
  static const usage = '''
  direct KIND URL [--user U] [--secret -] [--allow-local-http] [--2fa CODE]
         browse [PATH]            List a folder (JSON lines)
         info PATH                Title, author, chapters of a book/album
         download PATH --out DIR  Download a book/album (or one file with
                                  --file) into DIR; prints a JSON summary
                         Runs without the app. KIND as for connect.''';

  final RemoteClient client;
  final IOSink out;

  DirectServerCommand(this.client, {IOSink? out}) : out = out ?? stdout;

  /// Parses `KIND URL [options] ACTION [args]`, reads the secret from
  /// [secretLine] when `--secret -` is given, and runs the action.
  static Future<void> run(
    List<String> args, {
    String? Function()? secretLine,
    IOSink? out,
  }) async {
    String? option(String name) {
      final i = args.indexOf(name);
      if (i < 0) return null;
      if (i + 1 >= args.length) throw FormatException('$name requires a value');
      final value = args[i + 1];
      args
        ..removeAt(i + 1)
        ..removeAt(i);
      return value;
    }

    bool flag(String name) => args.remove(name);

    final user = option('--user') ?? '';
    final secretOption = option('--secret');
    final twoFactor = option('--2fa');
    final outDir = option('--out');
    final localHttp = flag('--allow-local-http');
    final single = flag('--file');
    if (args.length < 3) {
      throw const FormatException(
        'Use: direct KIND URL [options] browse|info|download [PATH]',
      );
    }
    final [kind, url, action, ...rest] = args;
    if (rest.length > 1) {
      throw FormatException('Unexpected arguments: ${rest.skip(1).join(' ')}');
    }
    final path = rest.firstOrNull ?? '';
    var secret = '';
    if (secretOption != null) {
      if (secretOption != '-') {
        throw const FormatException(
          'Pass secrets on stdin with --secret - so they stay out of shell '
          'history and process lists.',
        );
      }
      secret =
          (secretLine ?? () => stdin.readLineSync(encoding: utf8))()?.trim() ??
          '';
    }
    if (RemoteConnection.cloudKinds.contains(kind)) {
      secret = await RemoteClient.authenticate(kind, user, secret, twoFactor);
    }
    final client = RemoteClient(
      RemoteConnection(
        id: 'direct',
        name: 'direct',
        kind: kind,
        url: url,
        username: user,
        secret: secret.isEmpty
            ? (throw const FormatException(
                'This server needs a password, token or key: --secret -',
              ))
            : secret,
        allowLocalHttp: localHttp,
      ),
    );
    try {
      final command = DirectServerCommand(client, out: out);
      switch (action) {
        case 'browse':
          await command.browse(path);
        case 'info':
          await command.info(path);
        case 'download':
          if (outDir == null) {
            throw const FormatException('download requires --out DIR');
          }
          await command.download(path, Directory(outDir), single: single);
        default:
          throw FormatException('Unknown direct action: $action');
      }
    } finally {
      client.close();
    }
  }

  Future<void> browse(String path) async {
    for (final e in await client.browse(path)) {
      out.writeln(
        jsonEncode({
          'path': e.path,
          'name': e.name,
          'type': e.type,
          if (e.size != null) 'size': e.size,
        }),
      );
    }
  }

  Future<void> info(String path) async {
    final book = await client.serverBook(path);
    if (book == null) {
      throw const FormatException(
        'This kind of server has no book details; use browse.',
      );
    }
    out.writeln(
      jsonEncode({
        'title': book.title,
        'author': book.author,
        'music': book.music,
        'chapters': [
          for (final c in book.chapters)
            {
              'title': c.title,
              'startMs': c.start.inMilliseconds,
              'endMs': c.end.inMilliseconds,
            },
        ],
      }),
    );
  }

  Future<void> download(
    String path,
    Directory target, {
    bool single = false,
  }) async {
    await target.create(recursive: true);
    final entries = single
        ? [RemoteEntry(path, p.basename(path), 'file')]
        : await client.tracks(path);
    if (entries.isEmpty) {
      throw const FormatException('No audio files here.');
    }
    final files = <Map<String, Object>>[];
    for (var i = 0; i < entries.length; i++) {
      final name = p
          .basename(entries[i].name)
          .replaceAll(RegExp(r'[^\w. -]'), '_');
      final file = File(
        p.join(target.path, '${(i + 1).toString().padLeft(3, '0')} $name'),
      );
      await client.download(entries[i].path, file);
      files.add({'path': file.path, 'bytes': await file.length()});
    }
    final book = single ? null : await client.serverBook(path);
    out.writeln(
      jsonEncode({
        if (book != null) 'title': book.title,
        if (book != null) 'author': book.author,
        if (book != null) 'chapters': book.chapters.length,
        'files': files,
      }),
    );
  }
}
