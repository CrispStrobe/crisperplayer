import 'dart:convert';
import 'dart:io';

import 'package:crisperplayer/utils/format.dart' show parseTimecode;
import 'package:crisperplayer/cli/control_client.dart';
import 'package:crisperplayer/cli/direct_server.dart';
import 'package:crisperplayer/services/read_aloud/pdf_text.dart';
import 'package:crisperplayer/services/read_aloud/text_document.dart';
import 'package:crisperplayer/services/server/smb_check.dart'
    show formatSmbCheck;
import 'package:crisperplayer/utils/folder_import.dart';

final usage =
    '''CrisperPlayer desktop CLI
Usage: crisperplayer [--control-file PATH] COMMAND [ARG]

  server-settings ID [libsmb2|rust|auto]  Show/set the saved SMB transport
  connect KIND URL --name NAME [--user U] [--secret -] [--2fa -|CODE]
                         [--smb-backend libsmb2|rust|auto] [--no-encryption]
                         [--allow-local-http] [--host-key FINGERPRINT]
                         KIND: plex, audiobookshelf, subsonic, webdav, nextcloud,
                         sftp, smb, filen, internxt.
                         Secrets only via stdin ("-"); with --2fa - the second
                         stdin line is the 2FA code.
${DirectServerCommand.usage}
  disconnect ID          Remove a saved connection
  browse ID [PATH]       List a folder of a connection
  download ID PATH --title TITLE [--author A] [--file] [--background]
  stream ID PATH [--title T]  Add a server book/album that plays without
                         downloading (Audiobookshelf, Subsonic); prints bookId
  download-streamed BOOK Download a streamed book for offline listening;
                         it keeps its place and bookmarks
  smb-check URL --user U --secret - [--engines libsmb2,rust,auto]
                         [--no-encryption] [--sample PATH] [--write] [--json]
                         Qualify an SMB/NAS share with each engine: connect,
                         list, optional download speed + SHA-256 of a sample
                         file and
                         an optional write/read/rename/delete round trip in a
                         scratch folder. Exits 1 if any engine fails.
  servers                List Plex / Filen / Internxt / Nextcloud / NAS connections
  server-downloads       Show active and paused downloads
  server-cancel          Pause the active transfer; keep partial files
  call server-resume JSON / call server-discard JSON
  call server-connect JSON / call server-disconnect JSON
  call server-browse JSON / call server-download JSON
  call folder-sync-status {} / call folder-sync-now {}
  call folder-sync-configure JSON / call folder-sync-resolve JSON
  call sync-status {} / call sync-now {}
  call sync-enable JSON / call sync-resolve JSON
                         (Plex and Audiobookshelf; status has an
                         "audiobookshelf" section)
  call plays-status {} / call plays-flush {}
  call plays-enable {"connectionId":ID,"enabled":true}
                         Report finished plays to a Subsonic server
  status                 Show playback state
  book-edit BOOK_ID JSON Edit title, author, series, seriesOrder, collection
  book-cover BOOK_ID FILE Set JPEG/PNG cover
  book-settings BOOK_ID [JSON|reset] Set overrides; null inherits app default
  mark BOOK_ID finished|unfinished|unread
  refresh-metadata [BOOK_ID] Reload embedded title, author and artwork
  queue / queue-add BOOK_ID [POSITION] / queue-remove BOOK_ID / queue-play
  stats                  Show listening time (today, last 7 days, total)
  list [--query TEXT] [--sort FIELD] [--filter all|recent|finished|unfinished|unread] [--series NAME] [--collection NAME]
  import FILE...         Import files or folders as one multi-track book
  import-url - [--title TITLE]  Download a direct HTTPS audio link from stdin
  import-url-cancel      Cancel the active CLI audio-link download
  import-library FOLDER [--dry-run]  Import nested folders as separate books
  chapters [BOOK_ID]      List chapters
  refresh-chapters [BOOK_ID]  Re-read embedded chapters without re-importing
  chapter INDEX [BOOK_ID] Seek to a chapter (numbered from 1)
  next-chapter / previous-chapter  Navigate chapters (previous restarts first)
  next / previous        Change physical track
  skip SECONDS           Skip forward or backward
  stop                   Stop playback
  sleep SECONDS [--chapter-end] / sleep cancel
  sleep extend SECONDS   Extend an active timer (preserves chapter-end mode)
  settings [KEY VALUE]   Show settings or set a JSON value
  history [BOOK_ID]      Show listening history
  bookmark-go ID / bookmark-delete ID
  bookmark-edit ID TITLE [NOTE]
  export FILE / restore FILE    Export or restore library metadata JSON
  clear-history --yes / clear-bookmarks --yes
  call COMMAND JSON      Structured access to every CLI operation
                         Use - instead of JSON to read stdin (for credentials)
  delete BOOK_ID         Delete a book and its managed audio copies
  play [BOOK_ID]         Play a book or resume the loaded book
  load BOOK_ID           Load a book paused
  pause                  Pause and save progress
  seek SECONDS_OR_HH:MM:SS           Seek from the start of the whole book
  speed NUMBER           Set playback speed (0.5–3.0)
  volume NUMBER          Set volume (0–1)
  mute / unmute          Mute or restore the last audible level
  waveform               Generate/read measured peaks for the current track
  coverage [BOOK_ID]      Show recorded played intervals and gaps (JSON)
  journal [BOOK_ID]       Read dated listening and player actions (paged JSON)
  call journal JSON      Filter by fromUtcMs/beforeUtcMs, bookId, limit, cursor
  call journal-open JSON Open an entry paused (id, point: start/end/target)
  call clear-journal JSON Clear the journal (confirm: true; optional bookId)
  call coverage-seek JSON Jump to a map position, paused (bookId,filePath,positionMs)
  trail-plan [SECONDS]   Inspect Return Trail (15–300 listening seconds; default 60)
  trail-start [SECONDS]  Revisit played passages while protecting your place
  trail-next             Move to the next Return Trail passage
  trail-return           Return to your saved place, paused
  trail-continue         Keep the reviewed position and continue playing
  bookmark [TITLE]       Bookmark the current position
  podcasts               List podcast subscriptions
  podcast-subscribe LINK  Subscribe to an RSS feed
  podcast-subscribe - --private  Read a private feed link from stdin; it is
                         kept in secure storage and never printed
  podcast-refresh [ID]   Check one or all feeds for new episodes
  podcast-auto ID on|off Download new episodes on refresh (storage limit
                         from Settings; nothing is deleted)
  podcast-episodes ID    List a podcast's episodes, newest first
  podcast-download EPISODE_ID  Download an episode as an offline book
  podcast-unsubscribe ID Remove a subscription (downloads stay)
  podcast-import-opml FILE  Subscribe to every feed in an OPML file
  podcast-export-opml [FILE]  Write public subscriptions as OPML (stdout
                         without FILE); private feeds are never included
  librivox-search QUERY [--author] [--language L] [--offset N]
                         Search LibriVox (title prefix, or author last name)
  librivox-import ID     Import a project from the last search as one book
  radio                  List saved radio stations (favorites first)
  radio-add LINK [--name NAME] [--not-favorite]
                         Save a stream or M3U/PLS playlist link
  radio-import FILE      Add every station of an M3U/PLS file
  radio-export [FILE]    Write starred stations as M3U (stdout without FILE)
  radio-play ID / radio-stop / radio-delete ID
  radio-rewind [SECONDS] / radio-live
                         Go back (default 30) or return to the broadcast
  radio-favorite ID on|off / radio-rename ID NAME
  radio-search QUERY [--field name|tag|countryCode|language] [--offset N]
                         [--https] [--online]  Search the bundled offline
                         station catalogue; --online queries the live
                         Radio Browser directory (sends QUERY to it)
  bookmarks [BOOK_ID]    List bookmarks
  transcribe [BOOK_ID] [--wait]
                         Transcribe a downloaded book on this device with
                         the CrispASR program and model chosen in Settings
  transcribe-status / transcribe-cancel
  transcript [BOOK_ID] [--search TEXT]
                         Print timed transcript lines (optionally matching)
  transcript-delete [BOOK_ID]  Delete a generated transcript (and its index)
  passage-index [BOOK_ID] [--wait]
                         Index a transcript for search by meaning with the
                         CrispEmbed program and model chosen in Settings
  passage-index-status [BOOK_ID] / passage-index-cancel
  passage-index-delete [BOOK_ID]
  passage-search QUERY... [--book BOOK_ID] [--limit N]
                         Find passages by meaning, in one book or in every
                         indexed book; computed on this device
  notes [BOOK_ID]        Print your bookmarks and notes as Markdown,
                         by chapter, with timestamps
  loop-a / loop-b / loop-clear
                         A–B replay: mark A, then B to repeat the passage

  read-text FILE [--plain]
                         What read aloud would read from an EPUB, PDF or text
                         file: title, sections and sentences. Runs offline,
                         without the app.

The desktop app must be running with CLI enabled (except read-text and
direct). Output is JSON.
''';

Future<void> main(List<String> arguments) async {
  final args = List<String>.of(arguments);
  if (args.isEmpty || args.contains('--help') || args.contains('-h')) {
    stdout.write(usage);
    return;
  }
  try {
    var descriptor = ControlClient.defaultDescriptor();
    if (args.first == '--control-file') {
      if (args.length < 3) {
        throw const FormatException('--control-file requires PATH and COMMAND');
      }
      args.removeAt(0);
      descriptor = File(args.removeAt(0));
    }
    final command = args.removeAt(0);
    if (command == 'direct') {
      await DirectServerCommand.run(args);
      return;
    }
    if (command == 'read-text') {
      final plain = args.remove('--plain');
      if (args.length != 1) {
        throw const FormatException('read-text needs one FILE');
      }
      final file = File(args.single);
      final name = file.uri.pathSegments.last;
      final title = name.replaceFirst(RegExp(r'\.[^.]+$'), '');
      final bytes = await file.readAsBytes();
      final lower = name.toLowerCase();
      final document = lower.endsWith('.pdf')
          ? PdfText.read(bytes, fallbackTitle: title)
          : lower.endsWith('.epub')
          ? TextDocument.epub(bytes, fallbackTitle: title)
          : TextDocument.plain(
              utf8.decode(bytes, allowMalformed: true),
              title: title,
            );
      if (!plain) {
        stdout.writeln(jsonEncode(document.toJson()));
        return;
      }
      stdout.writeln('# ${document.title}');
      if (document.author.isNotEmpty) stdout.writeln(document.author);
      for (final s in document.sections) {
        stdout.writeln('\n## ${s.title}\n');
        for (final p in s.paragraphs) {
          stdout.writeln('${p.join(' ')}\n');
        }
      }
      return;
    }
    final client = ControlClient(descriptor);
    Object? result;
    switch (command) {
      case 'server-settings':
        if (args.isEmpty || args.length > 2) {
          throw const FormatException(
            'server-settings requires ID and an optional backend',
          );
        }
        result = await client.command('server-settings', {
          'connectionId': args.first,
          if (args.length == 2) 'smbBackend': args[1],
        });
      case 'import-url':
        if ((args.length != 1 && args.length != 3) ||
            args.first != '-' ||
            (args.length == 3 && args[1] != '--title')) {
          throw const FormatException(
            'Use import-url - [--title TITLE] and supply the URL on stdin.',
          );
        }
        final url = stdin.readLineSync(encoding: utf8)?.trim();
        if (url == null || url.isEmpty) {
          throw const FormatException(
            'Expected one HTTPS audio link on stdin.',
          );
        }
        result = await client.command('import-url', {
          'url': url,
          if (args.length == 3) 'title': args[2],
        });
      case 'import-library':
        final dryRun = args.remove('--dry-run');
        if (args.length != 1) {
          throw const FormatException('import-library requires one folder');
        }
        final imported = await client.importLibrary(
          args.single,
          dryRun: dryRun,
          onProgress: (done, total, title) =>
              stderr.writeln('Importing ${done + 1}/$total: $title'),
        );
        if (imported['complete'] == false) exitCode = 1;
        result = imported;
      case 'import':
        String? option(String name) {
          final index = args.indexOf(name);
          if (index < 0) return null;
          if (index + 1 >= args.length) {
            throw FormatException('$name requires a value');
          }
          args.removeAt(index);
          return args.removeAt(index);
        }
        final title = option('--title');
        final author = option('--author');
        if (args.isEmpty) {
          throw const FormatException('import requires files or folders');
        }
        final files = <File>[];
        for (final path in args) {
          final directory = Directory(path);
          if (await directory.exists()) {
            for (final book in await scanBookFolders(path)) {
              files.addAll(book.files.map(File.new));
            }
          } else {
            files.add(File(path).absolute);
          }
        }
        result = await client.importFiles(files, title: title, author: author);
      case 'book-edit' || 'book-settings':
        if (args.isEmpty ||
            args.length > 2 ||
            (command == 'book-edit' && args.length != 2)) {
          throw FormatException('$command requires BOOK_ID and a JSON object');
        }
        final values = args.length == 2 && args[1] != 'reset'
            ? jsonDecode(
                args[1] == '-'
                    ? await utf8.decoder.bind(stdin).join()
                    : args[1],
              )
            : null;
        if (values != null && values is! Map<String, dynamic>) {
          throw const FormatException('Expected a JSON object');
        }
        result = await client.command(command, {
          'bookId': args.first,
          (command == 'book-edit' ? 'changes' : 'values'): ?values,
          if (command == 'book-settings' &&
              args.length == 2 &&
              args[1] == 'reset')
            'reset': true,
        });
      case 'book-cover':
        if (args.length != 2) {
          throw const FormatException('book-cover requires BOOK_ID FILE');
        }
        final file = File(args[1]);
        if (await file.length() > 10 * 1024 * 1024) {
          throw const FormatException('Cover exceeds 10 MB');
        }
        result = await client.command(command, {
          'bookId': args[0],
          'base64': base64Encode(await file.readAsBytes()),
        });
      case 'mark':
        if (args.length != 2) {
          throw const FormatException(
            'mark requires BOOK_ID finished|unfinished|unread',
          );
        }
        result = await client.command(command, {
          'bookId': args[0],
          'status': args[1],
        });
      case 'queue-add':
        if (args.isEmpty || args.length > 2) {
          throw const FormatException('queue-add requires BOOK_ID [POSITION]');
        }
        result = await client.command(command, {
          'bookId': args.first,
          if (args.length == 2) 'position': int.parse(args[1]),
        });
      case 'list':
        final options = <String, Object?>{};
        while (args.isNotEmpty) {
          final flag = args.removeAt(0);
          if (![
                '--query',
                '--sort',
                '--filter',
                '--series',
                '--collection',
              ].contains(flag) ||
              args.isEmpty) {
            throw const FormatException(
              'list accepts --query, --sort, and --filter with values',
            );
          }
          options[flag.substring(2)] = args.removeAt(0);
        }
        result = await client.command(command, options);
      case 'mute' ||
          'trail-next' ||
          'trail-return' ||
          'trail-continue' ||
          'unmute' ||
          'waveform' ||
          'import-url-cancel' ||
          'server-cancel' ||
          'server-downloads' ||
          'servers' ||
          'stats' ||
          'queue' ||
          'queue-play' ||
          'status' ||
          'pause' ||
          'stop' ||
          'next' ||
          'previous' ||
          'next-chapter' ||
          'loop-a' ||
          'loop-b' ||
          'loop-clear' ||
          'transcribe-status' ||
          'transcribe-cancel' ||
          'passage-index-cancel' ||
          'previous-chapter':
        if (args.isNotEmpty) {
          throw FormatException('$command takes no arguments');
        }
        result = await client.command(command);
      case 'trail-plan' || 'trail-start':
        if (args.length > 1) {
          throw FormatException('$command accepts optional listening seconds');
        }
        final seconds = args.isEmpty ? 60.0 : double.tryParse(args.single);
        if (seconds == null ||
            !seconds.isFinite ||
            seconds < 15 ||
            seconds > 300) {
          throw const FormatException('Choose 15 to 300 listening seconds');
        }
        result = await client.command(command, {'seconds': seconds});
      case 'queue-remove' || 'delete' || 'load':
        if (args.length != 1) {
          throw FormatException('$command requires one book ID');
        }
        result = await client.command(command, {'bookId': args.single});
      case 'play' ||
          'coverage' ||
          'journal' ||
          'bookmarks' ||
          'notes' ||
          'transcript-delete' ||
          'passage-index-status' ||
          'passage-index-delete' ||
          'chapters' ||
          'history' ||
          'refresh-chapters' ||
          'refresh-metadata':
        if (args.length > 1) {
          throw FormatException('$command accepts one book ID');
        }
        result = await client.command(command, {
          if (args.isNotEmpty) 'bookId': args.single,
        });
      case 'seek' || 'speed' || 'volume' || 'skip':
        if (args.length != 1) {
          throw FormatException(
            command == 'seek'
                ? 'seek requires seconds, MM:SS or HH:MM:SS'
                : '$command requires one number',
          );
        }
        final number = command == 'seek'
            ? parseTimecode(args.single).inMilliseconds / 1000
            : double.tryParse(args.single);
        if (number == null || !number.isFinite) {
          throw const FormatException('Expected a finite number');
        }
        result = await client.command(command, {
          command == 'seek' || command == 'skip' ? 'seconds' : 'value': number,
        });
      case 'chapter':
        if (args.isEmpty || args.length > 2) {
          throw const FormatException(
            'chapter requires INDEX and optional BOOK_ID',
          );
        }
        final index = int.tryParse(args.first);
        if (index == null || index < 1) {
          throw const FormatException(
            'Chapter index must be a positive integer',
          );
        }
        result = await client.command(command, {
          'index': index,
          if (args.length == 2) 'bookId': args[1],
        });
      case 'sleep':
        if (args.length == 1 && args.single == 'cancel') {
          result = await client.command(command, {'cancel': true});
        } else {
          final end = args.remove('--chapter-end');
          final extend = args.isNotEmpty && args.first == 'extend';
          if (extend) args.removeAt(0);
          if (args.length != 1 || (extend && end)) {
            throw const FormatException(
              'sleep requires SECONDS [--chapter-end], extend SECONDS, or cancel',
            );
          }
          final seconds = double.tryParse(args.single);
          if (seconds == null || !seconds.isFinite) {
            throw const FormatException('Invalid sleep duration');
          }
          result = await client.command(command, {
            if (extend) 'extendSeconds': seconds else 'seconds': seconds,
            if (!extend) 'endOfChapter': end,
          });
        }
      case 'settings':
        if (args.isEmpty) {
          result = await client.command(command);
        } else {
          if (args.length != 2) {
            throw const FormatException('settings requires KEY VALUE');
          }
          Object? value;
          try {
            value = jsonDecode(
              args[1] == '-' ? await utf8.decoder.bind(stdin).join() : args[1],
            );
          } on FormatException {
            value = args[1];
          }
          result = await client.command(command, {
            'key': args.first,
            'value': value,
          });
        }
      case 'bookmark-go' || 'bookmark-delete':
        if (args.length != 1) throw FormatException('$command requires ID');
        result = await client.command(command, {'id': args.single});
      case 'bookmark-edit':
        if (args.length < 2 || args.length > 3) {
          throw const FormatException('bookmark-edit requires ID TITLE [NOTE]');
        }
        result = await client.command(command, {
          'id': args[0],
          'title': args[1],
          if (args.length == 3) 'note': args[2],
        });
      case 'clear-history' || 'clear-bookmarks':
        if (args.length != 1 || args.single != '--yes') {
          throw FormatException('$command requires --yes');
        }
        result = await client.command(command, {'confirm': true});
      case 'export' || 'restore':
        if (args.length != 1) throw FormatException('$command requires FILE');
        final file = File(args.single);
        if (command == 'export') {
          final data = await client.command(command);
          await file.writeAsString(
            const JsonEncoder.withIndent('  ').convert(data),
          );
          result = {'exported': file.absolute.path};
        } else {
          final data = jsonDecode(await file.readAsString());
          result = await client.command(command, {'data': data});
        }
      case 'call':
        if (args.length != 2) {
          throw const FormatException('call requires COMMAND JSON_OBJECT');
        }
        final data = jsonDecode(
          args[1] == '-' ? await utf8.decoder.bind(stdin).join() : args[1],
        );
        if (data is! Map<String, dynamic>) {
          throw const FormatException('Expected a JSON object');
        }
        result = await client.command(args[0], data);
      case 'connect' ||
          'disconnect' ||
          'browse' ||
          'download' ||
          'stream' ||
          'download-streamed' ||
          'smb-check':
        final options = _Options(args);
        Future<List<String>>? stdinLines;
        Future<String> fromStdin(int line) async {
          final lines = await (stdinLines ??= utf8.decoder
              .bind(stdin)
              .join()
              .then((text) => text.split(RegExp(r'\r?\n'))));
          if (line >= lines.length || lines[line].isEmpty) {
            throw FormatException('Expected line ${line + 1} on stdin');
          }
          return lines[line];
        }

        switch (command) {
          case 'connect':
            final kind = options.positional(0, 'KIND');
            final secretFlag = options.value('--secret');
            final tfaFlag = options.value('--2fa');
            if (secretFlag != null && secretFlag != '-') {
              throw const FormatException(
                'Pass secrets on stdin with --secret - (never as arguments)',
              );
            }
            final secret = secretFlag == null ? '' : await fromStdin(0);
            final code = tfaFlag == '-'
                ? await fromStdin(secretFlag == null ? 0 : 1)
                : tfaFlag;
            final request = {
              'kind': kind,
              'url': options.positional(1, 'URL', optional: true) ?? '',
              'name': options.required('--name'),
              'username': options.value('--user') ?? '',
              'secret': secret,
              'twoFactorCode': ?code,
              'smbBackend': ?options.value('--smb-backend'),
              'requireEncryption': !options.flag('--no-encryption'),
              'allowLocalHttp': options.flag('--allow-local-http'),
              'hostKey': ?options.value('--host-key'),
            };
            options.done();
            result = await client.command('server-connect', request);
          case 'disconnect':
            final id = options.positional(0, 'ID');
            options.done();
            result = await client.command('server-disconnect', {
              'connectionId': id,
            });
          case 'browse':
            final request = {
              'connectionId': options.positional(0, 'ID'),
              'path': options.positional(1, 'PATH', optional: true) ?? '',
            };
            options.done();
            result = await client.command('server-browse', request);
          case 'download':
            final request = {
              'connectionId': options.positional(0, 'ID'),
              'path': options.positional(1, 'PATH'),
              'title': options.required('--title'),
              'author': options.value('--author') ?? '',
              'file': options.flag('--file'),
              'background': options.flag('--background'),
            };
            options.done();
            result = await client.command('server-download', request);
          case 'stream':
            final request = {
              'connectionId': options.positional(0, 'ID'),
              'path': options.positional(1, 'PATH'),
              'title': options.value('--title') ?? '',
            };
            options.done();
            result = await client.command('server-stream', request);
          case 'download-streamed':
            final request = {'bookId': options.positional(0, 'BOOK')};
            options.done();
            result = await client.command('book-download', request);
          case 'smb-check':
            if (options.value('--secret') != '-') {
              throw const FormatException(
                'smb-check reads the password from stdin: --secret -',
              );
            }
            final json = options.flag('--json');
            final engines = options.value('--engines');
            final request = <String, Object?>{
              'url': options.positional(0, 'URL'),
              'username': options.required('--user'),
              'requireEncryption': !options.flag('--no-encryption'),
              if (engines != null) 'engines': engines.split(','),
              'file': ?options.value('--sample'),
              'write': options.flag('--write'),
            };
            options.done();
            request['secret'] = await fromStdin(0);
            final report =
                await client.command('smb-check', request)
                    as Map<String, Object?>;
            if (report['ok'] != true) exitCode = 1;
            if (!json) {
              stdout.write(formatSmbCheck(report));
              return;
            }
            result = report;
        }
      case 'podcasts':
        if (args.isNotEmpty) {
          throw const FormatException('podcasts takes no arguments');
        }
        result = await client.command(command, {});
      case 'podcast-subscribe':
        final private = args.remove('--private');
        if (args.length != 1 || (private && args.single != '-')) {
          throw const FormatException(
            'Use podcast-subscribe LINK, or podcast-subscribe - --private '
            'with the link on stdin',
          );
        }
        final link = args.single == '-'
            ? stdin.readLineSync(encoding: utf8)?.trim() ?? ''
            : args.single;
        result = await client.command(command, {
          'link': link,
          'private': private,
        });
      case 'podcast-refresh':
        if (args.length > 1) {
          throw const FormatException('podcast-refresh takes an optional ID');
        }
        result = await client.command(command, {
          if (args.isNotEmpty) 'podcastId': args.single,
        });
      case 'podcast-auto':
        if (args.length != 2 || !{'on', 'off'}.contains(args[1])) {
          throw const FormatException('podcast-auto requires ID on|off');
        }
        result = await client.command(command, {
          'podcastId': args[0],
          'on': args[1] == 'on',
        });
      case 'podcast-episodes' || 'podcast-unsubscribe':
        if (args.length != 1) {
          throw FormatException('$command requires one podcast ID');
        }
        result = await client.command(command, {'podcastId': args.single});
      case 'podcast-import-opml':
        if (args.length != 1) {
          throw const FormatException('podcast-import-opml requires one FILE');
        }
        result = await client.command(command, {
          'text': await File(args.single).readAsString(),
        });
      case 'podcast-export-opml':
        if (args.length > 1) {
          throw const FormatException(
            'podcast-export-opml takes an optional FILE',
          );
        }
        final exported = await client.command(command, {}) as Map;
        if (args.isEmpty) {
          stdout.write(exported['opml']);
          return;
        }
        final file = File(args.single);
        await file.writeAsString(exported['opml'] as String);
        result = {'exported': file.absolute.path};
      case 'podcast-download':
        if (args.length != 1) {
          throw const FormatException('podcast-download requires EPISODE_ID');
        }
        result = await client.command(command, {'episodeId': args.single});
      case 'librivox-search':
        final options = _Options(args);
        final query = options.positional(0, 'QUERY')!;
        final author = options.flag('--author');
        final language = options.value('--language');
        final offset = options.value('--offset');
        options.done();
        result = await client.command(command, {
          'query': query,
          if (author) 'field': 'author',
          'language': ?language,
          if (offset != null)
            'offset':
                int.tryParse(offset) ??
                (throw const FormatException('--offset must be a number')),
        });
      case 'librivox-import':
        if (args.length != 1) {
          throw const FormatException('librivox-import requires one ID');
        }
        result = await client.command(command, {'id': args.single});
      case 'radio':
        if (args.isNotEmpty) {
          throw const FormatException('radio takes no arguments');
        }
        result = await client.command('radio-list', {});
      case 'radio-add':
        final options = _Options(args);
        final link = options.positional(0, 'LINK')!;
        final name = options.value('--name');
        final notFavorite = options.flag('--not-favorite');
        options.done();
        result = await client.command(command, {
          'link': link,
          'name': ?name,
          'favorite': !notFavorite,
        });
      case 'radio-import':
        if (args.length != 1) {
          throw const FormatException('radio-import requires one FILE');
        }
        result = await client.command(command, {
          'text': await File(args.single).readAsString(),
        });
      case 'radio-export':
        if (args.length > 1) {
          throw const FormatException('radio-export takes an optional FILE');
        }
        final exported = await client.command(command, {}) as Map;
        if (args.isEmpty) {
          stdout.write(exported['m3u']);
          return;
        }
        final file = File(args.single);
        await file.writeAsString(exported['m3u'] as String);
        result = {'exported': file.absolute.path};
      case 'radio-play' || 'radio-delete':
        if (args.length != 1) {
          throw FormatException('$command requires one station ID');
        }
        result = await client.command(command, {'stationId': args.single});
      case 'radio-stop' || 'radio-live':
        result = await client.command(command, {});
      case 'radio-rewind':
        final seconds = args.isEmpty ? 30 : int.tryParse(args.first);
        if (args.length > 1 || seconds == null) {
          throw const FormatException('Use radio-rewind [SECONDS]');
        }
        result = await client.command(command, {'seconds': seconds});
      case 'radio-favorite':
        if (args.length != 2 || !{'on', 'off'}.contains(args[1])) {
          throw const FormatException('Use radio-favorite ID on|off');
        }
        result = await client.command(command, {
          'stationId': args[0],
          'favorite': args[1] == 'on',
        });
      case 'radio-rename':
        if (args.length < 2) {
          throw const FormatException('Use radio-rename ID NAME');
        }
        result = await client.command(command, {
          'stationId': args.first,
          'name': args.skip(1).join(' '),
        });
      case 'radio-search':
        final options = _Options(args);
        final query = options.positional(0, 'QUERY')!;
        final field = options.value('--field');
        final offset = options.value('--offset');
        final https = options.flag('--https');
        final online = options.flag('--online');
        options.done();
        result = await client.command(command, {
          'query': query,
          'field': ?field,
          if (offset != null)
            'offset':
                int.tryParse(offset) ??
                (throw const FormatException('--offset must be a number')),
          'httpsOnly': https,
          'online': online,
        });
      case 'transcribe':
        final wait = args.remove('--wait');
        if (args.length > 1) {
          throw const FormatException('transcribe accepts one book ID');
        }
        result = await client.command(command, {
          if (args.isNotEmpty) 'bookId': args.single,
        });
        if (wait) {
          // Poll, so the app stays free to take transcribe-cancel meanwhile.
          var shown = -1;
          while (true) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
            final status = await client.command('transcribe-status') as Map;
            if (status['running'] != true) {
              result = status['last'];
              break;
            }
            if (status['track'] != shown) {
              shown = status['track'] as int;
              stderr.writeln(
                'Transcribing track ${shown + 1} of '
                '${status['tracks']}…',
              );
            }
          }
          if (result is Map && result['error'] != null) {
            throw StateError(result['error'] as String);
          }
        }
      case 'passage-index':
        final wait = args.remove('--wait');
        if (args.length > 1) {
          throw const FormatException('passage-index accepts one book ID');
        }
        result = await client.command(command, {
          if (args.isNotEmpty) 'bookId': args.single,
        });
        if (wait) {
          stderr.writeln('Indexing…');
          while (true) {
            await Future<void>.delayed(const Duration(milliseconds: 300));
            final status = await client.command('passage-index-status') as Map;
            if (status['running'] != true) {
              result = status['last'];
              break;
            }
          }
          if (result is Map && result['error'] != null) {
            throw StateError(result['error'] as String);
          }
        }
      case 'passage-search':
        String? take(String flag) {
          final at = args.indexOf(flag);
          if (at < 0) return null;
          if (at + 1 >= args.length) {
            throw FormatException('$flag needs a value');
          }
          final value = args[at + 1];
          args.removeRange(at, at + 2);
          return value;
        }
        final book = take('--book');
        final limit = take('--limit');
        if (args.isEmpty) {
          throw const FormatException('passage-search needs a query');
        }
        result = await client.command(command, {
          'query': args.join(' '),
          'bookId': ?book,
          if (limit != null)
            'limit':
                int.tryParse(limit) ??
                (throw const FormatException('--limit must be a number')),
        });
      case 'transcript':
        final at = args.indexOf('--search');
        String? search;
        if (at >= 0) {
          if (at + 1 >= args.length) {
            throw const FormatException('--search needs text');
          }
          search = args[at + 1];
          args.removeRange(at, at + 2);
        }
        if (args.length > 1) {
          throw const FormatException('transcript accepts one book ID');
        }
        result = await client.command(command, {
          if (args.isNotEmpty) 'bookId': args.single,
          'search': ?search,
        });
      case 'bookmark':
        result = await client.command(command, {
          if (args.isNotEmpty) 'title': args.join(' '),
        });
      default:
        throw FormatException('Unknown command: $command. Use --help.');
    }
    if (command == 'notes' && result is Map && result['markdown'] is String) {
      stdout.write(result['markdown']);
    } else {
      stdout.writeln(const JsonEncoder.withIndent('  ').convert(result));
    }
  } catch (error) {
    stderr.writeln('crisperplayer: $error');
    exitCode = 1;
  }
}

/// Minimal `--option value` / `--flag` / positional parser for one command.
class _Options {
  final List<String> _args;
  final _used = <int>{};
  _Options(List<String> args) : _args = List.of(args);

  String? value(String name) {
    final index = _args.indexOf(name);
    if (index < 0) return null;
    if (index + 1 >= _args.length) {
      throw FormatException('$name requires a value');
    }
    _used.addAll([index, index + 1]);
    return _args[index + 1];
  }

  String required(String name) =>
      value(name) ?? (throw FormatException('$name is required'));

  bool flag(String name) {
    final index = _args.indexOf(name);
    if (index < 0) return false;
    _used.add(index);
    return true;
  }

  String? positional(int n, String label, {bool optional = false}) {
    var seen = 0;
    for (var i = 0; i < _args.length; i++) {
      if (_args[i].startsWith('--')) {
        // Skip the option and, when it takes a value, that value.
        if (i + 1 < _args.length &&
            !_args[i + 1].startsWith('--') &&
            _valueOptions.contains(_args[i])) {
          i++;
        }
        continue;
      }
      if (seen++ == n) {
        _used.add(i);
        return _args[i];
      }
    }
    if (optional) return null;
    throw FormatException('$label is required');
  }

  /// Rejects unknown or misspelt arguments instead of ignoring them.
  void done() {
    final unused = [
      for (var i = 0; i < _args.length; i++)
        if (!_used.contains(i)) _args[i],
    ];
    if (unused.isNotEmpty) {
      throw FormatException('Unexpected arguments: ${unused.join(' ')}');
    }
  }

  static const _valueOptions = {
    '--language',
    '--field',
    '--offset',
    '--name',
    '--user',
    '--secret',
    '--2fa',
    '--smb-backend',
    '--host-key',
    '--title',
    '--author',
    '--engines',
    '--sample',
  };
}
