// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $BooksTable extends Books with TableInfo<$BooksTable, Book> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seriesMeta = const VerificationMeta('series');
  @override
  late final GeneratedColumn<String> series = GeneratedColumn<String>(
    'series',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _seriesOrderMeta = const VerificationMeta(
    'seriesOrder',
  );
  @override
  late final GeneratedColumn<double> seriesOrder = GeneratedColumn<double>(
    'series_order',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _collectionMeta = const VerificationMeta(
    'collection',
  );
  @override
  late final GeneratedColumn<String> collection = GeneratedColumn<String>(
    'collection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _playbackPreferencesJsonMeta =
      const VerificationMeta('playbackPreferencesJson');
  @override
  late final GeneratedColumn<String> playbackPreferencesJson =
      GeneratedColumn<String>(
        'playback_preferences_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('{}'),
      );
  static const VerificationMeta _mediaTypeMeta = const VerificationMeta(
    'mediaType',
  );
  @override
  late final GeneratedColumn<String> mediaType = GeneratedColumn<String>(
    'media_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('audiobook'),
  );
  static const VerificationMeta _albumArtistMeta = const VerificationMeta(
    'albumArtist',
  );
  @override
  late final GeneratedColumn<String> albumArtist = GeneratedColumn<String>(
    'album_artist',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _genreMeta = const VerificationMeta('genre');
  @override
  late final GeneratedColumn<String> genre = GeneratedColumn<String>(
    'genre',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<String> year = GeneratedColumn<String>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Unknown'),
  );
  static const VerificationMeta _coverPathMeta = const VerificationMeta(
    'coverPath',
  );
  @override
  late final GeneratedColumn<String> coverPath = GeneratedColumn<String>(
    'cover_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _filePathsJsonMeta = const VerificationMeta(
    'filePathsJson',
  );
  @override
  late final GeneratedColumn<String> filePathsJson = GeneratedColumn<String>(
    'file_paths_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalDurationMsMeta = const VerificationMeta(
    'totalDurationMs',
  );
  @override
  late final GeneratedColumn<int> totalDurationMs = GeneratedColumn<int>(
    'total_duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _addedAtMsMeta = const VerificationMeta(
    'addedAtMs',
  );
  @override
  late final GeneratedColumn<int> addedAtMs = GeneratedColumn<int>(
    'added_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastPlayedAtMsMeta = const VerificationMeta(
    'lastPlayedAtMs',
  );
  @override
  late final GeneratedColumn<int> lastPlayedAtMs = GeneratedColumn<int>(
    'last_played_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastPositionFilePathMeta =
      const VerificationMeta('lastPositionFilePath');
  @override
  late final GeneratedColumn<String> lastPositionFilePath =
      GeneratedColumn<String>(
        'last_position_file_path',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastPositionMsMeta = const VerificationMeta(
    'lastPositionMs',
  );
  @override
  late final GeneratedColumn<int> lastPositionMs = GeneratedColumn<int>(
    'last_position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalProgressMeta = const VerificationMeta(
    'totalProgress',
  );
  @override
  late final GeneratedColumn<double> totalProgress = GeneratedColumn<double>(
    'total_progress',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _finishedOverrideMeta = const VerificationMeta(
    'finishedOverride',
  );
  @override
  late final GeneratedColumn<bool> finishedOverride = GeneratedColumn<bool>(
    'finished_override',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("finished_override" IN (0, 1))',
    ),
  );
  static const VerificationMeta _isFinishedMeta = const VerificationMeta(
    'isFinished',
  );
  @override
  late final GeneratedColumn<bool> isFinished = GeneratedColumn<bool>(
    'is_finished',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_finished" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    series,
    seriesOrder,
    collection,
    playbackPreferencesJson,
    mediaType,
    albumArtist,
    genre,
    year,
    author,
    coverPath,
    filePathsJson,
    totalDurationMs,
    addedAtMs,
    lastPlayedAtMs,
    lastPositionFilePath,
    lastPositionMs,
    totalProgress,
    finishedOverride,
    isFinished,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'books';
  @override
  VerificationContext validateIntegrity(
    Insertable<Book> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('series')) {
      context.handle(
        _seriesMeta,
        series.isAcceptableOrUnknown(data['series']!, _seriesMeta),
      );
    }
    if (data.containsKey('series_order')) {
      context.handle(
        _seriesOrderMeta,
        seriesOrder.isAcceptableOrUnknown(
          data['series_order']!,
          _seriesOrderMeta,
        ),
      );
    }
    if (data.containsKey('collection')) {
      context.handle(
        _collectionMeta,
        collection.isAcceptableOrUnknown(data['collection']!, _collectionMeta),
      );
    }
    if (data.containsKey('playback_preferences_json')) {
      context.handle(
        _playbackPreferencesJsonMeta,
        playbackPreferencesJson.isAcceptableOrUnknown(
          data['playback_preferences_json']!,
          _playbackPreferencesJsonMeta,
        ),
      );
    }
    if (data.containsKey('media_type')) {
      context.handle(
        _mediaTypeMeta,
        mediaType.isAcceptableOrUnknown(data['media_type']!, _mediaTypeMeta),
      );
    }
    if (data.containsKey('album_artist')) {
      context.handle(
        _albumArtistMeta,
        albumArtist.isAcceptableOrUnknown(
          data['album_artist']!,
          _albumArtistMeta,
        ),
      );
    }
    if (data.containsKey('genre')) {
      context.handle(
        _genreMeta,
        genre.isAcceptableOrUnknown(data['genre']!, _genreMeta),
      );
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('cover_path')) {
      context.handle(
        _coverPathMeta,
        coverPath.isAcceptableOrUnknown(data['cover_path']!, _coverPathMeta),
      );
    }
    if (data.containsKey('file_paths_json')) {
      context.handle(
        _filePathsJsonMeta,
        filePathsJson.isAcceptableOrUnknown(
          data['file_paths_json']!,
          _filePathsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_filePathsJsonMeta);
    }
    if (data.containsKey('total_duration_ms')) {
      context.handle(
        _totalDurationMsMeta,
        totalDurationMs.isAcceptableOrUnknown(
          data['total_duration_ms']!,
          _totalDurationMsMeta,
        ),
      );
    }
    if (data.containsKey('added_at_ms')) {
      context.handle(
        _addedAtMsMeta,
        addedAtMs.isAcceptableOrUnknown(data['added_at_ms']!, _addedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMsMeta);
    }
    if (data.containsKey('last_played_at_ms')) {
      context.handle(
        _lastPlayedAtMsMeta,
        lastPlayedAtMs.isAcceptableOrUnknown(
          data['last_played_at_ms']!,
          _lastPlayedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('last_position_file_path')) {
      context.handle(
        _lastPositionFilePathMeta,
        lastPositionFilePath.isAcceptableOrUnknown(
          data['last_position_file_path']!,
          _lastPositionFilePathMeta,
        ),
      );
    }
    if (data.containsKey('last_position_ms')) {
      context.handle(
        _lastPositionMsMeta,
        lastPositionMs.isAcceptableOrUnknown(
          data['last_position_ms']!,
          _lastPositionMsMeta,
        ),
      );
    }
    if (data.containsKey('total_progress')) {
      context.handle(
        _totalProgressMeta,
        totalProgress.isAcceptableOrUnknown(
          data['total_progress']!,
          _totalProgressMeta,
        ),
      );
    }
    if (data.containsKey('finished_override')) {
      context.handle(
        _finishedOverrideMeta,
        finishedOverride.isAcceptableOrUnknown(
          data['finished_override']!,
          _finishedOverrideMeta,
        ),
      );
    }
    if (data.containsKey('is_finished')) {
      context.handle(
        _isFinishedMeta,
        isFinished.isAcceptableOrUnknown(data['is_finished']!, _isFinishedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Book map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Book(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      series: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series'],
      )!,
      seriesOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}series_order'],
      ),
      collection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection'],
      )!,
      playbackPreferencesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}playback_preferences_json'],
      )!,
      mediaType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_type'],
      )!,
      albumArtist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album_artist'],
      )!,
      genre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre'],
      )!,
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}year'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      )!,
      coverPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_path'],
      )!,
      filePathsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_paths_json'],
      )!,
      totalDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_duration_ms'],
      )!,
      addedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at_ms'],
      )!,
      lastPlayedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_played_at_ms'],
      ),
      lastPositionFilePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_position_file_path'],
      ),
      lastPositionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_position_ms'],
      )!,
      totalProgress: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_progress'],
      )!,
      finishedOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}finished_override'],
      ),
      isFinished: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_finished'],
      )!,
    );
  }

  @override
  $BooksTable createAlias(String alias) {
    return $BooksTable(attachedDatabase, alias);
  }
}

class Book extends DataClass implements Insertable<Book> {
  final String id;
  final String title;
  final String series;
  final double? seriesOrder;
  final String collection;
  final String playbackPreferencesJson;

  /// 'audiobook' or 'music'. Long-form resume, chapters, bookmarks and the
  /// Return Trail apply to audiobooks; music uses track navigation and an
  /// optional shuffle/repeat album queue instead.
  final String mediaType;

  /// Album artist for grouping music. Falls back to [author] when empty.
  final String albumArtist;
  final String genre;
  final String year;
  final String author;
  final String coverPath;
  final String filePathsJson;
  final int totalDurationMs;
  final int addedAtMs;
  final int? lastPlayedAtMs;
  final String? lastPositionFilePath;
  final int lastPositionMs;
  final double totalProgress;
  final bool? finishedOverride;
  final bool isFinished;
  const Book({
    required this.id,
    required this.title,
    required this.series,
    this.seriesOrder,
    required this.collection,
    required this.playbackPreferencesJson,
    required this.mediaType,
    required this.albumArtist,
    required this.genre,
    required this.year,
    required this.author,
    required this.coverPath,
    required this.filePathsJson,
    required this.totalDurationMs,
    required this.addedAtMs,
    this.lastPlayedAtMs,
    this.lastPositionFilePath,
    required this.lastPositionMs,
    required this.totalProgress,
    this.finishedOverride,
    required this.isFinished,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['series'] = Variable<String>(series);
    if (!nullToAbsent || seriesOrder != null) {
      map['series_order'] = Variable<double>(seriesOrder);
    }
    map['collection'] = Variable<String>(collection);
    map['playback_preferences_json'] = Variable<String>(
      playbackPreferencesJson,
    );
    map['media_type'] = Variable<String>(mediaType);
    map['album_artist'] = Variable<String>(albumArtist);
    map['genre'] = Variable<String>(genre);
    map['year'] = Variable<String>(year);
    map['author'] = Variable<String>(author);
    map['cover_path'] = Variable<String>(coverPath);
    map['file_paths_json'] = Variable<String>(filePathsJson);
    map['total_duration_ms'] = Variable<int>(totalDurationMs);
    map['added_at_ms'] = Variable<int>(addedAtMs);
    if (!nullToAbsent || lastPlayedAtMs != null) {
      map['last_played_at_ms'] = Variable<int>(lastPlayedAtMs);
    }
    if (!nullToAbsent || lastPositionFilePath != null) {
      map['last_position_file_path'] = Variable<String>(lastPositionFilePath);
    }
    map['last_position_ms'] = Variable<int>(lastPositionMs);
    map['total_progress'] = Variable<double>(totalProgress);
    if (!nullToAbsent || finishedOverride != null) {
      map['finished_override'] = Variable<bool>(finishedOverride);
    }
    map['is_finished'] = Variable<bool>(isFinished);
    return map;
  }

  BooksCompanion toCompanion(bool nullToAbsent) {
    return BooksCompanion(
      id: Value(id),
      title: Value(title),
      series: Value(series),
      seriesOrder: seriesOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesOrder),
      collection: Value(collection),
      playbackPreferencesJson: Value(playbackPreferencesJson),
      mediaType: Value(mediaType),
      albumArtist: Value(albumArtist),
      genre: Value(genre),
      year: Value(year),
      author: Value(author),
      coverPath: Value(coverPath),
      filePathsJson: Value(filePathsJson),
      totalDurationMs: Value(totalDurationMs),
      addedAtMs: Value(addedAtMs),
      lastPlayedAtMs: lastPlayedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayedAtMs),
      lastPositionFilePath: lastPositionFilePath == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPositionFilePath),
      lastPositionMs: Value(lastPositionMs),
      totalProgress: Value(totalProgress),
      finishedOverride: finishedOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedOverride),
      isFinished: Value(isFinished),
    );
  }

  factory Book.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Book(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      series: serializer.fromJson<String>(json['series']),
      seriesOrder: serializer.fromJson<double?>(json['seriesOrder']),
      collection: serializer.fromJson<String>(json['collection']),
      playbackPreferencesJson: serializer.fromJson<String>(
        json['playbackPreferencesJson'],
      ),
      mediaType: serializer.fromJson<String>(json['mediaType']),
      albumArtist: serializer.fromJson<String>(json['albumArtist']),
      genre: serializer.fromJson<String>(json['genre']),
      year: serializer.fromJson<String>(json['year']),
      author: serializer.fromJson<String>(json['author']),
      coverPath: serializer.fromJson<String>(json['coverPath']),
      filePathsJson: serializer.fromJson<String>(json['filePathsJson']),
      totalDurationMs: serializer.fromJson<int>(json['totalDurationMs']),
      addedAtMs: serializer.fromJson<int>(json['addedAtMs']),
      lastPlayedAtMs: serializer.fromJson<int?>(json['lastPlayedAtMs']),
      lastPositionFilePath: serializer.fromJson<String?>(
        json['lastPositionFilePath'],
      ),
      lastPositionMs: serializer.fromJson<int>(json['lastPositionMs']),
      totalProgress: serializer.fromJson<double>(json['totalProgress']),
      finishedOverride: serializer.fromJson<bool?>(json['finishedOverride']),
      isFinished: serializer.fromJson<bool>(json['isFinished']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'series': serializer.toJson<String>(series),
      'seriesOrder': serializer.toJson<double?>(seriesOrder),
      'collection': serializer.toJson<String>(collection),
      'playbackPreferencesJson': serializer.toJson<String>(
        playbackPreferencesJson,
      ),
      'mediaType': serializer.toJson<String>(mediaType),
      'albumArtist': serializer.toJson<String>(albumArtist),
      'genre': serializer.toJson<String>(genre),
      'year': serializer.toJson<String>(year),
      'author': serializer.toJson<String>(author),
      'coverPath': serializer.toJson<String>(coverPath),
      'filePathsJson': serializer.toJson<String>(filePathsJson),
      'totalDurationMs': serializer.toJson<int>(totalDurationMs),
      'addedAtMs': serializer.toJson<int>(addedAtMs),
      'lastPlayedAtMs': serializer.toJson<int?>(lastPlayedAtMs),
      'lastPositionFilePath': serializer.toJson<String?>(lastPositionFilePath),
      'lastPositionMs': serializer.toJson<int>(lastPositionMs),
      'totalProgress': serializer.toJson<double>(totalProgress),
      'finishedOverride': serializer.toJson<bool?>(finishedOverride),
      'isFinished': serializer.toJson<bool>(isFinished),
    };
  }

  Book copyWith({
    String? id,
    String? title,
    String? series,
    Value<double?> seriesOrder = const Value.absent(),
    String? collection,
    String? playbackPreferencesJson,
    String? mediaType,
    String? albumArtist,
    String? genre,
    String? year,
    String? author,
    String? coverPath,
    String? filePathsJson,
    int? totalDurationMs,
    int? addedAtMs,
    Value<int?> lastPlayedAtMs = const Value.absent(),
    Value<String?> lastPositionFilePath = const Value.absent(),
    int? lastPositionMs,
    double? totalProgress,
    Value<bool?> finishedOverride = const Value.absent(),
    bool? isFinished,
  }) => Book(
    id: id ?? this.id,
    title: title ?? this.title,
    series: series ?? this.series,
    seriesOrder: seriesOrder.present ? seriesOrder.value : this.seriesOrder,
    collection: collection ?? this.collection,
    playbackPreferencesJson:
        playbackPreferencesJson ?? this.playbackPreferencesJson,
    mediaType: mediaType ?? this.mediaType,
    albumArtist: albumArtist ?? this.albumArtist,
    genre: genre ?? this.genre,
    year: year ?? this.year,
    author: author ?? this.author,
    coverPath: coverPath ?? this.coverPath,
    filePathsJson: filePathsJson ?? this.filePathsJson,
    totalDurationMs: totalDurationMs ?? this.totalDurationMs,
    addedAtMs: addedAtMs ?? this.addedAtMs,
    lastPlayedAtMs: lastPlayedAtMs.present
        ? lastPlayedAtMs.value
        : this.lastPlayedAtMs,
    lastPositionFilePath: lastPositionFilePath.present
        ? lastPositionFilePath.value
        : this.lastPositionFilePath,
    lastPositionMs: lastPositionMs ?? this.lastPositionMs,
    totalProgress: totalProgress ?? this.totalProgress,
    finishedOverride: finishedOverride.present
        ? finishedOverride.value
        : this.finishedOverride,
    isFinished: isFinished ?? this.isFinished,
  );
  Book copyWithCompanion(BooksCompanion data) {
    return Book(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      series: data.series.present ? data.series.value : this.series,
      seriesOrder: data.seriesOrder.present
          ? data.seriesOrder.value
          : this.seriesOrder,
      collection: data.collection.present
          ? data.collection.value
          : this.collection,
      playbackPreferencesJson: data.playbackPreferencesJson.present
          ? data.playbackPreferencesJson.value
          : this.playbackPreferencesJson,
      mediaType: data.mediaType.present ? data.mediaType.value : this.mediaType,
      albumArtist: data.albumArtist.present
          ? data.albumArtist.value
          : this.albumArtist,
      genre: data.genre.present ? data.genre.value : this.genre,
      year: data.year.present ? data.year.value : this.year,
      author: data.author.present ? data.author.value : this.author,
      coverPath: data.coverPath.present ? data.coverPath.value : this.coverPath,
      filePathsJson: data.filePathsJson.present
          ? data.filePathsJson.value
          : this.filePathsJson,
      totalDurationMs: data.totalDurationMs.present
          ? data.totalDurationMs.value
          : this.totalDurationMs,
      addedAtMs: data.addedAtMs.present ? data.addedAtMs.value : this.addedAtMs,
      lastPlayedAtMs: data.lastPlayedAtMs.present
          ? data.lastPlayedAtMs.value
          : this.lastPlayedAtMs,
      lastPositionFilePath: data.lastPositionFilePath.present
          ? data.lastPositionFilePath.value
          : this.lastPositionFilePath,
      lastPositionMs: data.lastPositionMs.present
          ? data.lastPositionMs.value
          : this.lastPositionMs,
      totalProgress: data.totalProgress.present
          ? data.totalProgress.value
          : this.totalProgress,
      finishedOverride: data.finishedOverride.present
          ? data.finishedOverride.value
          : this.finishedOverride,
      isFinished: data.isFinished.present
          ? data.isFinished.value
          : this.isFinished,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Book(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('series: $series, ')
          ..write('seriesOrder: $seriesOrder, ')
          ..write('collection: $collection, ')
          ..write('playbackPreferencesJson: $playbackPreferencesJson, ')
          ..write('mediaType: $mediaType, ')
          ..write('albumArtist: $albumArtist, ')
          ..write('genre: $genre, ')
          ..write('year: $year, ')
          ..write('author: $author, ')
          ..write('coverPath: $coverPath, ')
          ..write('filePathsJson: $filePathsJson, ')
          ..write('totalDurationMs: $totalDurationMs, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('lastPlayedAtMs: $lastPlayedAtMs, ')
          ..write('lastPositionFilePath: $lastPositionFilePath, ')
          ..write('lastPositionMs: $lastPositionMs, ')
          ..write('totalProgress: $totalProgress, ')
          ..write('finishedOverride: $finishedOverride, ')
          ..write('isFinished: $isFinished')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    title,
    series,
    seriesOrder,
    collection,
    playbackPreferencesJson,
    mediaType,
    albumArtist,
    genre,
    year,
    author,
    coverPath,
    filePathsJson,
    totalDurationMs,
    addedAtMs,
    lastPlayedAtMs,
    lastPositionFilePath,
    lastPositionMs,
    totalProgress,
    finishedOverride,
    isFinished,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Book &&
          other.id == this.id &&
          other.title == this.title &&
          other.series == this.series &&
          other.seriesOrder == this.seriesOrder &&
          other.collection == this.collection &&
          other.playbackPreferencesJson == this.playbackPreferencesJson &&
          other.mediaType == this.mediaType &&
          other.albumArtist == this.albumArtist &&
          other.genre == this.genre &&
          other.year == this.year &&
          other.author == this.author &&
          other.coverPath == this.coverPath &&
          other.filePathsJson == this.filePathsJson &&
          other.totalDurationMs == this.totalDurationMs &&
          other.addedAtMs == this.addedAtMs &&
          other.lastPlayedAtMs == this.lastPlayedAtMs &&
          other.lastPositionFilePath == this.lastPositionFilePath &&
          other.lastPositionMs == this.lastPositionMs &&
          other.totalProgress == this.totalProgress &&
          other.finishedOverride == this.finishedOverride &&
          other.isFinished == this.isFinished);
}

class BooksCompanion extends UpdateCompanion<Book> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> series;
  final Value<double?> seriesOrder;
  final Value<String> collection;
  final Value<String> playbackPreferencesJson;
  final Value<String> mediaType;
  final Value<String> albumArtist;
  final Value<String> genre;
  final Value<String> year;
  final Value<String> author;
  final Value<String> coverPath;
  final Value<String> filePathsJson;
  final Value<int> totalDurationMs;
  final Value<int> addedAtMs;
  final Value<int?> lastPlayedAtMs;
  final Value<String?> lastPositionFilePath;
  final Value<int> lastPositionMs;
  final Value<double> totalProgress;
  final Value<bool?> finishedOverride;
  final Value<bool> isFinished;
  final Value<int> rowid;
  const BooksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.series = const Value.absent(),
    this.seriesOrder = const Value.absent(),
    this.collection = const Value.absent(),
    this.playbackPreferencesJson = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.albumArtist = const Value.absent(),
    this.genre = const Value.absent(),
    this.year = const Value.absent(),
    this.author = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.filePathsJson = const Value.absent(),
    this.totalDurationMs = const Value.absent(),
    this.addedAtMs = const Value.absent(),
    this.lastPlayedAtMs = const Value.absent(),
    this.lastPositionFilePath = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    this.totalProgress = const Value.absent(),
    this.finishedOverride = const Value.absent(),
    this.isFinished = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BooksCompanion.insert({
    required String id,
    required String title,
    this.series = const Value.absent(),
    this.seriesOrder = const Value.absent(),
    this.collection = const Value.absent(),
    this.playbackPreferencesJson = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.albumArtist = const Value.absent(),
    this.genre = const Value.absent(),
    this.year = const Value.absent(),
    this.author = const Value.absent(),
    this.coverPath = const Value.absent(),
    required String filePathsJson,
    this.totalDurationMs = const Value.absent(),
    required int addedAtMs,
    this.lastPlayedAtMs = const Value.absent(),
    this.lastPositionFilePath = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    this.totalProgress = const Value.absent(),
    this.finishedOverride = const Value.absent(),
    this.isFinished = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       filePathsJson = Value(filePathsJson),
       addedAtMs = Value(addedAtMs);
  static Insertable<Book> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? series,
    Expression<double>? seriesOrder,
    Expression<String>? collection,
    Expression<String>? playbackPreferencesJson,
    Expression<String>? mediaType,
    Expression<String>? albumArtist,
    Expression<String>? genre,
    Expression<String>? year,
    Expression<String>? author,
    Expression<String>? coverPath,
    Expression<String>? filePathsJson,
    Expression<int>? totalDurationMs,
    Expression<int>? addedAtMs,
    Expression<int>? lastPlayedAtMs,
    Expression<String>? lastPositionFilePath,
    Expression<int>? lastPositionMs,
    Expression<double>? totalProgress,
    Expression<bool>? finishedOverride,
    Expression<bool>? isFinished,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (series != null) 'series': series,
      if (seriesOrder != null) 'series_order': seriesOrder,
      if (collection != null) 'collection': collection,
      if (playbackPreferencesJson != null)
        'playback_preferences_json': playbackPreferencesJson,
      if (mediaType != null) 'media_type': mediaType,
      if (albumArtist != null) 'album_artist': albumArtist,
      if (genre != null) 'genre': genre,
      if (year != null) 'year': year,
      if (author != null) 'author': author,
      if (coverPath != null) 'cover_path': coverPath,
      if (filePathsJson != null) 'file_paths_json': filePathsJson,
      if (totalDurationMs != null) 'total_duration_ms': totalDurationMs,
      if (addedAtMs != null) 'added_at_ms': addedAtMs,
      if (lastPlayedAtMs != null) 'last_played_at_ms': lastPlayedAtMs,
      if (lastPositionFilePath != null)
        'last_position_file_path': lastPositionFilePath,
      if (lastPositionMs != null) 'last_position_ms': lastPositionMs,
      if (totalProgress != null) 'total_progress': totalProgress,
      if (finishedOverride != null) 'finished_override': finishedOverride,
      if (isFinished != null) 'is_finished': isFinished,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BooksCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? series,
    Value<double?>? seriesOrder,
    Value<String>? collection,
    Value<String>? playbackPreferencesJson,
    Value<String>? mediaType,
    Value<String>? albumArtist,
    Value<String>? genre,
    Value<String>? year,
    Value<String>? author,
    Value<String>? coverPath,
    Value<String>? filePathsJson,
    Value<int>? totalDurationMs,
    Value<int>? addedAtMs,
    Value<int?>? lastPlayedAtMs,
    Value<String?>? lastPositionFilePath,
    Value<int>? lastPositionMs,
    Value<double>? totalProgress,
    Value<bool?>? finishedOverride,
    Value<bool>? isFinished,
    Value<int>? rowid,
  }) {
    return BooksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      series: series ?? this.series,
      seriesOrder: seriesOrder ?? this.seriesOrder,
      collection: collection ?? this.collection,
      playbackPreferencesJson:
          playbackPreferencesJson ?? this.playbackPreferencesJson,
      mediaType: mediaType ?? this.mediaType,
      albumArtist: albumArtist ?? this.albumArtist,
      genre: genre ?? this.genre,
      year: year ?? this.year,
      author: author ?? this.author,
      coverPath: coverPath ?? this.coverPath,
      filePathsJson: filePathsJson ?? this.filePathsJson,
      totalDurationMs: totalDurationMs ?? this.totalDurationMs,
      addedAtMs: addedAtMs ?? this.addedAtMs,
      lastPlayedAtMs: lastPlayedAtMs ?? this.lastPlayedAtMs,
      lastPositionFilePath: lastPositionFilePath ?? this.lastPositionFilePath,
      lastPositionMs: lastPositionMs ?? this.lastPositionMs,
      totalProgress: totalProgress ?? this.totalProgress,
      finishedOverride: finishedOverride ?? this.finishedOverride,
      isFinished: isFinished ?? this.isFinished,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (series.present) {
      map['series'] = Variable<String>(series.value);
    }
    if (seriesOrder.present) {
      map['series_order'] = Variable<double>(seriesOrder.value);
    }
    if (collection.present) {
      map['collection'] = Variable<String>(collection.value);
    }
    if (playbackPreferencesJson.present) {
      map['playback_preferences_json'] = Variable<String>(
        playbackPreferencesJson.value,
      );
    }
    if (mediaType.present) {
      map['media_type'] = Variable<String>(mediaType.value);
    }
    if (albumArtist.present) {
      map['album_artist'] = Variable<String>(albumArtist.value);
    }
    if (genre.present) {
      map['genre'] = Variable<String>(genre.value);
    }
    if (year.present) {
      map['year'] = Variable<String>(year.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (coverPath.present) {
      map['cover_path'] = Variable<String>(coverPath.value);
    }
    if (filePathsJson.present) {
      map['file_paths_json'] = Variable<String>(filePathsJson.value);
    }
    if (totalDurationMs.present) {
      map['total_duration_ms'] = Variable<int>(totalDurationMs.value);
    }
    if (addedAtMs.present) {
      map['added_at_ms'] = Variable<int>(addedAtMs.value);
    }
    if (lastPlayedAtMs.present) {
      map['last_played_at_ms'] = Variable<int>(lastPlayedAtMs.value);
    }
    if (lastPositionFilePath.present) {
      map['last_position_file_path'] = Variable<String>(
        lastPositionFilePath.value,
      );
    }
    if (lastPositionMs.present) {
      map['last_position_ms'] = Variable<int>(lastPositionMs.value);
    }
    if (totalProgress.present) {
      map['total_progress'] = Variable<double>(totalProgress.value);
    }
    if (finishedOverride.present) {
      map['finished_override'] = Variable<bool>(finishedOverride.value);
    }
    if (isFinished.present) {
      map['is_finished'] = Variable<bool>(isFinished.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BooksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('series: $series, ')
          ..write('seriesOrder: $seriesOrder, ')
          ..write('collection: $collection, ')
          ..write('playbackPreferencesJson: $playbackPreferencesJson, ')
          ..write('mediaType: $mediaType, ')
          ..write('albumArtist: $albumArtist, ')
          ..write('genre: $genre, ')
          ..write('year: $year, ')
          ..write('author: $author, ')
          ..write('coverPath: $coverPath, ')
          ..write('filePathsJson: $filePathsJson, ')
          ..write('totalDurationMs: $totalDurationMs, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('lastPlayedAtMs: $lastPlayedAtMs, ')
          ..write('lastPositionFilePath: $lastPositionFilePath, ')
          ..write('lastPositionMs: $lastPositionMs, ')
          ..write('totalProgress: $totalProgress, ')
          ..write('finishedOverride: $finishedOverride, ')
          ..write('isFinished: $isFinished, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BookTracksTable extends BookTracks
    with TableInfo<$BookTracksTable, BookTrack> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookTracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _trackIndexMeta = const VerificationMeta(
    'trackIndex',
  );
  @override
  late final GeneratedColumn<int> trackIndex = GeneratedColumn<int>(
    'track_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackTitleMeta = const VerificationMeta(
    'trackTitle',
  );
  @override
  late final GeneratedColumn<String> trackTitle = GeneratedColumn<String>(
    'track_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackNumberMeta = const VerificationMeta(
    'trackNumber',
  );
  @override
  late final GeneratedColumn<int> trackNumber = GeneratedColumn<int>(
    'track_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _discNumberMeta = const VerificationMeta(
    'discNumber',
  );
  @override
  late final GeneratedColumn<int> discNumber = GeneratedColumn<int>(
    'disc_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    bookId,
    trackIndex,
    filePath,
    trackTitle,
    trackNumber,
    discNumber,
    durationMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'book_tracks';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookTrack> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('track_index')) {
      context.handle(
        _trackIndexMeta,
        trackIndex.isAcceptableOrUnknown(data['track_index']!, _trackIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_trackIndexMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('track_title')) {
      context.handle(
        _trackTitleMeta,
        trackTitle.isAcceptableOrUnknown(data['track_title']!, _trackTitleMeta),
      );
    }
    if (data.containsKey('track_number')) {
      context.handle(
        _trackNumberMeta,
        trackNumber.isAcceptableOrUnknown(
          data['track_number']!,
          _trackNumberMeta,
        ),
      );
    }
    if (data.containsKey('disc_number')) {
      context.handle(
        _discNumberMeta,
        discNumber.isAcceptableOrUnknown(data['disc_number']!, _discNumberMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId, trackIndex};
  @override
  BookTrack map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookTrack(
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      trackIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_index'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      trackTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_title'],
      ),
      trackNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_number'],
      ),
      discNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}disc_number'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
    );
  }

  @override
  $BookTracksTable createAlias(String alias) {
    return $BookTracksTable(attachedDatabase, alias);
  }
}

class BookTrack extends DataClass implements Insertable<BookTrack> {
  final String bookId;
  final int trackIndex;
  final String filePath;

  /// Human-readable song title for music; audiobooks use chapters instead.
  final String? trackTitle;
  final int? trackNumber;
  final int? discNumber;
  final int? durationMs;
  const BookTrack({
    required this.bookId,
    required this.trackIndex,
    required this.filePath,
    this.trackTitle,
    this.trackNumber,
    this.discNumber,
    this.durationMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['track_index'] = Variable<int>(trackIndex);
    map['file_path'] = Variable<String>(filePath);
    if (!nullToAbsent || trackTitle != null) {
      map['track_title'] = Variable<String>(trackTitle);
    }
    if (!nullToAbsent || trackNumber != null) {
      map['track_number'] = Variable<int>(trackNumber);
    }
    if (!nullToAbsent || discNumber != null) {
      map['disc_number'] = Variable<int>(discNumber);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    return map;
  }

  BookTracksCompanion toCompanion(bool nullToAbsent) {
    return BookTracksCompanion(
      bookId: Value(bookId),
      trackIndex: Value(trackIndex),
      filePath: Value(filePath),
      trackTitle: trackTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(trackTitle),
      trackNumber: trackNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(trackNumber),
      discNumber: discNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(discNumber),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
    );
  }

  factory BookTrack.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookTrack(
      bookId: serializer.fromJson<String>(json['bookId']),
      trackIndex: serializer.fromJson<int>(json['trackIndex']),
      filePath: serializer.fromJson<String>(json['filePath']),
      trackTitle: serializer.fromJson<String?>(json['trackTitle']),
      trackNumber: serializer.fromJson<int?>(json['trackNumber']),
      discNumber: serializer.fromJson<int?>(json['discNumber']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bookId': serializer.toJson<String>(bookId),
      'trackIndex': serializer.toJson<int>(trackIndex),
      'filePath': serializer.toJson<String>(filePath),
      'trackTitle': serializer.toJson<String?>(trackTitle),
      'trackNumber': serializer.toJson<int?>(trackNumber),
      'discNumber': serializer.toJson<int?>(discNumber),
      'durationMs': serializer.toJson<int?>(durationMs),
    };
  }

  BookTrack copyWith({
    String? bookId,
    int? trackIndex,
    String? filePath,
    Value<String?> trackTitle = const Value.absent(),
    Value<int?> trackNumber = const Value.absent(),
    Value<int?> discNumber = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
  }) => BookTrack(
    bookId: bookId ?? this.bookId,
    trackIndex: trackIndex ?? this.trackIndex,
    filePath: filePath ?? this.filePath,
    trackTitle: trackTitle.present ? trackTitle.value : this.trackTitle,
    trackNumber: trackNumber.present ? trackNumber.value : this.trackNumber,
    discNumber: discNumber.present ? discNumber.value : this.discNumber,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
  );
  BookTrack copyWithCompanion(BookTracksCompanion data) {
    return BookTrack(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      trackIndex: data.trackIndex.present
          ? data.trackIndex.value
          : this.trackIndex,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      trackTitle: data.trackTitle.present
          ? data.trackTitle.value
          : this.trackTitle,
      trackNumber: data.trackNumber.present
          ? data.trackNumber.value
          : this.trackNumber,
      discNumber: data.discNumber.present
          ? data.discNumber.value
          : this.discNumber,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookTrack(')
          ..write('bookId: $bookId, ')
          ..write('trackIndex: $trackIndex, ')
          ..write('filePath: $filePath, ')
          ..write('trackTitle: $trackTitle, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('discNumber: $discNumber, ')
          ..write('durationMs: $durationMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    bookId,
    trackIndex,
    filePath,
    trackTitle,
    trackNumber,
    discNumber,
    durationMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookTrack &&
          other.bookId == this.bookId &&
          other.trackIndex == this.trackIndex &&
          other.filePath == this.filePath &&
          other.trackTitle == this.trackTitle &&
          other.trackNumber == this.trackNumber &&
          other.discNumber == this.discNumber &&
          other.durationMs == this.durationMs);
}

class BookTracksCompanion extends UpdateCompanion<BookTrack> {
  final Value<String> bookId;
  final Value<int> trackIndex;
  final Value<String> filePath;
  final Value<String?> trackTitle;
  final Value<int?> trackNumber;
  final Value<int?> discNumber;
  final Value<int?> durationMs;
  final Value<int> rowid;
  const BookTracksCompanion({
    this.bookId = const Value.absent(),
    this.trackIndex = const Value.absent(),
    this.filePath = const Value.absent(),
    this.trackTitle = const Value.absent(),
    this.trackNumber = const Value.absent(),
    this.discNumber = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BookTracksCompanion.insert({
    required String bookId,
    required int trackIndex,
    required String filePath,
    this.trackTitle = const Value.absent(),
    this.trackNumber = const Value.absent(),
    this.discNumber = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : bookId = Value(bookId),
       trackIndex = Value(trackIndex),
       filePath = Value(filePath);
  static Insertable<BookTrack> custom({
    Expression<String>? bookId,
    Expression<int>? trackIndex,
    Expression<String>? filePath,
    Expression<String>? trackTitle,
    Expression<int>? trackNumber,
    Expression<int>? discNumber,
    Expression<int>? durationMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (trackIndex != null) 'track_index': trackIndex,
      if (filePath != null) 'file_path': filePath,
      if (trackTitle != null) 'track_title': trackTitle,
      if (trackNumber != null) 'track_number': trackNumber,
      if (discNumber != null) 'disc_number': discNumber,
      if (durationMs != null) 'duration_ms': durationMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BookTracksCompanion copyWith({
    Value<String>? bookId,
    Value<int>? trackIndex,
    Value<String>? filePath,
    Value<String?>? trackTitle,
    Value<int?>? trackNumber,
    Value<int?>? discNumber,
    Value<int?>? durationMs,
    Value<int>? rowid,
  }) {
    return BookTracksCompanion(
      bookId: bookId ?? this.bookId,
      trackIndex: trackIndex ?? this.trackIndex,
      filePath: filePath ?? this.filePath,
      trackTitle: trackTitle ?? this.trackTitle,
      trackNumber: trackNumber ?? this.trackNumber,
      discNumber: discNumber ?? this.discNumber,
      durationMs: durationMs ?? this.durationMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (trackIndex.present) {
      map['track_index'] = Variable<int>(trackIndex.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (trackTitle.present) {
      map['track_title'] = Variable<String>(trackTitle.value);
    }
    if (trackNumber.present) {
      map['track_number'] = Variable<int>(trackNumber.value);
    }
    if (discNumber.present) {
      map['disc_number'] = Variable<int>(discNumber.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookTracksCompanion(')
          ..write('bookId: $bookId, ')
          ..write('trackIndex: $trackIndex, ')
          ..write('filePath: $filePath, ')
          ..write('trackTitle: $trackTitle, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('discNumber: $discNumber, ')
          ..write('durationMs: $durationMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChaptersTable extends Chapters with TableInfo<$ChaptersTable, Chapter> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChaptersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackIndexMeta = const VerificationMeta(
    'trackIndex',
  );
  @override
  late final GeneratedColumn<int> trackIndex = GeneratedColumn<int>(
    'track_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    title,
    startMs,
    endMs,
    filePath,
    trackIndex,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chapters';
  @override
  VerificationContext validateIntegrity(
    Insertable<Chapter> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endMsMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    }
    if (data.containsKey('track_index')) {
      context.handle(
        _trackIndexMeta,
        trackIndex.isAcceptableOrUnknown(data['track_index']!, _trackIndexMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Chapter map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Chapter(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      ),
      trackIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_index'],
      )!,
    );
  }

  @override
  $ChaptersTable createAlias(String alias) {
    return $ChaptersTable(attachedDatabase, alias);
  }
}

class Chapter extends DataClass implements Insertable<Chapter> {
  final String id;
  final String bookId;
  final String title;
  final int startMs;
  final int endMs;
  final String? filePath;
  final int trackIndex;
  const Chapter({
    required this.id,
    required this.bookId,
    required this.title,
    required this.startMs,
    required this.endMs,
    this.filePath,
    required this.trackIndex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['title'] = Variable<String>(title);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    if (!nullToAbsent || filePath != null) {
      map['file_path'] = Variable<String>(filePath);
    }
    map['track_index'] = Variable<int>(trackIndex);
    return map;
  }

  ChaptersCompanion toCompanion(bool nullToAbsent) {
    return ChaptersCompanion(
      id: Value(id),
      bookId: Value(bookId),
      title: Value(title),
      startMs: Value(startMs),
      endMs: Value(endMs),
      filePath: filePath == null && nullToAbsent
          ? const Value.absent()
          : Value(filePath),
      trackIndex: Value(trackIndex),
    );
  }

  factory Chapter.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Chapter(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      title: serializer.fromJson<String>(json['title']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
      filePath: serializer.fromJson<String?>(json['filePath']),
      trackIndex: serializer.fromJson<int>(json['trackIndex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'title': serializer.toJson<String>(title),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
      'filePath': serializer.toJson<String?>(filePath),
      'trackIndex': serializer.toJson<int>(trackIndex),
    };
  }

  Chapter copyWith({
    String? id,
    String? bookId,
    String? title,
    int? startMs,
    int? endMs,
    Value<String?> filePath = const Value.absent(),
    int? trackIndex,
  }) => Chapter(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    title: title ?? this.title,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    filePath: filePath.present ? filePath.value : this.filePath,
    trackIndex: trackIndex ?? this.trackIndex,
  );
  Chapter copyWithCompanion(ChaptersCompanion data) {
    return Chapter(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      title: data.title.present ? data.title.value : this.title,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      trackIndex: data.trackIndex.present
          ? data.trackIndex.value
          : this.trackIndex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Chapter(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('title: $title, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('filePath: $filePath, ')
          ..write('trackIndex: $trackIndex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, bookId, title, startMs, endMs, filePath, trackIndex);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Chapter &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.title == this.title &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.filePath == this.filePath &&
          other.trackIndex == this.trackIndex);
}

class ChaptersCompanion extends UpdateCompanion<Chapter> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<String> title;
  final Value<int> startMs;
  final Value<int> endMs;
  final Value<String?> filePath;
  final Value<int> trackIndex;
  final Value<int> rowid;
  const ChaptersCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.title = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.filePath = const Value.absent(),
    this.trackIndex = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChaptersCompanion.insert({
    required String id,
    required String bookId,
    required String title,
    required int startMs,
    required int endMs,
    this.filePath = const Value.absent(),
    this.trackIndex = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookId = Value(bookId),
       title = Value(title),
       startMs = Value(startMs),
       endMs = Value(endMs);
  static Insertable<Chapter> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<String>? title,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<String>? filePath,
    Expression<int>? trackIndex,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (title != null) 'title': title,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (filePath != null) 'file_path': filePath,
      if (trackIndex != null) 'track_index': trackIndex,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChaptersCompanion copyWith({
    Value<String>? id,
    Value<String>? bookId,
    Value<String>? title,
    Value<int>? startMs,
    Value<int>? endMs,
    Value<String?>? filePath,
    Value<int>? trackIndex,
    Value<int>? rowid,
  }) {
    return ChaptersCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      title: title ?? this.title,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      filePath: filePath ?? this.filePath,
      trackIndex: trackIndex ?? this.trackIndex,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (trackIndex.present) {
      map['track_index'] = Variable<int>(trackIndex.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChaptersCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('title: $title, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('filePath: $filePath, ')
          ..write('trackIndex: $trackIndex, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BookmarksTable extends Bookmarks
    with TableInfo<$BookmarksTable, Bookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookPositionMsMeta = const VerificationMeta(
    'bookPositionMs',
  );
  @override
  late final GeneratedColumn<int> bookPositionMs = GeneratedColumn<int>(
    'book_position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterIndexMeta = const VerificationMeta(
    'chapterIndex',
  );
  @override
  late final GeneratedColumn<int> chapterIndex = GeneratedColumn<int>(
    'chapter_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    title,
    note,
    kind,
    filePath,
    positionMs,
    bookPositionMs,
    createdAtMs,
    chapterIndex,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Bookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMsMeta);
    }
    if (data.containsKey('book_position_ms')) {
      context.handle(
        _bookPositionMsMeta,
        bookPositionMs.isAcceptableOrUnknown(
          data['book_position_ms']!,
          _bookPositionMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bookPositionMsMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('chapter_index')) {
      context.handle(
        _chapterIndexMeta,
        chapterIndex.isAcceptableOrUnknown(
          data['chapter_index']!,
          _chapterIndexMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Bookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Bookmark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      bookPositionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_position_ms'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      chapterIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter_index'],
      ),
    );
  }

  @override
  $BookmarksTable createAlias(String alias) {
    return $BookmarksTable(attachedDatabase, alias);
  }
}

class Bookmark extends DataClass implements Insertable<Bookmark> {
  final String id;
  final String bookId;
  final String title;
  final String? note;
  final String kind;
  final String filePath;
  final int positionMs;
  final int bookPositionMs;
  final int createdAtMs;
  final int? chapterIndex;
  const Bookmark({
    required this.id,
    required this.bookId,
    required this.title,
    this.note,
    required this.kind,
    required this.filePath,
    required this.positionMs,
    required this.bookPositionMs,
    required this.createdAtMs,
    this.chapterIndex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['kind'] = Variable<String>(kind);
    map['file_path'] = Variable<String>(filePath);
    map['position_ms'] = Variable<int>(positionMs);
    map['book_position_ms'] = Variable<int>(bookPositionMs);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    if (!nullToAbsent || chapterIndex != null) {
      map['chapter_index'] = Variable<int>(chapterIndex);
    }
    return map;
  }

  BookmarksCompanion toCompanion(bool nullToAbsent) {
    return BookmarksCompanion(
      id: Value(id),
      bookId: Value(bookId),
      title: Value(title),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      kind: Value(kind),
      filePath: Value(filePath),
      positionMs: Value(positionMs),
      bookPositionMs: Value(bookPositionMs),
      createdAtMs: Value(createdAtMs),
      chapterIndex: chapterIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(chapterIndex),
    );
  }

  factory Bookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Bookmark(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      title: serializer.fromJson<String>(json['title']),
      note: serializer.fromJson<String?>(json['note']),
      kind: serializer.fromJson<String>(json['kind']),
      filePath: serializer.fromJson<String>(json['filePath']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      bookPositionMs: serializer.fromJson<int>(json['bookPositionMs']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      chapterIndex: serializer.fromJson<int?>(json['chapterIndex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'title': serializer.toJson<String>(title),
      'note': serializer.toJson<String?>(note),
      'kind': serializer.toJson<String>(kind),
      'filePath': serializer.toJson<String>(filePath),
      'positionMs': serializer.toJson<int>(positionMs),
      'bookPositionMs': serializer.toJson<int>(bookPositionMs),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'chapterIndex': serializer.toJson<int?>(chapterIndex),
    };
  }

  Bookmark copyWith({
    String? id,
    String? bookId,
    String? title,
    Value<String?> note = const Value.absent(),
    String? kind,
    String? filePath,
    int? positionMs,
    int? bookPositionMs,
    int? createdAtMs,
    Value<int?> chapterIndex = const Value.absent(),
  }) => Bookmark(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    title: title ?? this.title,
    note: note.present ? note.value : this.note,
    kind: kind ?? this.kind,
    filePath: filePath ?? this.filePath,
    positionMs: positionMs ?? this.positionMs,
    bookPositionMs: bookPositionMs ?? this.bookPositionMs,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    chapterIndex: chapterIndex.present ? chapterIndex.value : this.chapterIndex,
  );
  Bookmark copyWithCompanion(BookmarksCompanion data) {
    return Bookmark(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      title: data.title.present ? data.title.value : this.title,
      note: data.note.present ? data.note.value : this.note,
      kind: data.kind.present ? data.kind.value : this.kind,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      bookPositionMs: data.bookPositionMs.present
          ? data.bookPositionMs.value
          : this.bookPositionMs,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      chapterIndex: data.chapterIndex.present
          ? data.chapterIndex.value
          : this.chapterIndex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Bookmark(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('kind: $kind, ')
          ..write('filePath: $filePath, ')
          ..write('positionMs: $positionMs, ')
          ..write('bookPositionMs: $bookPositionMs, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('chapterIndex: $chapterIndex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    title,
    note,
    kind,
    filePath,
    positionMs,
    bookPositionMs,
    createdAtMs,
    chapterIndex,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Bookmark &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.title == this.title &&
          other.note == this.note &&
          other.kind == this.kind &&
          other.filePath == this.filePath &&
          other.positionMs == this.positionMs &&
          other.bookPositionMs == this.bookPositionMs &&
          other.createdAtMs == this.createdAtMs &&
          other.chapterIndex == this.chapterIndex);
}

class BookmarksCompanion extends UpdateCompanion<Bookmark> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<String> title;
  final Value<String?> note;
  final Value<String> kind;
  final Value<String> filePath;
  final Value<int> positionMs;
  final Value<int> bookPositionMs;
  final Value<int> createdAtMs;
  final Value<int?> chapterIndex;
  final Value<int> rowid;
  const BookmarksCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.title = const Value.absent(),
    this.note = const Value.absent(),
    this.kind = const Value.absent(),
    this.filePath = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.bookPositionMs = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.chapterIndex = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BookmarksCompanion.insert({
    required String id,
    required String bookId,
    required String title,
    this.note = const Value.absent(),
    this.kind = const Value.absent(),
    required String filePath,
    required int positionMs,
    required int bookPositionMs,
    required int createdAtMs,
    this.chapterIndex = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookId = Value(bookId),
       title = Value(title),
       filePath = Value(filePath),
       positionMs = Value(positionMs),
       bookPositionMs = Value(bookPositionMs),
       createdAtMs = Value(createdAtMs);
  static Insertable<Bookmark> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<String>? title,
    Expression<String>? note,
    Expression<String>? kind,
    Expression<String>? filePath,
    Expression<int>? positionMs,
    Expression<int>? bookPositionMs,
    Expression<int>? createdAtMs,
    Expression<int>? chapterIndex,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (title != null) 'title': title,
      if (note != null) 'note': note,
      if (kind != null) 'kind': kind,
      if (filePath != null) 'file_path': filePath,
      if (positionMs != null) 'position_ms': positionMs,
      if (bookPositionMs != null) 'book_position_ms': bookPositionMs,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (chapterIndex != null) 'chapter_index': chapterIndex,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BookmarksCompanion copyWith({
    Value<String>? id,
    Value<String>? bookId,
    Value<String>? title,
    Value<String?>? note,
    Value<String>? kind,
    Value<String>? filePath,
    Value<int>? positionMs,
    Value<int>? bookPositionMs,
    Value<int>? createdAtMs,
    Value<int?>? chapterIndex,
    Value<int>? rowid,
  }) {
    return BookmarksCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      title: title ?? this.title,
      note: note ?? this.note,
      kind: kind ?? this.kind,
      filePath: filePath ?? this.filePath,
      positionMs: positionMs ?? this.positionMs,
      bookPositionMs: bookPositionMs ?? this.bookPositionMs,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      chapterIndex: chapterIndex ?? this.chapterIndex,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (bookPositionMs.present) {
      map['book_position_ms'] = Variable<int>(bookPositionMs.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (chapterIndex.present) {
      map['chapter_index'] = Variable<int>(chapterIndex.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookmarksCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('title: $title, ')
          ..write('note: $note, ')
          ..write('kind: $kind, ')
          ..write('filePath: $filePath, ')
          ..write('positionMs: $positionMs, ')
          ..write('bookPositionMs: $bookPositionMs, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('chapterIndex: $chapterIndex, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ListeningHistoryTable extends ListeningHistory
    with TableInfo<$ListeningHistoryTable, ListeningHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ListeningHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _startedAtMsMeta = const VerificationMeta(
    'startedAtMs',
  );
  @override
  late final GeneratedColumn<int> startedAtMs = GeneratedColumn<int>(
    'started_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMsMeta = const VerificationMeta(
    'endedAtMs',
  );
  @override
  late final GeneratedColumn<int> endedAtMs = GeneratedColumn<int>(
    'ended_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _listenedMsMeta = const VerificationMeta(
    'listenedMs',
  );
  @override
  late final GeneratedColumn<int> listenedMs = GeneratedColumn<int>(
    'listened_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _speedMeta = const VerificationMeta('speed');
  @override
  late final GeneratedColumn<double> speed = GeneratedColumn<double>(
    'speed',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    startedAtMs,
    endedAtMs,
    startMs,
    endMs,
    listenedMs,
    speed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'listening_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<ListeningHistoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('started_at_ms')) {
      context.handle(
        _startedAtMsMeta,
        startedAtMs.isAcceptableOrUnknown(
          data['started_at_ms']!,
          _startedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startedAtMsMeta);
    }
    if (data.containsKey('ended_at_ms')) {
      context.handle(
        _endedAtMsMeta,
        endedAtMs.isAcceptableOrUnknown(data['ended_at_ms']!, _endedAtMsMeta),
      );
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    }
    if (data.containsKey('listened_ms')) {
      context.handle(
        _listenedMsMeta,
        listenedMs.isAcceptableOrUnknown(data['listened_ms']!, _listenedMsMeta),
      );
    }
    if (data.containsKey('speed')) {
      context.handle(
        _speedMeta,
        speed.isAcceptableOrUnknown(data['speed']!, _speedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ListeningHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ListeningHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      startedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at_ms'],
      )!,
      endedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at_ms'],
      ),
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
      listenedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}listened_ms'],
      )!,
      speed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}speed'],
      )!,
    );
  }

  @override
  $ListeningHistoryTable createAlias(String alias) {
    return $ListeningHistoryTable(attachedDatabase, alias);
  }
}

class ListeningHistoryData extends DataClass
    implements Insertable<ListeningHistoryData> {
  final String id;
  final String bookId;
  final int startedAtMs;
  final int? endedAtMs;
  final int startMs;
  final int endMs;
  final int listenedMs;
  final double speed;
  const ListeningHistoryData({
    required this.id,
    required this.bookId,
    required this.startedAtMs,
    this.endedAtMs,
    required this.startMs,
    required this.endMs,
    required this.listenedMs,
    required this.speed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['started_at_ms'] = Variable<int>(startedAtMs);
    if (!nullToAbsent || endedAtMs != null) {
      map['ended_at_ms'] = Variable<int>(endedAtMs);
    }
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    map['listened_ms'] = Variable<int>(listenedMs);
    map['speed'] = Variable<double>(speed);
    return map;
  }

  ListeningHistoryCompanion toCompanion(bool nullToAbsent) {
    return ListeningHistoryCompanion(
      id: Value(id),
      bookId: Value(bookId),
      startedAtMs: Value(startedAtMs),
      endedAtMs: endedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAtMs),
      startMs: Value(startMs),
      endMs: Value(endMs),
      listenedMs: Value(listenedMs),
      speed: Value(speed),
    );
  }

  factory ListeningHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ListeningHistoryData(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      startedAtMs: serializer.fromJson<int>(json['startedAtMs']),
      endedAtMs: serializer.fromJson<int?>(json['endedAtMs']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
      listenedMs: serializer.fromJson<int>(json['listenedMs']),
      speed: serializer.fromJson<double>(json['speed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'startedAtMs': serializer.toJson<int>(startedAtMs),
      'endedAtMs': serializer.toJson<int?>(endedAtMs),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
      'listenedMs': serializer.toJson<int>(listenedMs),
      'speed': serializer.toJson<double>(speed),
    };
  }

  ListeningHistoryData copyWith({
    String? id,
    String? bookId,
    int? startedAtMs,
    Value<int?> endedAtMs = const Value.absent(),
    int? startMs,
    int? endMs,
    int? listenedMs,
    double? speed,
  }) => ListeningHistoryData(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    startedAtMs: startedAtMs ?? this.startedAtMs,
    endedAtMs: endedAtMs.present ? endedAtMs.value : this.endedAtMs,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    listenedMs: listenedMs ?? this.listenedMs,
    speed: speed ?? this.speed,
  );
  ListeningHistoryData copyWithCompanion(ListeningHistoryCompanion data) {
    return ListeningHistoryData(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      startedAtMs: data.startedAtMs.present
          ? data.startedAtMs.value
          : this.startedAtMs,
      endedAtMs: data.endedAtMs.present ? data.endedAtMs.value : this.endedAtMs,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      listenedMs: data.listenedMs.present
          ? data.listenedMs.value
          : this.listenedMs,
      speed: data.speed.present ? data.speed.value : this.speed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ListeningHistoryData(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('listenedMs: $listenedMs, ')
          ..write('speed: $speed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    startedAtMs,
    endedAtMs,
    startMs,
    endMs,
    listenedMs,
    speed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ListeningHistoryData &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.startedAtMs == this.startedAtMs &&
          other.endedAtMs == this.endedAtMs &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.listenedMs == this.listenedMs &&
          other.speed == this.speed);
}

class ListeningHistoryCompanion extends UpdateCompanion<ListeningHistoryData> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<int> startedAtMs;
  final Value<int?> endedAtMs;
  final Value<int> startMs;
  final Value<int> endMs;
  final Value<int> listenedMs;
  final Value<double> speed;
  final Value<int> rowid;
  const ListeningHistoryCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.startedAtMs = const Value.absent(),
    this.endedAtMs = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.listenedMs = const Value.absent(),
    this.speed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ListeningHistoryCompanion.insert({
    required String id,
    required String bookId,
    required int startedAtMs,
    this.endedAtMs = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.listenedMs = const Value.absent(),
    this.speed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookId = Value(bookId),
       startedAtMs = Value(startedAtMs);
  static Insertable<ListeningHistoryData> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<int>? startedAtMs,
    Expression<int>? endedAtMs,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<int>? listenedMs,
    Expression<double>? speed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (startedAtMs != null) 'started_at_ms': startedAtMs,
      if (endedAtMs != null) 'ended_at_ms': endedAtMs,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (listenedMs != null) 'listened_ms': listenedMs,
      if (speed != null) 'speed': speed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ListeningHistoryCompanion copyWith({
    Value<String>? id,
    Value<String>? bookId,
    Value<int>? startedAtMs,
    Value<int?>? endedAtMs,
    Value<int>? startMs,
    Value<int>? endMs,
    Value<int>? listenedMs,
    Value<double>? speed,
    Value<int>? rowid,
  }) {
    return ListeningHistoryCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      startedAtMs: startedAtMs ?? this.startedAtMs,
      endedAtMs: endedAtMs ?? this.endedAtMs,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      listenedMs: listenedMs ?? this.listenedMs,
      speed: speed ?? this.speed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (startedAtMs.present) {
      map['started_at_ms'] = Variable<int>(startedAtMs.value);
    }
    if (endedAtMs.present) {
      map['ended_at_ms'] = Variable<int>(endedAtMs.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (listenedMs.present) {
      map['listened_ms'] = Variable<int>(listenedMs.value);
    }
    if (speed.present) {
      map['speed'] = Variable<double>(speed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ListeningHistoryCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('listenedMs: $listenedMs, ')
          ..write('speed: $speed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlayedPassagesTable extends PlayedPassages
    with TableInfo<$PlayedPassagesTable, PlayedPassage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlayedPassagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heardAtMsMeta = const VerificationMeta(
    'heardAtMs',
  );
  @override
  late final GeneratedColumn<int> heardAtMs = GeneratedColumn<int>(
    'heard_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    filePath,
    startMs,
    endMs,
    heardAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'played_passages';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlayedPassage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endMsMeta);
    }
    if (data.containsKey('heard_at_ms')) {
      context.handle(
        _heardAtMsMeta,
        heardAtMs.isAcceptableOrUnknown(data['heard_at_ms']!, _heardAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_heardAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlayedPassage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlayedPassage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
      heardAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}heard_at_ms'],
      )!,
    );
  }

  @override
  $PlayedPassagesTable createAlias(String alias) {
    return $PlayedPassagesTable(attachedDatabase, alias);
  }
}

class PlayedPassage extends DataClass implements Insertable<PlayedPassage> {
  final int id;
  final String bookId;
  final String filePath;
  final int startMs;
  final int endMs;
  final int heardAtMs;
  const PlayedPassage({
    required this.id,
    required this.bookId,
    required this.filePath,
    required this.startMs,
    required this.endMs,
    required this.heardAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<String>(bookId);
    map['file_path'] = Variable<String>(filePath);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    map['heard_at_ms'] = Variable<int>(heardAtMs);
    return map;
  }

  PlayedPassagesCompanion toCompanion(bool nullToAbsent) {
    return PlayedPassagesCompanion(
      id: Value(id),
      bookId: Value(bookId),
      filePath: Value(filePath),
      startMs: Value(startMs),
      endMs: Value(endMs),
      heardAtMs: Value(heardAtMs),
    );
  }

  factory PlayedPassage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlayedPassage(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      filePath: serializer.fromJson<String>(json['filePath']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
      heardAtMs: serializer.fromJson<int>(json['heardAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<String>(bookId),
      'filePath': serializer.toJson<String>(filePath),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
      'heardAtMs': serializer.toJson<int>(heardAtMs),
    };
  }

  PlayedPassage copyWith({
    int? id,
    String? bookId,
    String? filePath,
    int? startMs,
    int? endMs,
    int? heardAtMs,
  }) => PlayedPassage(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    filePath: filePath ?? this.filePath,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    heardAtMs: heardAtMs ?? this.heardAtMs,
  );
  PlayedPassage copyWithCompanion(PlayedPassagesCompanion data) {
    return PlayedPassage(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      heardAtMs: data.heardAtMs.present ? data.heardAtMs.value : this.heardAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlayedPassage(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('filePath: $filePath, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('heardAtMs: $heardAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, bookId, filePath, startMs, endMs, heardAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlayedPassage &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.filePath == this.filePath &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.heardAtMs == this.heardAtMs);
}

class PlayedPassagesCompanion extends UpdateCompanion<PlayedPassage> {
  final Value<int> id;
  final Value<String> bookId;
  final Value<String> filePath;
  final Value<int> startMs;
  final Value<int> endMs;
  final Value<int> heardAtMs;
  const PlayedPassagesCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.filePath = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.heardAtMs = const Value.absent(),
  });
  PlayedPassagesCompanion.insert({
    this.id = const Value.absent(),
    required String bookId,
    required String filePath,
    required int startMs,
    required int endMs,
    required int heardAtMs,
  }) : bookId = Value(bookId),
       filePath = Value(filePath),
       startMs = Value(startMs),
       endMs = Value(endMs),
       heardAtMs = Value(heardAtMs);
  static Insertable<PlayedPassage> custom({
    Expression<int>? id,
    Expression<String>? bookId,
    Expression<String>? filePath,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<int>? heardAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (filePath != null) 'file_path': filePath,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (heardAtMs != null) 'heard_at_ms': heardAtMs,
    });
  }

  PlayedPassagesCompanion copyWith({
    Value<int>? id,
    Value<String>? bookId,
    Value<String>? filePath,
    Value<int>? startMs,
    Value<int>? endMs,
    Value<int>? heardAtMs,
  }) {
    return PlayedPassagesCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      filePath: filePath ?? this.filePath,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      heardAtMs: heardAtMs ?? this.heardAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (heardAtMs.present) {
      map['heard_at_ms'] = Variable<int>(heardAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlayedPassagesCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('filePath: $filePath, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('heardAtMs: $heardAtMs')
          ..write(')'))
        .toString();
  }
}

class $PlaybackCoverageTable extends PlaybackCoverage
    with TableInfo<$PlaybackCoverageTable, CoverageRange> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackCoverageTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, bookId, filePath, startMs, endMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_coverage';
  @override
  VerificationContext validateIntegrity(
    Insertable<CoverageRange> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CoverageRange map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CoverageRange(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
    );
  }

  @override
  $PlaybackCoverageTable createAlias(String alias) {
    return $PlaybackCoverageTable(attachedDatabase, alias);
  }
}

class CoverageRange extends DataClass implements Insertable<CoverageRange> {
  final int id;
  final String bookId;
  final String filePath;
  final int startMs;
  final int endMs;
  const CoverageRange({
    required this.id,
    required this.bookId,
    required this.filePath,
    required this.startMs,
    required this.endMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<String>(bookId);
    map['file_path'] = Variable<String>(filePath);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    return map;
  }

  PlaybackCoverageCompanion toCompanion(bool nullToAbsent) {
    return PlaybackCoverageCompanion(
      id: Value(id),
      bookId: Value(bookId),
      filePath: Value(filePath),
      startMs: Value(startMs),
      endMs: Value(endMs),
    );
  }

  factory CoverageRange.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CoverageRange(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      filePath: serializer.fromJson<String>(json['filePath']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<String>(bookId),
      'filePath': serializer.toJson<String>(filePath),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
    };
  }

  CoverageRange copyWith({
    int? id,
    String? bookId,
    String? filePath,
    int? startMs,
    int? endMs,
  }) => CoverageRange(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    filePath: filePath ?? this.filePath,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
  );
  CoverageRange copyWithCompanion(PlaybackCoverageCompanion data) {
    return CoverageRange(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CoverageRange(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('filePath: $filePath, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, bookId, filePath, startMs, endMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CoverageRange &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.filePath == this.filePath &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs);
}

class PlaybackCoverageCompanion extends UpdateCompanion<CoverageRange> {
  final Value<int> id;
  final Value<String> bookId;
  final Value<String> filePath;
  final Value<int> startMs;
  final Value<int> endMs;
  const PlaybackCoverageCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.filePath = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
  });
  PlaybackCoverageCompanion.insert({
    this.id = const Value.absent(),
    required String bookId,
    required String filePath,
    required int startMs,
    required int endMs,
  }) : bookId = Value(bookId),
       filePath = Value(filePath),
       startMs = Value(startMs),
       endMs = Value(endMs);
  static Insertable<CoverageRange> custom({
    Expression<int>? id,
    Expression<String>? bookId,
    Expression<String>? filePath,
    Expression<int>? startMs,
    Expression<int>? endMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (filePath != null) 'file_path': filePath,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
    });
  }

  PlaybackCoverageCompanion copyWith({
    Value<int>? id,
    Value<String>? bookId,
    Value<String>? filePath,
    Value<int>? startMs,
    Value<int>? endMs,
  }) {
    return PlaybackCoverageCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      filePath: filePath ?? this.filePath,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackCoverageCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('filePath: $filePath, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs')
          ..write(')'))
        .toString();
  }
}

class $ListeningJournalTable extends ListeningJournal
    with TableInfo<$ListeningJournalTable, JournalRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ListeningJournalTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookTitleMeta = const VerificationMeta(
    'bookTitle',
  );
  @override
  late final GeneratedColumn<String> bookTitle = GeneratedColumn<String>(
    'book_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _chapterTitleMeta = const VerificationMeta(
    'chapterTitle',
  );
  @override
  late final GeneratedColumn<String> chapterTitle = GeneratedColumn<String>(
    'chapter_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetFilePathMeta = const VerificationMeta(
    'targetFilePath',
  );
  @override
  late final GeneratedColumn<String> targetFilePath = GeneratedColumn<String>(
    'target_file_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetPositionMsMeta = const VerificationMeta(
    'targetPositionMs',
  );
  @override
  late final GeneratedColumn<int> targetPositionMs = GeneratedColumn<int>(
    'target_position_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMsMeta = const VerificationMeta(
    'startedAtMs',
  );
  @override
  late final GeneratedColumn<int> startedAtMs = GeneratedColumn<int>(
    'started_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMsMeta = const VerificationMeta(
    'endedAtMs',
  );
  @override
  late final GeneratedColumn<int> endedAtMs = GeneratedColumn<int>(
    'ended_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _utcOffsetMinutesMeta = const VerificationMeta(
    'utcOffsetMinutes',
  );
  @override
  late final GeneratedColumn<int> utcOffsetMinutes = GeneratedColumn<int>(
    'utc_offset_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speedMeta = const VerificationMeta('speed');
  @override
  late final GeneratedColumn<double> speed = GeneratedColumn<double>(
    'speed',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    kind,
    bookTitle,
    chapterTitle,
    filePath,
    startMs,
    endMs,
    targetFilePath,
    targetPositionMs,
    startedAtMs,
    endedAtMs,
    utcOffsetMinutes,
    speed,
    reason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'listening_journal';
  @override
  VerificationContext validateIntegrity(
    Insertable<JournalRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('book_title')) {
      context.handle(
        _bookTitleMeta,
        bookTitle.isAcceptableOrUnknown(data['book_title']!, _bookTitleMeta),
      );
    }
    if (data.containsKey('chapter_title')) {
      context.handle(
        _chapterTitleMeta,
        chapterTitle.isAcceptableOrUnknown(
          data['chapter_title']!,
          _chapterTitleMeta,
        ),
      );
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endMsMeta);
    }
    if (data.containsKey('target_file_path')) {
      context.handle(
        _targetFilePathMeta,
        targetFilePath.isAcceptableOrUnknown(
          data['target_file_path']!,
          _targetFilePathMeta,
        ),
      );
    }
    if (data.containsKey('target_position_ms')) {
      context.handle(
        _targetPositionMsMeta,
        targetPositionMs.isAcceptableOrUnknown(
          data['target_position_ms']!,
          _targetPositionMsMeta,
        ),
      );
    }
    if (data.containsKey('started_at_ms')) {
      context.handle(
        _startedAtMsMeta,
        startedAtMs.isAcceptableOrUnknown(
          data['started_at_ms']!,
          _startedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startedAtMsMeta);
    }
    if (data.containsKey('ended_at_ms')) {
      context.handle(
        _endedAtMsMeta,
        endedAtMs.isAcceptableOrUnknown(data['ended_at_ms']!, _endedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endedAtMsMeta);
    }
    if (data.containsKey('utc_offset_minutes')) {
      context.handle(
        _utcOffsetMinutesMeta,
        utcOffsetMinutes.isAcceptableOrUnknown(
          data['utc_offset_minutes']!,
          _utcOffsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_utcOffsetMinutesMeta);
    }
    if (data.containsKey('speed')) {
      context.handle(
        _speedMeta,
        speed.isAcceptableOrUnknown(data['speed']!, _speedMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JournalRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JournalRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      bookTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_title'],
      )!,
      chapterTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_title'],
      ),
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
      targetFilePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_file_path'],
      ),
      targetPositionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_position_ms'],
      ),
      startedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at_ms'],
      )!,
      endedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at_ms'],
      )!,
      utcOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}utc_offset_minutes'],
      )!,
      speed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}speed'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
    );
  }

  @override
  $ListeningJournalTable createAlias(String alias) {
    return $ListeningJournalTable(attachedDatabase, alias);
  }
}

class JournalRecord extends DataClass implements Insertable<JournalRecord> {
  final String id;
  final String bookId;
  final String kind;
  final String bookTitle;
  final String? chapterTitle;
  final String filePath;
  final int startMs;
  final int endMs;
  final String? targetFilePath;
  final int? targetPositionMs;
  final int startedAtMs;
  final int endedAtMs;
  final int utcOffsetMinutes;
  final double speed;
  final String? reason;
  const JournalRecord({
    required this.id,
    required this.bookId,
    required this.kind,
    required this.bookTitle,
    this.chapterTitle,
    required this.filePath,
    required this.startMs,
    required this.endMs,
    this.targetFilePath,
    this.targetPositionMs,
    required this.startedAtMs,
    required this.endedAtMs,
    required this.utcOffsetMinutes,
    required this.speed,
    this.reason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['kind'] = Variable<String>(kind);
    map['book_title'] = Variable<String>(bookTitle);
    if (!nullToAbsent || chapterTitle != null) {
      map['chapter_title'] = Variable<String>(chapterTitle);
    }
    map['file_path'] = Variable<String>(filePath);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    if (!nullToAbsent || targetFilePath != null) {
      map['target_file_path'] = Variable<String>(targetFilePath);
    }
    if (!nullToAbsent || targetPositionMs != null) {
      map['target_position_ms'] = Variable<int>(targetPositionMs);
    }
    map['started_at_ms'] = Variable<int>(startedAtMs);
    map['ended_at_ms'] = Variable<int>(endedAtMs);
    map['utc_offset_minutes'] = Variable<int>(utcOffsetMinutes);
    map['speed'] = Variable<double>(speed);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    return map;
  }

  ListeningJournalCompanion toCompanion(bool nullToAbsent) {
    return ListeningJournalCompanion(
      id: Value(id),
      bookId: Value(bookId),
      kind: Value(kind),
      bookTitle: Value(bookTitle),
      chapterTitle: chapterTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(chapterTitle),
      filePath: Value(filePath),
      startMs: Value(startMs),
      endMs: Value(endMs),
      targetFilePath: targetFilePath == null && nullToAbsent
          ? const Value.absent()
          : Value(targetFilePath),
      targetPositionMs: targetPositionMs == null && nullToAbsent
          ? const Value.absent()
          : Value(targetPositionMs),
      startedAtMs: Value(startedAtMs),
      endedAtMs: Value(endedAtMs),
      utcOffsetMinutes: Value(utcOffsetMinutes),
      speed: Value(speed),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
    );
  }

  factory JournalRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JournalRecord(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      kind: serializer.fromJson<String>(json['kind']),
      bookTitle: serializer.fromJson<String>(json['bookTitle']),
      chapterTitle: serializer.fromJson<String?>(json['chapterTitle']),
      filePath: serializer.fromJson<String>(json['filePath']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
      targetFilePath: serializer.fromJson<String?>(json['targetFilePath']),
      targetPositionMs: serializer.fromJson<int?>(json['targetPositionMs']),
      startedAtMs: serializer.fromJson<int>(json['startedAtMs']),
      endedAtMs: serializer.fromJson<int>(json['endedAtMs']),
      utcOffsetMinutes: serializer.fromJson<int>(json['utcOffsetMinutes']),
      speed: serializer.fromJson<double>(json['speed']),
      reason: serializer.fromJson<String?>(json['reason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'kind': serializer.toJson<String>(kind),
      'bookTitle': serializer.toJson<String>(bookTitle),
      'chapterTitle': serializer.toJson<String?>(chapterTitle),
      'filePath': serializer.toJson<String>(filePath),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
      'targetFilePath': serializer.toJson<String?>(targetFilePath),
      'targetPositionMs': serializer.toJson<int?>(targetPositionMs),
      'startedAtMs': serializer.toJson<int>(startedAtMs),
      'endedAtMs': serializer.toJson<int>(endedAtMs),
      'utcOffsetMinutes': serializer.toJson<int>(utcOffsetMinutes),
      'speed': serializer.toJson<double>(speed),
      'reason': serializer.toJson<String?>(reason),
    };
  }

  JournalRecord copyWith({
    String? id,
    String? bookId,
    String? kind,
    String? bookTitle,
    Value<String?> chapterTitle = const Value.absent(),
    String? filePath,
    int? startMs,
    int? endMs,
    Value<String?> targetFilePath = const Value.absent(),
    Value<int?> targetPositionMs = const Value.absent(),
    int? startedAtMs,
    int? endedAtMs,
    int? utcOffsetMinutes,
    double? speed,
    Value<String?> reason = const Value.absent(),
  }) => JournalRecord(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    kind: kind ?? this.kind,
    bookTitle: bookTitle ?? this.bookTitle,
    chapterTitle: chapterTitle.present ? chapterTitle.value : this.chapterTitle,
    filePath: filePath ?? this.filePath,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    targetFilePath: targetFilePath.present
        ? targetFilePath.value
        : this.targetFilePath,
    targetPositionMs: targetPositionMs.present
        ? targetPositionMs.value
        : this.targetPositionMs,
    startedAtMs: startedAtMs ?? this.startedAtMs,
    endedAtMs: endedAtMs ?? this.endedAtMs,
    utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
    speed: speed ?? this.speed,
    reason: reason.present ? reason.value : this.reason,
  );
  JournalRecord copyWithCompanion(ListeningJournalCompanion data) {
    return JournalRecord(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      kind: data.kind.present ? data.kind.value : this.kind,
      bookTitle: data.bookTitle.present ? data.bookTitle.value : this.bookTitle,
      chapterTitle: data.chapterTitle.present
          ? data.chapterTitle.value
          : this.chapterTitle,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      targetFilePath: data.targetFilePath.present
          ? data.targetFilePath.value
          : this.targetFilePath,
      targetPositionMs: data.targetPositionMs.present
          ? data.targetPositionMs.value
          : this.targetPositionMs,
      startedAtMs: data.startedAtMs.present
          ? data.startedAtMs.value
          : this.startedAtMs,
      endedAtMs: data.endedAtMs.present ? data.endedAtMs.value : this.endedAtMs,
      utcOffsetMinutes: data.utcOffsetMinutes.present
          ? data.utcOffsetMinutes.value
          : this.utcOffsetMinutes,
      speed: data.speed.present ? data.speed.value : this.speed,
      reason: data.reason.present ? data.reason.value : this.reason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JournalRecord(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('kind: $kind, ')
          ..write('bookTitle: $bookTitle, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('filePath: $filePath, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('targetFilePath: $targetFilePath, ')
          ..write('targetPositionMs: $targetPositionMs, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('utcOffsetMinutes: $utcOffsetMinutes, ')
          ..write('speed: $speed, ')
          ..write('reason: $reason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    kind,
    bookTitle,
    chapterTitle,
    filePath,
    startMs,
    endMs,
    targetFilePath,
    targetPositionMs,
    startedAtMs,
    endedAtMs,
    utcOffsetMinutes,
    speed,
    reason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalRecord &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.kind == this.kind &&
          other.bookTitle == this.bookTitle &&
          other.chapterTitle == this.chapterTitle &&
          other.filePath == this.filePath &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.targetFilePath == this.targetFilePath &&
          other.targetPositionMs == this.targetPositionMs &&
          other.startedAtMs == this.startedAtMs &&
          other.endedAtMs == this.endedAtMs &&
          other.utcOffsetMinutes == this.utcOffsetMinutes &&
          other.speed == this.speed &&
          other.reason == this.reason);
}

class ListeningJournalCompanion extends UpdateCompanion<JournalRecord> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<String> kind;
  final Value<String> bookTitle;
  final Value<String?> chapterTitle;
  final Value<String> filePath;
  final Value<int> startMs;
  final Value<int> endMs;
  final Value<String?> targetFilePath;
  final Value<int?> targetPositionMs;
  final Value<int> startedAtMs;
  final Value<int> endedAtMs;
  final Value<int> utcOffsetMinutes;
  final Value<double> speed;
  final Value<String?> reason;
  final Value<int> rowid;
  const ListeningJournalCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.kind = const Value.absent(),
    this.bookTitle = const Value.absent(),
    this.chapterTitle = const Value.absent(),
    this.filePath = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.targetFilePath = const Value.absent(),
    this.targetPositionMs = const Value.absent(),
    this.startedAtMs = const Value.absent(),
    this.endedAtMs = const Value.absent(),
    this.utcOffsetMinutes = const Value.absent(),
    this.speed = const Value.absent(),
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ListeningJournalCompanion.insert({
    required String id,
    required String bookId,
    required String kind,
    this.bookTitle = const Value.absent(),
    this.chapterTitle = const Value.absent(),
    required String filePath,
    required int startMs,
    required int endMs,
    this.targetFilePath = const Value.absent(),
    this.targetPositionMs = const Value.absent(),
    required int startedAtMs,
    required int endedAtMs,
    required int utcOffsetMinutes,
    this.speed = const Value.absent(),
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookId = Value(bookId),
       kind = Value(kind),
       filePath = Value(filePath),
       startMs = Value(startMs),
       endMs = Value(endMs),
       startedAtMs = Value(startedAtMs),
       endedAtMs = Value(endedAtMs),
       utcOffsetMinutes = Value(utcOffsetMinutes);
  static Insertable<JournalRecord> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<String>? kind,
    Expression<String>? bookTitle,
    Expression<String>? chapterTitle,
    Expression<String>? filePath,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<String>? targetFilePath,
    Expression<int>? targetPositionMs,
    Expression<int>? startedAtMs,
    Expression<int>? endedAtMs,
    Expression<int>? utcOffsetMinutes,
    Expression<double>? speed,
    Expression<String>? reason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (kind != null) 'kind': kind,
      if (bookTitle != null) 'book_title': bookTitle,
      if (chapterTitle != null) 'chapter_title': chapterTitle,
      if (filePath != null) 'file_path': filePath,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (targetFilePath != null) 'target_file_path': targetFilePath,
      if (targetPositionMs != null) 'target_position_ms': targetPositionMs,
      if (startedAtMs != null) 'started_at_ms': startedAtMs,
      if (endedAtMs != null) 'ended_at_ms': endedAtMs,
      if (utcOffsetMinutes != null) 'utc_offset_minutes': utcOffsetMinutes,
      if (speed != null) 'speed': speed,
      if (reason != null) 'reason': reason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ListeningJournalCompanion copyWith({
    Value<String>? id,
    Value<String>? bookId,
    Value<String>? kind,
    Value<String>? bookTitle,
    Value<String?>? chapterTitle,
    Value<String>? filePath,
    Value<int>? startMs,
    Value<int>? endMs,
    Value<String?>? targetFilePath,
    Value<int?>? targetPositionMs,
    Value<int>? startedAtMs,
    Value<int>? endedAtMs,
    Value<int>? utcOffsetMinutes,
    Value<double>? speed,
    Value<String?>? reason,
    Value<int>? rowid,
  }) {
    return ListeningJournalCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      kind: kind ?? this.kind,
      bookTitle: bookTitle ?? this.bookTitle,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      filePath: filePath ?? this.filePath,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      targetFilePath: targetFilePath ?? this.targetFilePath,
      targetPositionMs: targetPositionMs ?? this.targetPositionMs,
      startedAtMs: startedAtMs ?? this.startedAtMs,
      endedAtMs: endedAtMs ?? this.endedAtMs,
      utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
      speed: speed ?? this.speed,
      reason: reason ?? this.reason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (bookTitle.present) {
      map['book_title'] = Variable<String>(bookTitle.value);
    }
    if (chapterTitle.present) {
      map['chapter_title'] = Variable<String>(chapterTitle.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (targetFilePath.present) {
      map['target_file_path'] = Variable<String>(targetFilePath.value);
    }
    if (targetPositionMs.present) {
      map['target_position_ms'] = Variable<int>(targetPositionMs.value);
    }
    if (startedAtMs.present) {
      map['started_at_ms'] = Variable<int>(startedAtMs.value);
    }
    if (endedAtMs.present) {
      map['ended_at_ms'] = Variable<int>(endedAtMs.value);
    }
    if (utcOffsetMinutes.present) {
      map['utc_offset_minutes'] = Variable<int>(utcOffsetMinutes.value);
    }
    if (speed.present) {
      map['speed'] = Variable<double>(speed.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ListeningJournalCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('kind: $kind, ')
          ..write('bookTitle: $bookTitle, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('filePath: $filePath, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('targetFilePath: $targetFilePath, ')
          ..write('targetPositionMs: $targetPositionMs, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('utcOffsetMinutes: $utcOffsetMinutes, ')
          ..write('speed: $speed, ')
          ..write('reason: $reason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaybackQueueTable extends PlaybackQueue
    with TableInfo<$PlaybackQueueTable, PlaybackQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaybackQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [bookId, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playback_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaybackQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId};
  @override
  PlaybackQueueData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaybackQueueData(
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $PlaybackQueueTable createAlias(String alias) {
    return $PlaybackQueueTable(attachedDatabase, alias);
  }
}

class PlaybackQueueData extends DataClass
    implements Insertable<PlaybackQueueData> {
  final String bookId;
  final int position;
  const PlaybackQueueData({required this.bookId, required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['position'] = Variable<int>(position);
    return map;
  }

  PlaybackQueueCompanion toCompanion(bool nullToAbsent) {
    return PlaybackQueueCompanion(
      bookId: Value(bookId),
      position: Value(position),
    );
  }

  factory PlaybackQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaybackQueueData(
      bookId: serializer.fromJson<String>(json['bookId']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bookId': serializer.toJson<String>(bookId),
      'position': serializer.toJson<int>(position),
    };
  }

  PlaybackQueueData copyWith({String? bookId, int? position}) =>
      PlaybackQueueData(
        bookId: bookId ?? this.bookId,
        position: position ?? this.position,
      );
  PlaybackQueueData copyWithCompanion(PlaybackQueueCompanion data) {
    return PlaybackQueueData(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackQueueData(')
          ..write('bookId: $bookId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(bookId, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaybackQueueData &&
          other.bookId == this.bookId &&
          other.position == this.position);
}

class PlaybackQueueCompanion extends UpdateCompanion<PlaybackQueueData> {
  final Value<String> bookId;
  final Value<int> position;
  final Value<int> rowid;
  const PlaybackQueueCompanion({
    this.bookId = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaybackQueueCompanion.insert({
    required String bookId,
    required int position,
    this.rowid = const Value.absent(),
  }) : bookId = Value(bookId),
       position = Value(position);
  static Insertable<PlaybackQueueData> custom({
    Expression<String>? bookId,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaybackQueueCompanion copyWith({
    Value<String>? bookId,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return PlaybackQueueCompanion(
      bookId: bookId ?? this.bookId,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaybackQueueCompanion(')
          ..write('bookId: $bookId, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RemoteLinksTable extends RemoteLinks
    with TableInfo<$RemoteLinksTable, RemoteLink> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemoteLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _serverUrlMeta = const VerificationMeta(
    'serverUrl',
  );
  @override
  late final GeneratedColumn<String> serverUrl = GeneratedColumn<String>(
    'server_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [bookId, serverUrl, userId, itemId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'remote_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<RemoteLink> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('server_url')) {
      context.handle(
        _serverUrlMeta,
        serverUrl.isAcceptableOrUnknown(data['server_url']!, _serverUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_serverUrlMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId};
  @override
  RemoteLink map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RemoteLink(
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      serverUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_url'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
    );
  }

  @override
  $RemoteLinksTable createAlias(String alias) {
    return $RemoteLinksTable(attachedDatabase, alias);
  }
}

class RemoteLink extends DataClass implements Insertable<RemoteLink> {
  final String bookId;
  final String serverUrl;
  final String userId;
  final String itemId;
  const RemoteLink({
    required this.bookId,
    required this.serverUrl,
    required this.userId,
    required this.itemId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['server_url'] = Variable<String>(serverUrl);
    map['user_id'] = Variable<String>(userId);
    map['item_id'] = Variable<String>(itemId);
    return map;
  }

  RemoteLinksCompanion toCompanion(bool nullToAbsent) {
    return RemoteLinksCompanion(
      bookId: Value(bookId),
      serverUrl: Value(serverUrl),
      userId: Value(userId),
      itemId: Value(itemId),
    );
  }

  factory RemoteLink.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RemoteLink(
      bookId: serializer.fromJson<String>(json['bookId']),
      serverUrl: serializer.fromJson<String>(json['serverUrl']),
      userId: serializer.fromJson<String>(json['userId']),
      itemId: serializer.fromJson<String>(json['itemId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bookId': serializer.toJson<String>(bookId),
      'serverUrl': serializer.toJson<String>(serverUrl),
      'userId': serializer.toJson<String>(userId),
      'itemId': serializer.toJson<String>(itemId),
    };
  }

  RemoteLink copyWith({
    String? bookId,
    String? serverUrl,
    String? userId,
    String? itemId,
  }) => RemoteLink(
    bookId: bookId ?? this.bookId,
    serverUrl: serverUrl ?? this.serverUrl,
    userId: userId ?? this.userId,
    itemId: itemId ?? this.itemId,
  );
  RemoteLink copyWithCompanion(RemoteLinksCompanion data) {
    return RemoteLink(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      serverUrl: data.serverUrl.present ? data.serverUrl.value : this.serverUrl,
      userId: data.userId.present ? data.userId.value : this.userId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RemoteLink(')
          ..write('bookId: $bookId, ')
          ..write('serverUrl: $serverUrl, ')
          ..write('userId: $userId, ')
          ..write('itemId: $itemId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(bookId, serverUrl, userId, itemId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RemoteLink &&
          other.bookId == this.bookId &&
          other.serverUrl == this.serverUrl &&
          other.userId == this.userId &&
          other.itemId == this.itemId);
}

class RemoteLinksCompanion extends UpdateCompanion<RemoteLink> {
  final Value<String> bookId;
  final Value<String> serverUrl;
  final Value<String> userId;
  final Value<String> itemId;
  final Value<int> rowid;
  const RemoteLinksCompanion({
    this.bookId = const Value.absent(),
    this.serverUrl = const Value.absent(),
    this.userId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RemoteLinksCompanion.insert({
    required String bookId,
    required String serverUrl,
    required String userId,
    required String itemId,
    this.rowid = const Value.absent(),
  }) : bookId = Value(bookId),
       serverUrl = Value(serverUrl),
       userId = Value(userId),
       itemId = Value(itemId);
  static Insertable<RemoteLink> custom({
    Expression<String>? bookId,
    Expression<String>? serverUrl,
    Expression<String>? userId,
    Expression<String>? itemId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (serverUrl != null) 'server_url': serverUrl,
      if (userId != null) 'user_id': userId,
      if (itemId != null) 'item_id': itemId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RemoteLinksCompanion copyWith({
    Value<String>? bookId,
    Value<String>? serverUrl,
    Value<String>? userId,
    Value<String>? itemId,
    Value<int>? rowid,
  }) {
    return RemoteLinksCompanion(
      bookId: bookId ?? this.bookId,
      serverUrl: serverUrl ?? this.serverUrl,
      userId: userId ?? this.userId,
      itemId: itemId ?? this.itemId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (serverUrl.present) {
      map['server_url'] = Variable<String>(serverUrl.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemoteLinksCompanion(')
          ..write('bookId: $bookId, ')
          ..write('serverUrl: $serverUrl, ')
          ..write('userId: $userId, ')
          ..write('itemId: $itemId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RadioStationsTable extends RadioStations
    with TableInfo<$RadioStationsTable, RadioStation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RadioStationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _streamUrlMeta = const VerificationMeta(
    'streamUrl',
  );
  @override
  late final GeneratedColumn<String> streamUrl = GeneratedColumn<String>(
    'stream_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _homepageMeta = const VerificationMeta(
    'homepage',
  );
  @override
  late final GeneratedColumn<String> homepage = GeneratedColumn<String>(
    'homepage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta(
    'favorite',
  );
  @override
  late final GeneratedColumn<bool> favorite = GeneratedColumn<bool>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _addedAtMsMeta = const VerificationMeta(
    'addedAtMs',
  );
  @override
  late final GeneratedColumn<int> addedAtMs = GeneratedColumn<int>(
    'added_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastPlayedAtMsMeta = const VerificationMeta(
    'lastPlayedAtMs',
  );
  @override
  late final GeneratedColumn<int> lastPlayedAtMs = GeneratedColumn<int>(
    'last_played_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _codecMeta = const VerificationMeta('codec');
  @override
  late final GeneratedColumn<String> codec = GeneratedColumn<String>(
    'codec',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bitrateMeta = const VerificationMeta(
    'bitrate',
  );
  @override
  late final GeneratedColumn<int> bitrate = GeneratedColumn<int>(
    'bitrate',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _hlsMeta = const VerificationMeta('hls');
  @override
  late final GeneratedColumn<bool> hls = GeneratedColumn<bool>(
    'hls',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hls" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _countryCodeMeta = const VerificationMeta(
    'countryCode',
  );
  @override
  late final GeneratedColumn<String> countryCode = GeneratedColumn<String>(
    'country_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _logoUrlMeta = const VerificationMeta(
    'logoUrl',
  );
  @override
  late final GeneratedColumn<String> logoUrl = GeneratedColumn<String>(
    'logo_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _directoryUuidMeta = const VerificationMeta(
    'directoryUuid',
  );
  @override
  late final GeneratedColumn<String> directoryUuid = GeneratedColumn<String>(
    'directory_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    streamUrl,
    homepage,
    favorite,
    addedAtMs,
    lastPlayedAtMs,
    codec,
    bitrate,
    hls,
    countryCode,
    language,
    tags,
    logoUrl,
    directoryUuid,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'radio_stations';
  @override
  VerificationContext validateIntegrity(
    Insertable<RadioStation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('stream_url')) {
      context.handle(
        _streamUrlMeta,
        streamUrl.isAcceptableOrUnknown(data['stream_url']!, _streamUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_streamUrlMeta);
    }
    if (data.containsKey('homepage')) {
      context.handle(
        _homepageMeta,
        homepage.isAcceptableOrUnknown(data['homepage']!, _homepageMeta),
      );
    }
    if (data.containsKey('favorite')) {
      context.handle(
        _favoriteMeta,
        favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta),
      );
    }
    if (data.containsKey('added_at_ms')) {
      context.handle(
        _addedAtMsMeta,
        addedAtMs.isAcceptableOrUnknown(data['added_at_ms']!, _addedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMsMeta);
    }
    if (data.containsKey('last_played_at_ms')) {
      context.handle(
        _lastPlayedAtMsMeta,
        lastPlayedAtMs.isAcceptableOrUnknown(
          data['last_played_at_ms']!,
          _lastPlayedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('codec')) {
      context.handle(
        _codecMeta,
        codec.isAcceptableOrUnknown(data['codec']!, _codecMeta),
      );
    }
    if (data.containsKey('bitrate')) {
      context.handle(
        _bitrateMeta,
        bitrate.isAcceptableOrUnknown(data['bitrate']!, _bitrateMeta),
      );
    }
    if (data.containsKey('hls')) {
      context.handle(
        _hlsMeta,
        hls.isAcceptableOrUnknown(data['hls']!, _hlsMeta),
      );
    }
    if (data.containsKey('country_code')) {
      context.handle(
        _countryCodeMeta,
        countryCode.isAcceptableOrUnknown(
          data['country_code']!,
          _countryCodeMeta,
        ),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    }
    if (data.containsKey('logo_url')) {
      context.handle(
        _logoUrlMeta,
        logoUrl.isAcceptableOrUnknown(data['logo_url']!, _logoUrlMeta),
      );
    }
    if (data.containsKey('directory_uuid')) {
      context.handle(
        _directoryUuidMeta,
        directoryUuid.isAcceptableOrUnknown(
          data['directory_uuid']!,
          _directoryUuidMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RadioStation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RadioStation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      streamUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stream_url'],
      )!,
      homepage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}homepage'],
      )!,
      favorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}favorite'],
      )!,
      addedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at_ms'],
      )!,
      lastPlayedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_played_at_ms'],
      ),
      codec: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}codec'],
      )!,
      bitrate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bitrate'],
      )!,
      hls: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hls'],
      )!,
      countryCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_code'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      )!,
      logoUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logo_url'],
      )!,
      directoryUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}directory_uuid'],
      )!,
    );
  }

  @override
  $RadioStationsTable createAlias(String alias) {
    return $RadioStationsTable(attachedDatabase, alias);
  }
}

class RadioStation extends DataClass implements Insertable<RadioStation> {
  final String id;
  final String name;
  final String streamUrl;
  final String homepage;
  final bool favorite;
  final int addedAtMs;
  final int? lastPlayedAtMs;

  /// What the directory or the stream itself reported (schema 12); empty or
  /// zero when unknown.
  final String codec;
  final int bitrate;
  final bool hls;
  final String countryCode;
  final String language;

  /// Comma-separated genre tags.
  final String tags;

  /// The station's own logo address (HTTPS only). Loaded only when the
  /// listener turns on station logos.
  final String logoUrl;
  final String directoryUuid;
  const RadioStation({
    required this.id,
    required this.name,
    required this.streamUrl,
    required this.homepage,
    required this.favorite,
    required this.addedAtMs,
    this.lastPlayedAtMs,
    required this.codec,
    required this.bitrate,
    required this.hls,
    required this.countryCode,
    required this.language,
    required this.tags,
    required this.logoUrl,
    required this.directoryUuid,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['stream_url'] = Variable<String>(streamUrl);
    map['homepage'] = Variable<String>(homepage);
    map['favorite'] = Variable<bool>(favorite);
    map['added_at_ms'] = Variable<int>(addedAtMs);
    if (!nullToAbsent || lastPlayedAtMs != null) {
      map['last_played_at_ms'] = Variable<int>(lastPlayedAtMs);
    }
    map['codec'] = Variable<String>(codec);
    map['bitrate'] = Variable<int>(bitrate);
    map['hls'] = Variable<bool>(hls);
    map['country_code'] = Variable<String>(countryCode);
    map['language'] = Variable<String>(language);
    map['tags'] = Variable<String>(tags);
    map['logo_url'] = Variable<String>(logoUrl);
    map['directory_uuid'] = Variable<String>(directoryUuid);
    return map;
  }

  RadioStationsCompanion toCompanion(bool nullToAbsent) {
    return RadioStationsCompanion(
      id: Value(id),
      name: Value(name),
      streamUrl: Value(streamUrl),
      homepage: Value(homepage),
      favorite: Value(favorite),
      addedAtMs: Value(addedAtMs),
      lastPlayedAtMs: lastPlayedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayedAtMs),
      codec: Value(codec),
      bitrate: Value(bitrate),
      hls: Value(hls),
      countryCode: Value(countryCode),
      language: Value(language),
      tags: Value(tags),
      logoUrl: Value(logoUrl),
      directoryUuid: Value(directoryUuid),
    );
  }

  factory RadioStation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RadioStation(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      streamUrl: serializer.fromJson<String>(json['streamUrl']),
      homepage: serializer.fromJson<String>(json['homepage']),
      favorite: serializer.fromJson<bool>(json['favorite']),
      addedAtMs: serializer.fromJson<int>(json['addedAtMs']),
      lastPlayedAtMs: serializer.fromJson<int?>(json['lastPlayedAtMs']),
      codec: serializer.fromJson<String>(json['codec']),
      bitrate: serializer.fromJson<int>(json['bitrate']),
      hls: serializer.fromJson<bool>(json['hls']),
      countryCode: serializer.fromJson<String>(json['countryCode']),
      language: serializer.fromJson<String>(json['language']),
      tags: serializer.fromJson<String>(json['tags']),
      logoUrl: serializer.fromJson<String>(json['logoUrl']),
      directoryUuid: serializer.fromJson<String>(json['directoryUuid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'streamUrl': serializer.toJson<String>(streamUrl),
      'homepage': serializer.toJson<String>(homepage),
      'favorite': serializer.toJson<bool>(favorite),
      'addedAtMs': serializer.toJson<int>(addedAtMs),
      'lastPlayedAtMs': serializer.toJson<int?>(lastPlayedAtMs),
      'codec': serializer.toJson<String>(codec),
      'bitrate': serializer.toJson<int>(bitrate),
      'hls': serializer.toJson<bool>(hls),
      'countryCode': serializer.toJson<String>(countryCode),
      'language': serializer.toJson<String>(language),
      'tags': serializer.toJson<String>(tags),
      'logoUrl': serializer.toJson<String>(logoUrl),
      'directoryUuid': serializer.toJson<String>(directoryUuid),
    };
  }

  RadioStation copyWith({
    String? id,
    String? name,
    String? streamUrl,
    String? homepage,
    bool? favorite,
    int? addedAtMs,
    Value<int?> lastPlayedAtMs = const Value.absent(),
    String? codec,
    int? bitrate,
    bool? hls,
    String? countryCode,
    String? language,
    String? tags,
    String? logoUrl,
    String? directoryUuid,
  }) => RadioStation(
    id: id ?? this.id,
    name: name ?? this.name,
    streamUrl: streamUrl ?? this.streamUrl,
    homepage: homepage ?? this.homepage,
    favorite: favorite ?? this.favorite,
    addedAtMs: addedAtMs ?? this.addedAtMs,
    lastPlayedAtMs: lastPlayedAtMs.present
        ? lastPlayedAtMs.value
        : this.lastPlayedAtMs,
    codec: codec ?? this.codec,
    bitrate: bitrate ?? this.bitrate,
    hls: hls ?? this.hls,
    countryCode: countryCode ?? this.countryCode,
    language: language ?? this.language,
    tags: tags ?? this.tags,
    logoUrl: logoUrl ?? this.logoUrl,
    directoryUuid: directoryUuid ?? this.directoryUuid,
  );
  RadioStation copyWithCompanion(RadioStationsCompanion data) {
    return RadioStation(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      streamUrl: data.streamUrl.present ? data.streamUrl.value : this.streamUrl,
      homepage: data.homepage.present ? data.homepage.value : this.homepage,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      addedAtMs: data.addedAtMs.present ? data.addedAtMs.value : this.addedAtMs,
      lastPlayedAtMs: data.lastPlayedAtMs.present
          ? data.lastPlayedAtMs.value
          : this.lastPlayedAtMs,
      codec: data.codec.present ? data.codec.value : this.codec,
      bitrate: data.bitrate.present ? data.bitrate.value : this.bitrate,
      hls: data.hls.present ? data.hls.value : this.hls,
      countryCode: data.countryCode.present
          ? data.countryCode.value
          : this.countryCode,
      language: data.language.present ? data.language.value : this.language,
      tags: data.tags.present ? data.tags.value : this.tags,
      logoUrl: data.logoUrl.present ? data.logoUrl.value : this.logoUrl,
      directoryUuid: data.directoryUuid.present
          ? data.directoryUuid.value
          : this.directoryUuid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RadioStation(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('streamUrl: $streamUrl, ')
          ..write('homepage: $homepage, ')
          ..write('favorite: $favorite, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('lastPlayedAtMs: $lastPlayedAtMs, ')
          ..write('codec: $codec, ')
          ..write('bitrate: $bitrate, ')
          ..write('hls: $hls, ')
          ..write('countryCode: $countryCode, ')
          ..write('language: $language, ')
          ..write('tags: $tags, ')
          ..write('logoUrl: $logoUrl, ')
          ..write('directoryUuid: $directoryUuid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    streamUrl,
    homepage,
    favorite,
    addedAtMs,
    lastPlayedAtMs,
    codec,
    bitrate,
    hls,
    countryCode,
    language,
    tags,
    logoUrl,
    directoryUuid,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RadioStation &&
          other.id == this.id &&
          other.name == this.name &&
          other.streamUrl == this.streamUrl &&
          other.homepage == this.homepage &&
          other.favorite == this.favorite &&
          other.addedAtMs == this.addedAtMs &&
          other.lastPlayedAtMs == this.lastPlayedAtMs &&
          other.codec == this.codec &&
          other.bitrate == this.bitrate &&
          other.hls == this.hls &&
          other.countryCode == this.countryCode &&
          other.language == this.language &&
          other.tags == this.tags &&
          other.logoUrl == this.logoUrl &&
          other.directoryUuid == this.directoryUuid);
}

class RadioStationsCompanion extends UpdateCompanion<RadioStation> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> streamUrl;
  final Value<String> homepage;
  final Value<bool> favorite;
  final Value<int> addedAtMs;
  final Value<int?> lastPlayedAtMs;
  final Value<String> codec;
  final Value<int> bitrate;
  final Value<bool> hls;
  final Value<String> countryCode;
  final Value<String> language;
  final Value<String> tags;
  final Value<String> logoUrl;
  final Value<String> directoryUuid;
  final Value<int> rowid;
  const RadioStationsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.streamUrl = const Value.absent(),
    this.homepage = const Value.absent(),
    this.favorite = const Value.absent(),
    this.addedAtMs = const Value.absent(),
    this.lastPlayedAtMs = const Value.absent(),
    this.codec = const Value.absent(),
    this.bitrate = const Value.absent(),
    this.hls = const Value.absent(),
    this.countryCode = const Value.absent(),
    this.language = const Value.absent(),
    this.tags = const Value.absent(),
    this.logoUrl = const Value.absent(),
    this.directoryUuid = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RadioStationsCompanion.insert({
    required String id,
    required String name,
    required String streamUrl,
    this.homepage = const Value.absent(),
    this.favorite = const Value.absent(),
    required int addedAtMs,
    this.lastPlayedAtMs = const Value.absent(),
    this.codec = const Value.absent(),
    this.bitrate = const Value.absent(),
    this.hls = const Value.absent(),
    this.countryCode = const Value.absent(),
    this.language = const Value.absent(),
    this.tags = const Value.absent(),
    this.logoUrl = const Value.absent(),
    this.directoryUuid = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       streamUrl = Value(streamUrl),
       addedAtMs = Value(addedAtMs);
  static Insertable<RadioStation> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? streamUrl,
    Expression<String>? homepage,
    Expression<bool>? favorite,
    Expression<int>? addedAtMs,
    Expression<int>? lastPlayedAtMs,
    Expression<String>? codec,
    Expression<int>? bitrate,
    Expression<bool>? hls,
    Expression<String>? countryCode,
    Expression<String>? language,
    Expression<String>? tags,
    Expression<String>? logoUrl,
    Expression<String>? directoryUuid,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (streamUrl != null) 'stream_url': streamUrl,
      if (homepage != null) 'homepage': homepage,
      if (favorite != null) 'favorite': favorite,
      if (addedAtMs != null) 'added_at_ms': addedAtMs,
      if (lastPlayedAtMs != null) 'last_played_at_ms': lastPlayedAtMs,
      if (codec != null) 'codec': codec,
      if (bitrate != null) 'bitrate': bitrate,
      if (hls != null) 'hls': hls,
      if (countryCode != null) 'country_code': countryCode,
      if (language != null) 'language': language,
      if (tags != null) 'tags': tags,
      if (logoUrl != null) 'logo_url': logoUrl,
      if (directoryUuid != null) 'directory_uuid': directoryUuid,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RadioStationsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? streamUrl,
    Value<String>? homepage,
    Value<bool>? favorite,
    Value<int>? addedAtMs,
    Value<int?>? lastPlayedAtMs,
    Value<String>? codec,
    Value<int>? bitrate,
    Value<bool>? hls,
    Value<String>? countryCode,
    Value<String>? language,
    Value<String>? tags,
    Value<String>? logoUrl,
    Value<String>? directoryUuid,
    Value<int>? rowid,
  }) {
    return RadioStationsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      streamUrl: streamUrl ?? this.streamUrl,
      homepage: homepage ?? this.homepage,
      favorite: favorite ?? this.favorite,
      addedAtMs: addedAtMs ?? this.addedAtMs,
      lastPlayedAtMs: lastPlayedAtMs ?? this.lastPlayedAtMs,
      codec: codec ?? this.codec,
      bitrate: bitrate ?? this.bitrate,
      hls: hls ?? this.hls,
      countryCode: countryCode ?? this.countryCode,
      language: language ?? this.language,
      tags: tags ?? this.tags,
      logoUrl: logoUrl ?? this.logoUrl,
      directoryUuid: directoryUuid ?? this.directoryUuid,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (streamUrl.present) {
      map['stream_url'] = Variable<String>(streamUrl.value);
    }
    if (homepage.present) {
      map['homepage'] = Variable<String>(homepage.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<bool>(favorite.value);
    }
    if (addedAtMs.present) {
      map['added_at_ms'] = Variable<int>(addedAtMs.value);
    }
    if (lastPlayedAtMs.present) {
      map['last_played_at_ms'] = Variable<int>(lastPlayedAtMs.value);
    }
    if (codec.present) {
      map['codec'] = Variable<String>(codec.value);
    }
    if (bitrate.present) {
      map['bitrate'] = Variable<int>(bitrate.value);
    }
    if (hls.present) {
      map['hls'] = Variable<bool>(hls.value);
    }
    if (countryCode.present) {
      map['country_code'] = Variable<String>(countryCode.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (logoUrl.present) {
      map['logo_url'] = Variable<String>(logoUrl.value);
    }
    if (directoryUuid.present) {
      map['directory_uuid'] = Variable<String>(directoryUuid.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RadioStationsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('streamUrl: $streamUrl, ')
          ..write('homepage: $homepage, ')
          ..write('favorite: $favorite, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('lastPlayedAtMs: $lastPlayedAtMs, ')
          ..write('codec: $codec, ')
          ..write('bitrate: $bitrate, ')
          ..write('hls: $hls, ')
          ..write('countryCode: $countryCode, ')
          ..write('language: $language, ')
          ..write('tags: $tags, ')
          ..write('logoUrl: $logoUrl, ')
          ..write('directoryUuid: $directoryUuid, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PodcastsTable extends Podcasts with TableInfo<$PodcastsTable, Podcast> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PodcastsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _feedUrlMeta = const VerificationMeta(
    'feedUrl',
  );
  @override
  late final GeneratedColumn<String> feedUrl = GeneratedColumn<String>(
    'feed_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isPrivateMeta = const VerificationMeta(
    'isPrivate',
  );
  @override
  late final GeneratedColumn<bool> isPrivate = GeneratedColumn<bool>(
    'is_private',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_private" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _homepageMeta = const VerificationMeta(
    'homepage',
  );
  @override
  late final GeneratedColumn<String> homepage = GeneratedColumn<String>(
    'homepage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _imageUrlMeta = const VerificationMeta(
    'imageUrl',
  );
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
    'image_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _licenseMeta = const VerificationMeta(
    'license',
  );
  @override
  late final GeneratedColumn<String> license = GeneratedColumn<String>(
    'license',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _licenseUrlMeta = const VerificationMeta(
    'licenseUrl',
  );
  @override
  late final GeneratedColumn<String> licenseUrl = GeneratedColumn<String>(
    'license_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _autoDownloadMeta = const VerificationMeta(
    'autoDownload',
  );
  @override
  late final GeneratedColumn<bool> autoDownload = GeneratedColumn<bool>(
    'auto_download',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_download" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _etagMeta = const VerificationMeta('etag');
  @override
  late final GeneratedColumn<String> etag = GeneratedColumn<String>(
    'etag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lastModifiedMeta = const VerificationMeta(
    'lastModified',
  );
  @override
  late final GeneratedColumn<String> lastModified = GeneratedColumn<String>(
    'last_modified',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lastRefreshedAtMsMeta = const VerificationMeta(
    'lastRefreshedAtMs',
  );
  @override
  late final GeneratedColumn<int> lastRefreshedAtMs = GeneratedColumn<int>(
    'last_refreshed_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addedAtMsMeta = const VerificationMeta(
    'addedAtMs',
  );
  @override
  late final GeneratedColumn<int> addedAtMs = GeneratedColumn<int>(
    'added_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    author,
    description,
    feedUrl,
    isPrivate,
    homepage,
    imageUrl,
    license,
    licenseUrl,
    autoDownload,
    etag,
    lastModified,
    lastRefreshedAtMs,
    addedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'podcasts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Podcast> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('feed_url')) {
      context.handle(
        _feedUrlMeta,
        feedUrl.isAcceptableOrUnknown(data['feed_url']!, _feedUrlMeta),
      );
    }
    if (data.containsKey('is_private')) {
      context.handle(
        _isPrivateMeta,
        isPrivate.isAcceptableOrUnknown(data['is_private']!, _isPrivateMeta),
      );
    }
    if (data.containsKey('homepage')) {
      context.handle(
        _homepageMeta,
        homepage.isAcceptableOrUnknown(data['homepage']!, _homepageMeta),
      );
    }
    if (data.containsKey('image_url')) {
      context.handle(
        _imageUrlMeta,
        imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta),
      );
    }
    if (data.containsKey('license')) {
      context.handle(
        _licenseMeta,
        license.isAcceptableOrUnknown(data['license']!, _licenseMeta),
      );
    }
    if (data.containsKey('license_url')) {
      context.handle(
        _licenseUrlMeta,
        licenseUrl.isAcceptableOrUnknown(data['license_url']!, _licenseUrlMeta),
      );
    }
    if (data.containsKey('auto_download')) {
      context.handle(
        _autoDownloadMeta,
        autoDownload.isAcceptableOrUnknown(
          data['auto_download']!,
          _autoDownloadMeta,
        ),
      );
    }
    if (data.containsKey('etag')) {
      context.handle(
        _etagMeta,
        etag.isAcceptableOrUnknown(data['etag']!, _etagMeta),
      );
    }
    if (data.containsKey('last_modified')) {
      context.handle(
        _lastModifiedMeta,
        lastModified.isAcceptableOrUnknown(
          data['last_modified']!,
          _lastModifiedMeta,
        ),
      );
    }
    if (data.containsKey('last_refreshed_at_ms')) {
      context.handle(
        _lastRefreshedAtMsMeta,
        lastRefreshedAtMs.isAcceptableOrUnknown(
          data['last_refreshed_at_ms']!,
          _lastRefreshedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('added_at_ms')) {
      context.handle(
        _addedAtMsMeta,
        addedAtMs.isAcceptableOrUnknown(data['added_at_ms']!, _addedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Podcast map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Podcast(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      feedUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_url'],
      )!,
      isPrivate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_private'],
      )!,
      homepage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}homepage'],
      )!,
      imageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_url'],
      )!,
      license: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license'],
      )!,
      licenseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license_url'],
      )!,
      autoDownload: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_download'],
      )!,
      etag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}etag'],
      )!,
      lastModified: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_modified'],
      )!,
      lastRefreshedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_refreshed_at_ms'],
      ),
      addedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at_ms'],
      )!,
    );
  }

  @override
  $PodcastsTable createAlias(String alias) {
    return $PodcastsTable(attachedDatabase, alias);
  }
}

class Podcast extends DataClass implements Insertable<Podcast> {
  final String id;
  final String title;
  final String author;
  final String description;
  final String feedUrl;
  final bool isPrivate;
  final String homepage;
  final String imageUrl;

  /// Podcasting 2.0 `<podcast:license>` (schema 13), or empty.
  final String license;
  final String licenseUrl;

  /// Download new episodes on refresh, within the storage limit (schema 14).
  final bool autoDownload;
  final String etag;
  final String lastModified;
  final int? lastRefreshedAtMs;
  final int addedAtMs;
  const Podcast({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.feedUrl,
    required this.isPrivate,
    required this.homepage,
    required this.imageUrl,
    required this.license,
    required this.licenseUrl,
    required this.autoDownload,
    required this.etag,
    required this.lastModified,
    this.lastRefreshedAtMs,
    required this.addedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['author'] = Variable<String>(author);
    map['description'] = Variable<String>(description);
    map['feed_url'] = Variable<String>(feedUrl);
    map['is_private'] = Variable<bool>(isPrivate);
    map['homepage'] = Variable<String>(homepage);
    map['image_url'] = Variable<String>(imageUrl);
    map['license'] = Variable<String>(license);
    map['license_url'] = Variable<String>(licenseUrl);
    map['auto_download'] = Variable<bool>(autoDownload);
    map['etag'] = Variable<String>(etag);
    map['last_modified'] = Variable<String>(lastModified);
    if (!nullToAbsent || lastRefreshedAtMs != null) {
      map['last_refreshed_at_ms'] = Variable<int>(lastRefreshedAtMs);
    }
    map['added_at_ms'] = Variable<int>(addedAtMs);
    return map;
  }

  PodcastsCompanion toCompanion(bool nullToAbsent) {
    return PodcastsCompanion(
      id: Value(id),
      title: Value(title),
      author: Value(author),
      description: Value(description),
      feedUrl: Value(feedUrl),
      isPrivate: Value(isPrivate),
      homepage: Value(homepage),
      imageUrl: Value(imageUrl),
      license: Value(license),
      licenseUrl: Value(licenseUrl),
      autoDownload: Value(autoDownload),
      etag: Value(etag),
      lastModified: Value(lastModified),
      lastRefreshedAtMs: lastRefreshedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastRefreshedAtMs),
      addedAtMs: Value(addedAtMs),
    );
  }

  factory Podcast.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Podcast(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      author: serializer.fromJson<String>(json['author']),
      description: serializer.fromJson<String>(json['description']),
      feedUrl: serializer.fromJson<String>(json['feedUrl']),
      isPrivate: serializer.fromJson<bool>(json['isPrivate']),
      homepage: serializer.fromJson<String>(json['homepage']),
      imageUrl: serializer.fromJson<String>(json['imageUrl']),
      license: serializer.fromJson<String>(json['license']),
      licenseUrl: serializer.fromJson<String>(json['licenseUrl']),
      autoDownload: serializer.fromJson<bool>(json['autoDownload']),
      etag: serializer.fromJson<String>(json['etag']),
      lastModified: serializer.fromJson<String>(json['lastModified']),
      lastRefreshedAtMs: serializer.fromJson<int?>(json['lastRefreshedAtMs']),
      addedAtMs: serializer.fromJson<int>(json['addedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'author': serializer.toJson<String>(author),
      'description': serializer.toJson<String>(description),
      'feedUrl': serializer.toJson<String>(feedUrl),
      'isPrivate': serializer.toJson<bool>(isPrivate),
      'homepage': serializer.toJson<String>(homepage),
      'imageUrl': serializer.toJson<String>(imageUrl),
      'license': serializer.toJson<String>(license),
      'licenseUrl': serializer.toJson<String>(licenseUrl),
      'autoDownload': serializer.toJson<bool>(autoDownload),
      'etag': serializer.toJson<String>(etag),
      'lastModified': serializer.toJson<String>(lastModified),
      'lastRefreshedAtMs': serializer.toJson<int?>(lastRefreshedAtMs),
      'addedAtMs': serializer.toJson<int>(addedAtMs),
    };
  }

  Podcast copyWith({
    String? id,
    String? title,
    String? author,
    String? description,
    String? feedUrl,
    bool? isPrivate,
    String? homepage,
    String? imageUrl,
    String? license,
    String? licenseUrl,
    bool? autoDownload,
    String? etag,
    String? lastModified,
    Value<int?> lastRefreshedAtMs = const Value.absent(),
    int? addedAtMs,
  }) => Podcast(
    id: id ?? this.id,
    title: title ?? this.title,
    author: author ?? this.author,
    description: description ?? this.description,
    feedUrl: feedUrl ?? this.feedUrl,
    isPrivate: isPrivate ?? this.isPrivate,
    homepage: homepage ?? this.homepage,
    imageUrl: imageUrl ?? this.imageUrl,
    license: license ?? this.license,
    licenseUrl: licenseUrl ?? this.licenseUrl,
    autoDownload: autoDownload ?? this.autoDownload,
    etag: etag ?? this.etag,
    lastModified: lastModified ?? this.lastModified,
    lastRefreshedAtMs: lastRefreshedAtMs.present
        ? lastRefreshedAtMs.value
        : this.lastRefreshedAtMs,
    addedAtMs: addedAtMs ?? this.addedAtMs,
  );
  Podcast copyWithCompanion(PodcastsCompanion data) {
    return Podcast(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      author: data.author.present ? data.author.value : this.author,
      description: data.description.present
          ? data.description.value
          : this.description,
      feedUrl: data.feedUrl.present ? data.feedUrl.value : this.feedUrl,
      isPrivate: data.isPrivate.present ? data.isPrivate.value : this.isPrivate,
      homepage: data.homepage.present ? data.homepage.value : this.homepage,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      license: data.license.present ? data.license.value : this.license,
      licenseUrl: data.licenseUrl.present
          ? data.licenseUrl.value
          : this.licenseUrl,
      autoDownload: data.autoDownload.present
          ? data.autoDownload.value
          : this.autoDownload,
      etag: data.etag.present ? data.etag.value : this.etag,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
      lastRefreshedAtMs: data.lastRefreshedAtMs.present
          ? data.lastRefreshedAtMs.value
          : this.lastRefreshedAtMs,
      addedAtMs: data.addedAtMs.present ? data.addedAtMs.value : this.addedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Podcast(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('description: $description, ')
          ..write('feedUrl: $feedUrl, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('homepage: $homepage, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('license: $license, ')
          ..write('licenseUrl: $licenseUrl, ')
          ..write('autoDownload: $autoDownload, ')
          ..write('etag: $etag, ')
          ..write('lastModified: $lastModified, ')
          ..write('lastRefreshedAtMs: $lastRefreshedAtMs, ')
          ..write('addedAtMs: $addedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    author,
    description,
    feedUrl,
    isPrivate,
    homepage,
    imageUrl,
    license,
    licenseUrl,
    autoDownload,
    etag,
    lastModified,
    lastRefreshedAtMs,
    addedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Podcast &&
          other.id == this.id &&
          other.title == this.title &&
          other.author == this.author &&
          other.description == this.description &&
          other.feedUrl == this.feedUrl &&
          other.isPrivate == this.isPrivate &&
          other.homepage == this.homepage &&
          other.imageUrl == this.imageUrl &&
          other.license == this.license &&
          other.licenseUrl == this.licenseUrl &&
          other.autoDownload == this.autoDownload &&
          other.etag == this.etag &&
          other.lastModified == this.lastModified &&
          other.lastRefreshedAtMs == this.lastRefreshedAtMs &&
          other.addedAtMs == this.addedAtMs);
}

class PodcastsCompanion extends UpdateCompanion<Podcast> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> author;
  final Value<String> description;
  final Value<String> feedUrl;
  final Value<bool> isPrivate;
  final Value<String> homepage;
  final Value<String> imageUrl;
  final Value<String> license;
  final Value<String> licenseUrl;
  final Value<bool> autoDownload;
  final Value<String> etag;
  final Value<String> lastModified;
  final Value<int?> lastRefreshedAtMs;
  final Value<int> addedAtMs;
  final Value<int> rowid;
  const PodcastsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.author = const Value.absent(),
    this.description = const Value.absent(),
    this.feedUrl = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.homepage = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.license = const Value.absent(),
    this.licenseUrl = const Value.absent(),
    this.autoDownload = const Value.absent(),
    this.etag = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.lastRefreshedAtMs = const Value.absent(),
    this.addedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PodcastsCompanion.insert({
    required String id,
    required String title,
    this.author = const Value.absent(),
    this.description = const Value.absent(),
    this.feedUrl = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.homepage = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.license = const Value.absent(),
    this.licenseUrl = const Value.absent(),
    this.autoDownload = const Value.absent(),
    this.etag = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.lastRefreshedAtMs = const Value.absent(),
    required int addedAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       addedAtMs = Value(addedAtMs);
  static Insertable<Podcast> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? author,
    Expression<String>? description,
    Expression<String>? feedUrl,
    Expression<bool>? isPrivate,
    Expression<String>? homepage,
    Expression<String>? imageUrl,
    Expression<String>? license,
    Expression<String>? licenseUrl,
    Expression<bool>? autoDownload,
    Expression<String>? etag,
    Expression<String>? lastModified,
    Expression<int>? lastRefreshedAtMs,
    Expression<int>? addedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (author != null) 'author': author,
      if (description != null) 'description': description,
      if (feedUrl != null) 'feed_url': feedUrl,
      if (isPrivate != null) 'is_private': isPrivate,
      if (homepage != null) 'homepage': homepage,
      if (imageUrl != null) 'image_url': imageUrl,
      if (license != null) 'license': license,
      if (licenseUrl != null) 'license_url': licenseUrl,
      if (autoDownload != null) 'auto_download': autoDownload,
      if (etag != null) 'etag': etag,
      if (lastModified != null) 'last_modified': lastModified,
      if (lastRefreshedAtMs != null) 'last_refreshed_at_ms': lastRefreshedAtMs,
      if (addedAtMs != null) 'added_at_ms': addedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PodcastsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? author,
    Value<String>? description,
    Value<String>? feedUrl,
    Value<bool>? isPrivate,
    Value<String>? homepage,
    Value<String>? imageUrl,
    Value<String>? license,
    Value<String>? licenseUrl,
    Value<bool>? autoDownload,
    Value<String>? etag,
    Value<String>? lastModified,
    Value<int?>? lastRefreshedAtMs,
    Value<int>? addedAtMs,
    Value<int>? rowid,
  }) {
    return PodcastsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      description: description ?? this.description,
      feedUrl: feedUrl ?? this.feedUrl,
      isPrivate: isPrivate ?? this.isPrivate,
      homepage: homepage ?? this.homepage,
      imageUrl: imageUrl ?? this.imageUrl,
      license: license ?? this.license,
      licenseUrl: licenseUrl ?? this.licenseUrl,
      autoDownload: autoDownload ?? this.autoDownload,
      etag: etag ?? this.etag,
      lastModified: lastModified ?? this.lastModified,
      lastRefreshedAtMs: lastRefreshedAtMs ?? this.lastRefreshedAtMs,
      addedAtMs: addedAtMs ?? this.addedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (feedUrl.present) {
      map['feed_url'] = Variable<String>(feedUrl.value);
    }
    if (isPrivate.present) {
      map['is_private'] = Variable<bool>(isPrivate.value);
    }
    if (homepage.present) {
      map['homepage'] = Variable<String>(homepage.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (license.present) {
      map['license'] = Variable<String>(license.value);
    }
    if (licenseUrl.present) {
      map['license_url'] = Variable<String>(licenseUrl.value);
    }
    if (autoDownload.present) {
      map['auto_download'] = Variable<bool>(autoDownload.value);
    }
    if (etag.present) {
      map['etag'] = Variable<String>(etag.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<String>(lastModified.value);
    }
    if (lastRefreshedAtMs.present) {
      map['last_refreshed_at_ms'] = Variable<int>(lastRefreshedAtMs.value);
    }
    if (addedAtMs.present) {
      map['added_at_ms'] = Variable<int>(addedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PodcastsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('description: $description, ')
          ..write('feedUrl: $feedUrl, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('homepage: $homepage, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('license: $license, ')
          ..write('licenseUrl: $licenseUrl, ')
          ..write('autoDownload: $autoDownload, ')
          ..write('etag: $etag, ')
          ..write('lastModified: $lastModified, ')
          ..write('lastRefreshedAtMs: $lastRefreshedAtMs, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PodcastEpisodesTable extends PodcastEpisodes
    with TableInfo<$PodcastEpisodesTable, PodcastEpisode> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PodcastEpisodesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _podcastIdMeta = const VerificationMeta(
    'podcastId',
  );
  @override
  late final GeneratedColumn<String> podcastId = GeneratedColumn<String>(
    'podcast_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES podcasts(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _episodeKeyMeta = const VerificationMeta(
    'episodeKey',
  );
  @override
  late final GeneratedColumn<String> episodeKey = GeneratedColumn<String>(
    'episode_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enclosureUrlMeta = const VerificationMeta(
    'enclosureUrl',
  );
  @override
  late final GeneratedColumn<String> enclosureUrl = GeneratedColumn<String>(
    'enclosure_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lengthBytesMeta = const VerificationMeta(
    'lengthBytes',
  );
  @override
  late final GeneratedColumn<int> lengthBytes = GeneratedColumn<int>(
    'length_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publishedAtMsMeta = const VerificationMeta(
    'publishedAtMs',
  );
  @override
  late final GeneratedColumn<int> publishedAtMs = GeneratedColumn<int>(
    'published_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _feedOrderMeta = const VerificationMeta(
    'feedOrder',
  );
  @override
  late final GeneratedColumn<int> feedOrder = GeneratedColumn<int>(
    'feed_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NULL REFERENCES books(id) ON DELETE SET NULL',
  );
  static const VerificationMeta _firstSeenAtMsMeta = const VerificationMeta(
    'firstSeenAtMs',
  );
  @override
  late final GeneratedColumn<int> firstSeenAtMs = GeneratedColumn<int>(
    'first_seen_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chaptersUrlMeta = const VerificationMeta(
    'chaptersUrl',
  );
  @override
  late final GeneratedColumn<String> chaptersUrl = GeneratedColumn<String>(
    'chapters_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _transcriptUrlMeta = const VerificationMeta(
    'transcriptUrl',
  );
  @override
  late final GeneratedColumn<String> transcriptUrl = GeneratedColumn<String>(
    'transcript_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _transcriptTypeMeta = const VerificationMeta(
    'transcriptType',
  );
  @override
  late final GeneratedColumn<String> transcriptType = GeneratedColumn<String>(
    'transcript_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _transcriptLanguageMeta =
      const VerificationMeta('transcriptLanguage');
  @override
  late final GeneratedColumn<String> transcriptLanguage =
      GeneratedColumn<String>(
        'transcript_language',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    podcastId,
    episodeKey,
    title,
    enclosureUrl,
    mimeType,
    lengthBytes,
    publishedAtMs,
    durationMs,
    description,
    feedOrder,
    bookId,
    firstSeenAtMs,
    chaptersUrl,
    transcriptUrl,
    transcriptType,
    transcriptLanguage,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'podcast_episodes';
  @override
  VerificationContext validateIntegrity(
    Insertable<PodcastEpisode> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('podcast_id')) {
      context.handle(
        _podcastIdMeta,
        podcastId.isAcceptableOrUnknown(data['podcast_id']!, _podcastIdMeta),
      );
    } else if (isInserting) {
      context.missing(_podcastIdMeta);
    }
    if (data.containsKey('episode_key')) {
      context.handle(
        _episodeKeyMeta,
        episodeKey.isAcceptableOrUnknown(data['episode_key']!, _episodeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_episodeKeyMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('enclosure_url')) {
      context.handle(
        _enclosureUrlMeta,
        enclosureUrl.isAcceptableOrUnknown(
          data['enclosure_url']!,
          _enclosureUrlMeta,
        ),
      );
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('length_bytes')) {
      context.handle(
        _lengthBytesMeta,
        lengthBytes.isAcceptableOrUnknown(
          data['length_bytes']!,
          _lengthBytesMeta,
        ),
      );
    }
    if (data.containsKey('published_at_ms')) {
      context.handle(
        _publishedAtMsMeta,
        publishedAtMs.isAcceptableOrUnknown(
          data['published_at_ms']!,
          _publishedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('feed_order')) {
      context.handle(
        _feedOrderMeta,
        feedOrder.isAcceptableOrUnknown(data['feed_order']!, _feedOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_feedOrderMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    }
    if (data.containsKey('first_seen_at_ms')) {
      context.handle(
        _firstSeenAtMsMeta,
        firstSeenAtMs.isAcceptableOrUnknown(
          data['first_seen_at_ms']!,
          _firstSeenAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_firstSeenAtMsMeta);
    }
    if (data.containsKey('chapters_url')) {
      context.handle(
        _chaptersUrlMeta,
        chaptersUrl.isAcceptableOrUnknown(
          data['chapters_url']!,
          _chaptersUrlMeta,
        ),
      );
    }
    if (data.containsKey('transcript_url')) {
      context.handle(
        _transcriptUrlMeta,
        transcriptUrl.isAcceptableOrUnknown(
          data['transcript_url']!,
          _transcriptUrlMeta,
        ),
      );
    }
    if (data.containsKey('transcript_type')) {
      context.handle(
        _transcriptTypeMeta,
        transcriptType.isAcceptableOrUnknown(
          data['transcript_type']!,
          _transcriptTypeMeta,
        ),
      );
    }
    if (data.containsKey('transcript_language')) {
      context.handle(
        _transcriptLanguageMeta,
        transcriptLanguage.isAcceptableOrUnknown(
          data['transcript_language']!,
          _transcriptLanguageMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {podcastId, episodeKey},
  ];
  @override
  PodcastEpisode map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PodcastEpisode(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      podcastId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}podcast_id'],
      )!,
      episodeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_key'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      enclosureUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}enclosure_url'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      lengthBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}length_bytes'],
      ),
      publishedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}published_at_ms'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      feedOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}feed_order'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      ),
      firstSeenAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_seen_at_ms'],
      )!,
      chaptersUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapters_url'],
      )!,
      transcriptUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transcript_url'],
      )!,
      transcriptType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transcript_type'],
      )!,
      transcriptLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transcript_language'],
      )!,
    );
  }

  @override
  $PodcastEpisodesTable createAlias(String alias) {
    return $PodcastEpisodesTable(attachedDatabase, alias);
  }
}

class PodcastEpisode extends DataClass implements Insertable<PodcastEpisode> {
  final String id;
  final String podcastId;
  final String episodeKey;
  final String title;
  final String enclosureUrl;
  final String mimeType;
  final int? lengthBytes;
  final int? publishedAtMs;
  final int? durationMs;
  final String description;
  final int feedOrder;
  final String? bookId;
  final int firstSeenAtMs;

  /// Podcasting 2.0 chapters and transcript links (schema 14); empty when
  /// absent or when the feed is private (re-read at download).
  final String chaptersUrl;
  final String transcriptUrl;
  final String transcriptType;
  final String transcriptLanguage;
  const PodcastEpisode({
    required this.id,
    required this.podcastId,
    required this.episodeKey,
    required this.title,
    required this.enclosureUrl,
    required this.mimeType,
    this.lengthBytes,
    this.publishedAtMs,
    this.durationMs,
    required this.description,
    required this.feedOrder,
    this.bookId,
    required this.firstSeenAtMs,
    required this.chaptersUrl,
    required this.transcriptUrl,
    required this.transcriptType,
    required this.transcriptLanguage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['podcast_id'] = Variable<String>(podcastId);
    map['episode_key'] = Variable<String>(episodeKey);
    map['title'] = Variable<String>(title);
    map['enclosure_url'] = Variable<String>(enclosureUrl);
    map['mime_type'] = Variable<String>(mimeType);
    if (!nullToAbsent || lengthBytes != null) {
      map['length_bytes'] = Variable<int>(lengthBytes);
    }
    if (!nullToAbsent || publishedAtMs != null) {
      map['published_at_ms'] = Variable<int>(publishedAtMs);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    map['description'] = Variable<String>(description);
    map['feed_order'] = Variable<int>(feedOrder);
    if (!nullToAbsent || bookId != null) {
      map['book_id'] = Variable<String>(bookId);
    }
    map['first_seen_at_ms'] = Variable<int>(firstSeenAtMs);
    map['chapters_url'] = Variable<String>(chaptersUrl);
    map['transcript_url'] = Variable<String>(transcriptUrl);
    map['transcript_type'] = Variable<String>(transcriptType);
    map['transcript_language'] = Variable<String>(transcriptLanguage);
    return map;
  }

  PodcastEpisodesCompanion toCompanion(bool nullToAbsent) {
    return PodcastEpisodesCompanion(
      id: Value(id),
      podcastId: Value(podcastId),
      episodeKey: Value(episodeKey),
      title: Value(title),
      enclosureUrl: Value(enclosureUrl),
      mimeType: Value(mimeType),
      lengthBytes: lengthBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(lengthBytes),
      publishedAtMs: publishedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(publishedAtMs),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      description: Value(description),
      feedOrder: Value(feedOrder),
      bookId: bookId == null && nullToAbsent
          ? const Value.absent()
          : Value(bookId),
      firstSeenAtMs: Value(firstSeenAtMs),
      chaptersUrl: Value(chaptersUrl),
      transcriptUrl: Value(transcriptUrl),
      transcriptType: Value(transcriptType),
      transcriptLanguage: Value(transcriptLanguage),
    );
  }

  factory PodcastEpisode.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PodcastEpisode(
      id: serializer.fromJson<String>(json['id']),
      podcastId: serializer.fromJson<String>(json['podcastId']),
      episodeKey: serializer.fromJson<String>(json['episodeKey']),
      title: serializer.fromJson<String>(json['title']),
      enclosureUrl: serializer.fromJson<String>(json['enclosureUrl']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      lengthBytes: serializer.fromJson<int?>(json['lengthBytes']),
      publishedAtMs: serializer.fromJson<int?>(json['publishedAtMs']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      description: serializer.fromJson<String>(json['description']),
      feedOrder: serializer.fromJson<int>(json['feedOrder']),
      bookId: serializer.fromJson<String?>(json['bookId']),
      firstSeenAtMs: serializer.fromJson<int>(json['firstSeenAtMs']),
      chaptersUrl: serializer.fromJson<String>(json['chaptersUrl']),
      transcriptUrl: serializer.fromJson<String>(json['transcriptUrl']),
      transcriptType: serializer.fromJson<String>(json['transcriptType']),
      transcriptLanguage: serializer.fromJson<String>(
        json['transcriptLanguage'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'podcastId': serializer.toJson<String>(podcastId),
      'episodeKey': serializer.toJson<String>(episodeKey),
      'title': serializer.toJson<String>(title),
      'enclosureUrl': serializer.toJson<String>(enclosureUrl),
      'mimeType': serializer.toJson<String>(mimeType),
      'lengthBytes': serializer.toJson<int?>(lengthBytes),
      'publishedAtMs': serializer.toJson<int?>(publishedAtMs),
      'durationMs': serializer.toJson<int?>(durationMs),
      'description': serializer.toJson<String>(description),
      'feedOrder': serializer.toJson<int>(feedOrder),
      'bookId': serializer.toJson<String?>(bookId),
      'firstSeenAtMs': serializer.toJson<int>(firstSeenAtMs),
      'chaptersUrl': serializer.toJson<String>(chaptersUrl),
      'transcriptUrl': serializer.toJson<String>(transcriptUrl),
      'transcriptType': serializer.toJson<String>(transcriptType),
      'transcriptLanguage': serializer.toJson<String>(transcriptLanguage),
    };
  }

  PodcastEpisode copyWith({
    String? id,
    String? podcastId,
    String? episodeKey,
    String? title,
    String? enclosureUrl,
    String? mimeType,
    Value<int?> lengthBytes = const Value.absent(),
    Value<int?> publishedAtMs = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    String? description,
    int? feedOrder,
    Value<String?> bookId = const Value.absent(),
    int? firstSeenAtMs,
    String? chaptersUrl,
    String? transcriptUrl,
    String? transcriptType,
    String? transcriptLanguage,
  }) => PodcastEpisode(
    id: id ?? this.id,
    podcastId: podcastId ?? this.podcastId,
    episodeKey: episodeKey ?? this.episodeKey,
    title: title ?? this.title,
    enclosureUrl: enclosureUrl ?? this.enclosureUrl,
    mimeType: mimeType ?? this.mimeType,
    lengthBytes: lengthBytes.present ? lengthBytes.value : this.lengthBytes,
    publishedAtMs: publishedAtMs.present
        ? publishedAtMs.value
        : this.publishedAtMs,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    description: description ?? this.description,
    feedOrder: feedOrder ?? this.feedOrder,
    bookId: bookId.present ? bookId.value : this.bookId,
    firstSeenAtMs: firstSeenAtMs ?? this.firstSeenAtMs,
    chaptersUrl: chaptersUrl ?? this.chaptersUrl,
    transcriptUrl: transcriptUrl ?? this.transcriptUrl,
    transcriptType: transcriptType ?? this.transcriptType,
    transcriptLanguage: transcriptLanguage ?? this.transcriptLanguage,
  );
  PodcastEpisode copyWithCompanion(PodcastEpisodesCompanion data) {
    return PodcastEpisode(
      id: data.id.present ? data.id.value : this.id,
      podcastId: data.podcastId.present ? data.podcastId.value : this.podcastId,
      episodeKey: data.episodeKey.present
          ? data.episodeKey.value
          : this.episodeKey,
      title: data.title.present ? data.title.value : this.title,
      enclosureUrl: data.enclosureUrl.present
          ? data.enclosureUrl.value
          : this.enclosureUrl,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      lengthBytes: data.lengthBytes.present
          ? data.lengthBytes.value
          : this.lengthBytes,
      publishedAtMs: data.publishedAtMs.present
          ? data.publishedAtMs.value
          : this.publishedAtMs,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      description: data.description.present
          ? data.description.value
          : this.description,
      feedOrder: data.feedOrder.present ? data.feedOrder.value : this.feedOrder,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      firstSeenAtMs: data.firstSeenAtMs.present
          ? data.firstSeenAtMs.value
          : this.firstSeenAtMs,
      chaptersUrl: data.chaptersUrl.present
          ? data.chaptersUrl.value
          : this.chaptersUrl,
      transcriptUrl: data.transcriptUrl.present
          ? data.transcriptUrl.value
          : this.transcriptUrl,
      transcriptType: data.transcriptType.present
          ? data.transcriptType.value
          : this.transcriptType,
      transcriptLanguage: data.transcriptLanguage.present
          ? data.transcriptLanguage.value
          : this.transcriptLanguage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PodcastEpisode(')
          ..write('id: $id, ')
          ..write('podcastId: $podcastId, ')
          ..write('episodeKey: $episodeKey, ')
          ..write('title: $title, ')
          ..write('enclosureUrl: $enclosureUrl, ')
          ..write('mimeType: $mimeType, ')
          ..write('lengthBytes: $lengthBytes, ')
          ..write('publishedAtMs: $publishedAtMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('description: $description, ')
          ..write('feedOrder: $feedOrder, ')
          ..write('bookId: $bookId, ')
          ..write('firstSeenAtMs: $firstSeenAtMs, ')
          ..write('chaptersUrl: $chaptersUrl, ')
          ..write('transcriptUrl: $transcriptUrl, ')
          ..write('transcriptType: $transcriptType, ')
          ..write('transcriptLanguage: $transcriptLanguage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    podcastId,
    episodeKey,
    title,
    enclosureUrl,
    mimeType,
    lengthBytes,
    publishedAtMs,
    durationMs,
    description,
    feedOrder,
    bookId,
    firstSeenAtMs,
    chaptersUrl,
    transcriptUrl,
    transcriptType,
    transcriptLanguage,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PodcastEpisode &&
          other.id == this.id &&
          other.podcastId == this.podcastId &&
          other.episodeKey == this.episodeKey &&
          other.title == this.title &&
          other.enclosureUrl == this.enclosureUrl &&
          other.mimeType == this.mimeType &&
          other.lengthBytes == this.lengthBytes &&
          other.publishedAtMs == this.publishedAtMs &&
          other.durationMs == this.durationMs &&
          other.description == this.description &&
          other.feedOrder == this.feedOrder &&
          other.bookId == this.bookId &&
          other.firstSeenAtMs == this.firstSeenAtMs &&
          other.chaptersUrl == this.chaptersUrl &&
          other.transcriptUrl == this.transcriptUrl &&
          other.transcriptType == this.transcriptType &&
          other.transcriptLanguage == this.transcriptLanguage);
}

class PodcastEpisodesCompanion extends UpdateCompanion<PodcastEpisode> {
  final Value<String> id;
  final Value<String> podcastId;
  final Value<String> episodeKey;
  final Value<String> title;
  final Value<String> enclosureUrl;
  final Value<String> mimeType;
  final Value<int?> lengthBytes;
  final Value<int?> publishedAtMs;
  final Value<int?> durationMs;
  final Value<String> description;
  final Value<int> feedOrder;
  final Value<String?> bookId;
  final Value<int> firstSeenAtMs;
  final Value<String> chaptersUrl;
  final Value<String> transcriptUrl;
  final Value<String> transcriptType;
  final Value<String> transcriptLanguage;
  final Value<int> rowid;
  const PodcastEpisodesCompanion({
    this.id = const Value.absent(),
    this.podcastId = const Value.absent(),
    this.episodeKey = const Value.absent(),
    this.title = const Value.absent(),
    this.enclosureUrl = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.lengthBytes = const Value.absent(),
    this.publishedAtMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.description = const Value.absent(),
    this.feedOrder = const Value.absent(),
    this.bookId = const Value.absent(),
    this.firstSeenAtMs = const Value.absent(),
    this.chaptersUrl = const Value.absent(),
    this.transcriptUrl = const Value.absent(),
    this.transcriptType = const Value.absent(),
    this.transcriptLanguage = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PodcastEpisodesCompanion.insert({
    required String id,
    required String podcastId,
    required String episodeKey,
    required String title,
    this.enclosureUrl = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.lengthBytes = const Value.absent(),
    this.publishedAtMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.description = const Value.absent(),
    required int feedOrder,
    this.bookId = const Value.absent(),
    required int firstSeenAtMs,
    this.chaptersUrl = const Value.absent(),
    this.transcriptUrl = const Value.absent(),
    this.transcriptType = const Value.absent(),
    this.transcriptLanguage = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       podcastId = Value(podcastId),
       episodeKey = Value(episodeKey),
       title = Value(title),
       feedOrder = Value(feedOrder),
       firstSeenAtMs = Value(firstSeenAtMs);
  static Insertable<PodcastEpisode> custom({
    Expression<String>? id,
    Expression<String>? podcastId,
    Expression<String>? episodeKey,
    Expression<String>? title,
    Expression<String>? enclosureUrl,
    Expression<String>? mimeType,
    Expression<int>? lengthBytes,
    Expression<int>? publishedAtMs,
    Expression<int>? durationMs,
    Expression<String>? description,
    Expression<int>? feedOrder,
    Expression<String>? bookId,
    Expression<int>? firstSeenAtMs,
    Expression<String>? chaptersUrl,
    Expression<String>? transcriptUrl,
    Expression<String>? transcriptType,
    Expression<String>? transcriptLanguage,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (podcastId != null) 'podcast_id': podcastId,
      if (episodeKey != null) 'episode_key': episodeKey,
      if (title != null) 'title': title,
      if (enclosureUrl != null) 'enclosure_url': enclosureUrl,
      if (mimeType != null) 'mime_type': mimeType,
      if (lengthBytes != null) 'length_bytes': lengthBytes,
      if (publishedAtMs != null) 'published_at_ms': publishedAtMs,
      if (durationMs != null) 'duration_ms': durationMs,
      if (description != null) 'description': description,
      if (feedOrder != null) 'feed_order': feedOrder,
      if (bookId != null) 'book_id': bookId,
      if (firstSeenAtMs != null) 'first_seen_at_ms': firstSeenAtMs,
      if (chaptersUrl != null) 'chapters_url': chaptersUrl,
      if (transcriptUrl != null) 'transcript_url': transcriptUrl,
      if (transcriptType != null) 'transcript_type': transcriptType,
      if (transcriptLanguage != null) 'transcript_language': transcriptLanguage,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PodcastEpisodesCompanion copyWith({
    Value<String>? id,
    Value<String>? podcastId,
    Value<String>? episodeKey,
    Value<String>? title,
    Value<String>? enclosureUrl,
    Value<String>? mimeType,
    Value<int?>? lengthBytes,
    Value<int?>? publishedAtMs,
    Value<int?>? durationMs,
    Value<String>? description,
    Value<int>? feedOrder,
    Value<String?>? bookId,
    Value<int>? firstSeenAtMs,
    Value<String>? chaptersUrl,
    Value<String>? transcriptUrl,
    Value<String>? transcriptType,
    Value<String>? transcriptLanguage,
    Value<int>? rowid,
  }) {
    return PodcastEpisodesCompanion(
      id: id ?? this.id,
      podcastId: podcastId ?? this.podcastId,
      episodeKey: episodeKey ?? this.episodeKey,
      title: title ?? this.title,
      enclosureUrl: enclosureUrl ?? this.enclosureUrl,
      mimeType: mimeType ?? this.mimeType,
      lengthBytes: lengthBytes ?? this.lengthBytes,
      publishedAtMs: publishedAtMs ?? this.publishedAtMs,
      durationMs: durationMs ?? this.durationMs,
      description: description ?? this.description,
      feedOrder: feedOrder ?? this.feedOrder,
      bookId: bookId ?? this.bookId,
      firstSeenAtMs: firstSeenAtMs ?? this.firstSeenAtMs,
      chaptersUrl: chaptersUrl ?? this.chaptersUrl,
      transcriptUrl: transcriptUrl ?? this.transcriptUrl,
      transcriptType: transcriptType ?? this.transcriptType,
      transcriptLanguage: transcriptLanguage ?? this.transcriptLanguage,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (podcastId.present) {
      map['podcast_id'] = Variable<String>(podcastId.value);
    }
    if (episodeKey.present) {
      map['episode_key'] = Variable<String>(episodeKey.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (enclosureUrl.present) {
      map['enclosure_url'] = Variable<String>(enclosureUrl.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (lengthBytes.present) {
      map['length_bytes'] = Variable<int>(lengthBytes.value);
    }
    if (publishedAtMs.present) {
      map['published_at_ms'] = Variable<int>(publishedAtMs.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (feedOrder.present) {
      map['feed_order'] = Variable<int>(feedOrder.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (firstSeenAtMs.present) {
      map['first_seen_at_ms'] = Variable<int>(firstSeenAtMs.value);
    }
    if (chaptersUrl.present) {
      map['chapters_url'] = Variable<String>(chaptersUrl.value);
    }
    if (transcriptUrl.present) {
      map['transcript_url'] = Variable<String>(transcriptUrl.value);
    }
    if (transcriptType.present) {
      map['transcript_type'] = Variable<String>(transcriptType.value);
    }
    if (transcriptLanguage.present) {
      map['transcript_language'] = Variable<String>(transcriptLanguage.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PodcastEpisodesCompanion(')
          ..write('id: $id, ')
          ..write('podcastId: $podcastId, ')
          ..write('episodeKey: $episodeKey, ')
          ..write('title: $title, ')
          ..write('enclosureUrl: $enclosureUrl, ')
          ..write('mimeType: $mimeType, ')
          ..write('lengthBytes: $lengthBytes, ')
          ..write('publishedAtMs: $publishedAtMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('description: $description, ')
          ..write('feedOrder: $feedOrder, ')
          ..write('bookId: $bookId, ')
          ..write('firstSeenAtMs: $firstSeenAtMs, ')
          ..write('chaptersUrl: $chaptersUrl, ')
          ..write('transcriptUrl: $transcriptUrl, ')
          ..write('transcriptType: $transcriptType, ')
          ..write('transcriptLanguage: $transcriptLanguage, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CatalogImportsTable extends CatalogImports
    with TableInfo<$CatalogImportsTable, CatalogImport> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogImportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _catalogUrlMeta = const VerificationMeta(
    'catalogUrl',
  );
  @override
  late final GeneratedColumn<String> catalogUrl = GeneratedColumn<String>(
    'catalog_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _creditsJsonMeta = const VerificationMeta(
    'creditsJson',
  );
  @override
  late final GeneratedColumn<String> creditsJson = GeneratedColumn<String>(
    'credits_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _importedAtMsMeta = const VerificationMeta(
    'importedAtMs',
  );
  @override
  late final GeneratedColumn<int> importedAtMs = GeneratedColumn<int>(
    'imported_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    source,
    sourceId,
    bookId,
    catalogUrl,
    creditsJson,
    importedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalog_imports';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogImport> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('catalog_url')) {
      context.handle(
        _catalogUrlMeta,
        catalogUrl.isAcceptableOrUnknown(data['catalog_url']!, _catalogUrlMeta),
      );
    }
    if (data.containsKey('credits_json')) {
      context.handle(
        _creditsJsonMeta,
        creditsJson.isAcceptableOrUnknown(
          data['credits_json']!,
          _creditsJsonMeta,
        ),
      );
    }
    if (data.containsKey('imported_at_ms')) {
      context.handle(
        _importedAtMsMeta,
        importedAtMs.isAcceptableOrUnknown(
          data['imported_at_ms']!,
          _importedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_importedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {source, sourceId};
  @override
  CatalogImport map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogImport(
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      catalogUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalog_url'],
      )!,
      creditsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}credits_json'],
      )!,
      importedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}imported_at_ms'],
      )!,
    );
  }

  @override
  $CatalogImportsTable createAlias(String alias) {
    return $CatalogImportsTable(attachedDatabase, alias);
  }
}

class CatalogImport extends DataClass implements Insertable<CatalogImport> {
  final String source;
  final String sourceId;
  final String bookId;
  final String catalogUrl;
  final String creditsJson;
  final int importedAtMs;
  const CatalogImport({
    required this.source,
    required this.sourceId,
    required this.bookId,
    required this.catalogUrl,
    required this.creditsJson,
    required this.importedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source'] = Variable<String>(source);
    map['source_id'] = Variable<String>(sourceId);
    map['book_id'] = Variable<String>(bookId);
    map['catalog_url'] = Variable<String>(catalogUrl);
    map['credits_json'] = Variable<String>(creditsJson);
    map['imported_at_ms'] = Variable<int>(importedAtMs);
    return map;
  }

  CatalogImportsCompanion toCompanion(bool nullToAbsent) {
    return CatalogImportsCompanion(
      source: Value(source),
      sourceId: Value(sourceId),
      bookId: Value(bookId),
      catalogUrl: Value(catalogUrl),
      creditsJson: Value(creditsJson),
      importedAtMs: Value(importedAtMs),
    );
  }

  factory CatalogImport.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogImport(
      source: serializer.fromJson<String>(json['source']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      bookId: serializer.fromJson<String>(json['bookId']),
      catalogUrl: serializer.fromJson<String>(json['catalogUrl']),
      creditsJson: serializer.fromJson<String>(json['creditsJson']),
      importedAtMs: serializer.fromJson<int>(json['importedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'source': serializer.toJson<String>(source),
      'sourceId': serializer.toJson<String>(sourceId),
      'bookId': serializer.toJson<String>(bookId),
      'catalogUrl': serializer.toJson<String>(catalogUrl),
      'creditsJson': serializer.toJson<String>(creditsJson),
      'importedAtMs': serializer.toJson<int>(importedAtMs),
    };
  }

  CatalogImport copyWith({
    String? source,
    String? sourceId,
    String? bookId,
    String? catalogUrl,
    String? creditsJson,
    int? importedAtMs,
  }) => CatalogImport(
    source: source ?? this.source,
    sourceId: sourceId ?? this.sourceId,
    bookId: bookId ?? this.bookId,
    catalogUrl: catalogUrl ?? this.catalogUrl,
    creditsJson: creditsJson ?? this.creditsJson,
    importedAtMs: importedAtMs ?? this.importedAtMs,
  );
  CatalogImport copyWithCompanion(CatalogImportsCompanion data) {
    return CatalogImport(
      source: data.source.present ? data.source.value : this.source,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      catalogUrl: data.catalogUrl.present
          ? data.catalogUrl.value
          : this.catalogUrl,
      creditsJson: data.creditsJson.present
          ? data.creditsJson.value
          : this.creditsJson,
      importedAtMs: data.importedAtMs.present
          ? data.importedAtMs.value
          : this.importedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogImport(')
          ..write('source: $source, ')
          ..write('sourceId: $sourceId, ')
          ..write('bookId: $bookId, ')
          ..write('catalogUrl: $catalogUrl, ')
          ..write('creditsJson: $creditsJson, ')
          ..write('importedAtMs: $importedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    source,
    sourceId,
    bookId,
    catalogUrl,
    creditsJson,
    importedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogImport &&
          other.source == this.source &&
          other.sourceId == this.sourceId &&
          other.bookId == this.bookId &&
          other.catalogUrl == this.catalogUrl &&
          other.creditsJson == this.creditsJson &&
          other.importedAtMs == this.importedAtMs);
}

class CatalogImportsCompanion extends UpdateCompanion<CatalogImport> {
  final Value<String> source;
  final Value<String> sourceId;
  final Value<String> bookId;
  final Value<String> catalogUrl;
  final Value<String> creditsJson;
  final Value<int> importedAtMs;
  final Value<int> rowid;
  const CatalogImportsCompanion({
    this.source = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.bookId = const Value.absent(),
    this.catalogUrl = const Value.absent(),
    this.creditsJson = const Value.absent(),
    this.importedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CatalogImportsCompanion.insert({
    required String source,
    required String sourceId,
    required String bookId,
    this.catalogUrl = const Value.absent(),
    this.creditsJson = const Value.absent(),
    required int importedAtMs,
    this.rowid = const Value.absent(),
  }) : source = Value(source),
       sourceId = Value(sourceId),
       bookId = Value(bookId),
       importedAtMs = Value(importedAtMs);
  static Insertable<CatalogImport> custom({
    Expression<String>? source,
    Expression<String>? sourceId,
    Expression<String>? bookId,
    Expression<String>? catalogUrl,
    Expression<String>? creditsJson,
    Expression<int>? importedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (source != null) 'source': source,
      if (sourceId != null) 'source_id': sourceId,
      if (bookId != null) 'book_id': bookId,
      if (catalogUrl != null) 'catalog_url': catalogUrl,
      if (creditsJson != null) 'credits_json': creditsJson,
      if (importedAtMs != null) 'imported_at_ms': importedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CatalogImportsCompanion copyWith({
    Value<String>? source,
    Value<String>? sourceId,
    Value<String>? bookId,
    Value<String>? catalogUrl,
    Value<String>? creditsJson,
    Value<int>? importedAtMs,
    Value<int>? rowid,
  }) {
    return CatalogImportsCompanion(
      source: source ?? this.source,
      sourceId: sourceId ?? this.sourceId,
      bookId: bookId ?? this.bookId,
      catalogUrl: catalogUrl ?? this.catalogUrl,
      creditsJson: creditsJson ?? this.creditsJson,
      importedAtMs: importedAtMs ?? this.importedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (catalogUrl.present) {
      map['catalog_url'] = Variable<String>(catalogUrl.value);
    }
    if (creditsJson.present) {
      map['credits_json'] = Variable<String>(creditsJson.value);
    }
    if (importedAtMs.present) {
      map['imported_at_ms'] = Variable<int>(importedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogImportsCompanion(')
          ..write('source: $source, ')
          ..write('sourceId: $sourceId, ')
          ..write('bookId: $bookId, ')
          ..write('catalogUrl: $catalogUrl, ')
          ..write('creditsJson: $creditsJson, ')
          ..write('importedAtMs: $importedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TranscriptsTable extends Transcripts
    with TableInfo<$TranscriptsTable, Transcript> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TranscriptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES books(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sourceUrlMeta = const VerificationMeta(
    'sourceUrl',
  );
  @override
  late final GeneratedColumn<String> sourceUrl = GeneratedColumn<String>(
    'source_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _cuesJsonMeta = const VerificationMeta(
    'cuesJson',
  );
  @override
  late final GeneratedColumn<String> cuesJson = GeneratedColumn<String>(
    'cues_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [bookId, language, sourceUrl, cuesJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transcripts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Transcript> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('source_url')) {
      context.handle(
        _sourceUrlMeta,
        sourceUrl.isAcceptableOrUnknown(data['source_url']!, _sourceUrlMeta),
      );
    }
    if (data.containsKey('cues_json')) {
      context.handle(
        _cuesJsonMeta,
        cuesJson.isAcceptableOrUnknown(data['cues_json']!, _cuesJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_cuesJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId};
  @override
  Transcript map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Transcript(
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      sourceUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_url'],
      )!,
      cuesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cues_json'],
      )!,
    );
  }

  @override
  $TranscriptsTable createAlias(String alias) {
    return $TranscriptsTable(attachedDatabase, alias);
  }
}

class Transcript extends DataClass implements Insertable<Transcript> {
  final String bookId;
  final String language;
  final String sourceUrl;
  final String cuesJson;
  const Transcript({
    required this.bookId,
    required this.language,
    required this.sourceUrl,
    required this.cuesJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['language'] = Variable<String>(language);
    map['source_url'] = Variable<String>(sourceUrl);
    map['cues_json'] = Variable<String>(cuesJson);
    return map;
  }

  TranscriptsCompanion toCompanion(bool nullToAbsent) {
    return TranscriptsCompanion(
      bookId: Value(bookId),
      language: Value(language),
      sourceUrl: Value(sourceUrl),
      cuesJson: Value(cuesJson),
    );
  }

  factory Transcript.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Transcript(
      bookId: serializer.fromJson<String>(json['bookId']),
      language: serializer.fromJson<String>(json['language']),
      sourceUrl: serializer.fromJson<String>(json['sourceUrl']),
      cuesJson: serializer.fromJson<String>(json['cuesJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bookId': serializer.toJson<String>(bookId),
      'language': serializer.toJson<String>(language),
      'sourceUrl': serializer.toJson<String>(sourceUrl),
      'cuesJson': serializer.toJson<String>(cuesJson),
    };
  }

  Transcript copyWith({
    String? bookId,
    String? language,
    String? sourceUrl,
    String? cuesJson,
  }) => Transcript(
    bookId: bookId ?? this.bookId,
    language: language ?? this.language,
    sourceUrl: sourceUrl ?? this.sourceUrl,
    cuesJson: cuesJson ?? this.cuesJson,
  );
  Transcript copyWithCompanion(TranscriptsCompanion data) {
    return Transcript(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      language: data.language.present ? data.language.value : this.language,
      sourceUrl: data.sourceUrl.present ? data.sourceUrl.value : this.sourceUrl,
      cuesJson: data.cuesJson.present ? data.cuesJson.value : this.cuesJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Transcript(')
          ..write('bookId: $bookId, ')
          ..write('language: $language, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('cuesJson: $cuesJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(bookId, language, sourceUrl, cuesJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Transcript &&
          other.bookId == this.bookId &&
          other.language == this.language &&
          other.sourceUrl == this.sourceUrl &&
          other.cuesJson == this.cuesJson);
}

class TranscriptsCompanion extends UpdateCompanion<Transcript> {
  final Value<String> bookId;
  final Value<String> language;
  final Value<String> sourceUrl;
  final Value<String> cuesJson;
  final Value<int> rowid;
  const TranscriptsCompanion({
    this.bookId = const Value.absent(),
    this.language = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    this.cuesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TranscriptsCompanion.insert({
    required String bookId,
    this.language = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    required String cuesJson,
    this.rowid = const Value.absent(),
  }) : bookId = Value(bookId),
       cuesJson = Value(cuesJson);
  static Insertable<Transcript> custom({
    Expression<String>? bookId,
    Expression<String>? language,
    Expression<String>? sourceUrl,
    Expression<String>? cuesJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (language != null) 'language': language,
      if (sourceUrl != null) 'source_url': sourceUrl,
      if (cuesJson != null) 'cues_json': cuesJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TranscriptsCompanion copyWith({
    Value<String>? bookId,
    Value<String>? language,
    Value<String>? sourceUrl,
    Value<String>? cuesJson,
    Value<int>? rowid,
  }) {
    return TranscriptsCompanion(
      bookId: bookId ?? this.bookId,
      language: language ?? this.language,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      cuesJson: cuesJson ?? this.cuesJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (sourceUrl.present) {
      map['source_url'] = Variable<String>(sourceUrl.value);
    }
    if (cuesJson.present) {
      map['cues_json'] = Variable<String>(cuesJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TranscriptsCompanion(')
          ..write('bookId: $bookId, ')
          ..write('language: $language, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('cuesJson: $cuesJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExternalShortcutsTable extends ExternalShortcuts
    with TableInfo<$ExternalShortcutsTable, ExternalShortcut> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExternalShortcutsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMsMeta = const VerificationMeta(
    'addedAtMs',
  );
  @override
  late final GeneratedColumn<int> addedAtMs = GeneratedColumn<int>(
    'added_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, title, url, addedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'external_shortcuts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExternalShortcut> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('added_at_ms')) {
      context.handle(
        _addedAtMsMeta,
        addedAtMs.isAcceptableOrUnknown(data['added_at_ms']!, _addedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExternalShortcut map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExternalShortcut(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      addedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at_ms'],
      )!,
    );
  }

  @override
  $ExternalShortcutsTable createAlias(String alias) {
    return $ExternalShortcutsTable(attachedDatabase, alias);
  }
}

class ExternalShortcut extends DataClass
    implements Insertable<ExternalShortcut> {
  final String id;
  final String title;
  final String url;
  final int addedAtMs;
  const ExternalShortcut({
    required this.id,
    required this.title,
    required this.url,
    required this.addedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['url'] = Variable<String>(url);
    map['added_at_ms'] = Variable<int>(addedAtMs);
    return map;
  }

  ExternalShortcutsCompanion toCompanion(bool nullToAbsent) {
    return ExternalShortcutsCompanion(
      id: Value(id),
      title: Value(title),
      url: Value(url),
      addedAtMs: Value(addedAtMs),
    );
  }

  factory ExternalShortcut.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExternalShortcut(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      url: serializer.fromJson<String>(json['url']),
      addedAtMs: serializer.fromJson<int>(json['addedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'url': serializer.toJson<String>(url),
      'addedAtMs': serializer.toJson<int>(addedAtMs),
    };
  }

  ExternalShortcut copyWith({
    String? id,
    String? title,
    String? url,
    int? addedAtMs,
  }) => ExternalShortcut(
    id: id ?? this.id,
    title: title ?? this.title,
    url: url ?? this.url,
    addedAtMs: addedAtMs ?? this.addedAtMs,
  );
  ExternalShortcut copyWithCompanion(ExternalShortcutsCompanion data) {
    return ExternalShortcut(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      url: data.url.present ? data.url.value : this.url,
      addedAtMs: data.addedAtMs.present ? data.addedAtMs.value : this.addedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExternalShortcut(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('addedAtMs: $addedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, url, addedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExternalShortcut &&
          other.id == this.id &&
          other.title == this.title &&
          other.url == this.url &&
          other.addedAtMs == this.addedAtMs);
}

class ExternalShortcutsCompanion extends UpdateCompanion<ExternalShortcut> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> url;
  final Value<int> addedAtMs;
  final Value<int> rowid;
  const ExternalShortcutsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.url = const Value.absent(),
    this.addedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExternalShortcutsCompanion.insert({
    required String id,
    required String title,
    required String url,
    required int addedAtMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       url = Value(url),
       addedAtMs = Value(addedAtMs);
  static Insertable<ExternalShortcut> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? url,
    Expression<int>? addedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (url != null) 'url': url,
      if (addedAtMs != null) 'added_at_ms': addedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExternalShortcutsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? url,
    Value<int>? addedAtMs,
    Value<int>? rowid,
  }) {
    return ExternalShortcutsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      url: url ?? this.url,
      addedAtMs: addedAtMs ?? this.addedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (addedAtMs.present) {
      map['added_at_ms'] = Variable<int>(addedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExternalShortcutsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('addedAtMs: $addedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BooksTable books = $BooksTable(this);
  late final $BookTracksTable bookTracks = $BookTracksTable(this);
  late final $ChaptersTable chapters = $ChaptersTable(this);
  late final $BookmarksTable bookmarks = $BookmarksTable(this);
  late final $ListeningHistoryTable listeningHistory = $ListeningHistoryTable(
    this,
  );
  late final $PlayedPassagesTable playedPassages = $PlayedPassagesTable(this);
  late final $PlaybackCoverageTable playbackCoverage = $PlaybackCoverageTable(
    this,
  );
  late final $ListeningJournalTable listeningJournal = $ListeningJournalTable(
    this,
  );
  late final $PlaybackQueueTable playbackQueue = $PlaybackQueueTable(this);
  late final $RemoteLinksTable remoteLinks = $RemoteLinksTable(this);
  late final $RadioStationsTable radioStations = $RadioStationsTable(this);
  late final $PodcastsTable podcasts = $PodcastsTable(this);
  late final $PodcastEpisodesTable podcastEpisodes = $PodcastEpisodesTable(
    this,
  );
  late final $CatalogImportsTable catalogImports = $CatalogImportsTable(this);
  late final $TranscriptsTable transcripts = $TranscriptsTable(this);
  late final $ExternalShortcutsTable externalShortcuts =
      $ExternalShortcutsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    books,
    bookTracks,
    chapters,
    bookmarks,
    listeningHistory,
    playedPassages,
    playbackCoverage,
    listeningJournal,
    playbackQueue,
    remoteLinks,
    radioStations,
    podcasts,
    podcastEpisodes,
    catalogImports,
    transcripts,
    externalShortcuts,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('book_tracks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('chapters', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('bookmarks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('listening_history', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('played_passages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('playback_coverage', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('listening_journal', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('playback_queue', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('remote_links', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'podcasts',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('podcast_episodes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('podcast_episodes', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('catalog_imports', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('transcripts', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$BooksTableCreateCompanionBuilder =
    BooksCompanion Function({
      required String id,
      required String title,
      Value<String> series,
      Value<double?> seriesOrder,
      Value<String> collection,
      Value<String> playbackPreferencesJson,
      Value<String> mediaType,
      Value<String> albumArtist,
      Value<String> genre,
      Value<String> year,
      Value<String> author,
      Value<String> coverPath,
      required String filePathsJson,
      Value<int> totalDurationMs,
      required int addedAtMs,
      Value<int?> lastPlayedAtMs,
      Value<String?> lastPositionFilePath,
      Value<int> lastPositionMs,
      Value<double> totalProgress,
      Value<bool?> finishedOverride,
      Value<bool> isFinished,
      Value<int> rowid,
    });
typedef $$BooksTableUpdateCompanionBuilder =
    BooksCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> series,
      Value<double?> seriesOrder,
      Value<String> collection,
      Value<String> playbackPreferencesJson,
      Value<String> mediaType,
      Value<String> albumArtist,
      Value<String> genre,
      Value<String> year,
      Value<String> author,
      Value<String> coverPath,
      Value<String> filePathsJson,
      Value<int> totalDurationMs,
      Value<int> addedAtMs,
      Value<int?> lastPlayedAtMs,
      Value<String?> lastPositionFilePath,
      Value<int> lastPositionMs,
      Value<double> totalProgress,
      Value<bool?> finishedOverride,
      Value<bool> isFinished,
      Value<int> rowid,
    });

final class $$BooksTableReferences
    extends BaseReferences<_$AppDatabase, $BooksTable, Book> {
  $$BooksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$BookTracksTable, List<BookTrack>>
  _bookTracksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.bookTracks,
    aliasName: $_aliasNameGenerator(db.books.id, db.bookTracks.bookId),
  );

  $$BookTracksTableProcessedTableManager get bookTracksRefs {
    final manager = $$BookTracksTableTableManager(
      $_db,
      $_db.bookTracks,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_bookTracksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ChaptersTable, List<Chapter>> _chaptersRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.chapters,
    aliasName: $_aliasNameGenerator(db.books.id, db.chapters.bookId),
  );

  $$ChaptersTableProcessedTableManager get chaptersRefs {
    final manager = $$ChaptersTableTableManager(
      $_db,
      $_db.chapters,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_chaptersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BookmarksTable, List<Bookmark>>
  _bookmarksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.bookmarks,
    aliasName: $_aliasNameGenerator(db.books.id, db.bookmarks.bookId),
  );

  $$BookmarksTableProcessedTableManager get bookmarksRefs {
    final manager = $$BookmarksTableTableManager(
      $_db,
      $_db.bookmarks,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_bookmarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ListeningHistoryTable, List<ListeningHistoryData>>
  _listeningHistoryRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.listeningHistory,
    aliasName: $_aliasNameGenerator(db.books.id, db.listeningHistory.bookId),
  );

  $$ListeningHistoryTableProcessedTableManager get listeningHistoryRefs {
    final manager = $$ListeningHistoryTableTableManager(
      $_db,
      $_db.listeningHistory,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _listeningHistoryRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PlayedPassagesTable, List<PlayedPassage>>
  _playedPassagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.playedPassages,
    aliasName: $_aliasNameGenerator(db.books.id, db.playedPassages.bookId),
  );

  $$PlayedPassagesTableProcessedTableManager get playedPassagesRefs {
    final manager = $$PlayedPassagesTableTableManager(
      $_db,
      $_db.playedPassages,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_playedPassagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PlaybackCoverageTable, List<CoverageRange>>
  _playbackCoverageRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.playbackCoverage,
    aliasName: $_aliasNameGenerator(db.books.id, db.playbackCoverage.bookId),
  );

  $$PlaybackCoverageTableProcessedTableManager get playbackCoverageRefs {
    final manager = $$PlaybackCoverageTableTableManager(
      $_db,
      $_db.playbackCoverage,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _playbackCoverageRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ListeningJournalTable, List<JournalRecord>>
  _listeningJournalRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.listeningJournal,
    aliasName: $_aliasNameGenerator(db.books.id, db.listeningJournal.bookId),
  );

  $$ListeningJournalTableProcessedTableManager get listeningJournalRefs {
    final manager = $$ListeningJournalTableTableManager(
      $_db,
      $_db.listeningJournal,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _listeningJournalRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PlaybackQueueTable, List<PlaybackQueueData>>
  _playbackQueueRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.playbackQueue,
    aliasName: $_aliasNameGenerator(db.books.id, db.playbackQueue.bookId),
  );

  $$PlaybackQueueTableProcessedTableManager get playbackQueueRefs {
    final manager = $$PlaybackQueueTableTableManager(
      $_db,
      $_db.playbackQueue,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_playbackQueueRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RemoteLinksTable, List<RemoteLink>>
  _remoteLinksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.remoteLinks,
    aliasName: $_aliasNameGenerator(db.books.id, db.remoteLinks.bookId),
  );

  $$RemoteLinksTableProcessedTableManager get remoteLinksRefs {
    final manager = $$RemoteLinksTableTableManager(
      $_db,
      $_db.remoteLinks,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_remoteLinksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PodcastEpisodesTable, List<PodcastEpisode>>
  _podcastEpisodesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.podcastEpisodes,
    aliasName: $_aliasNameGenerator(db.books.id, db.podcastEpisodes.bookId),
  );

  $$PodcastEpisodesTableProcessedTableManager get podcastEpisodesRefs {
    final manager = $$PodcastEpisodesTableTableManager(
      $_db,
      $_db.podcastEpisodes,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _podcastEpisodesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CatalogImportsTable, List<CatalogImport>>
  _catalogImportsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.catalogImports,
    aliasName: $_aliasNameGenerator(db.books.id, db.catalogImports.bookId),
  );

  $$CatalogImportsTableProcessedTableManager get catalogImportsRefs {
    final manager = $$CatalogImportsTableTableManager(
      $_db,
      $_db.catalogImports,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_catalogImportsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TranscriptsTable, List<Transcript>>
  _transcriptsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.transcripts,
    aliasName: $_aliasNameGenerator(db.books.id, db.transcripts.bookId),
  );

  $$TranscriptsTableProcessedTableManager get transcriptsRefs {
    final manager = $$TranscriptsTableTableManager(
      $_db,
      $_db.transcripts,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transcriptsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BooksTableFilterComposer extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get seriesOrder => $composableBuilder(
    column: $table.seriesOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get playbackPreferencesJson => $composableBuilder(
    column: $table.playbackPreferencesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get albumArtist => $composableBuilder(
    column: $table.albumArtist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePathsJson => $composableBuilder(
    column: $table.filePathsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalDurationMs => $composableBuilder(
    column: $table.totalDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPlayedAtMs => $composableBuilder(
    column: $table.lastPlayedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastPositionFilePath => $composableBuilder(
    column: $table.lastPositionFilePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalProgress => $composableBuilder(
    column: $table.totalProgress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get finishedOverride => $composableBuilder(
    column: $table.finishedOverride,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> bookTracksRefs(
    Expression<bool> Function($$BookTracksTableFilterComposer f) f,
  ) {
    final $$BookTracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bookTracks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BookTracksTableFilterComposer(
            $db: $db,
            $table: $db.bookTracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> chaptersRefs(
    Expression<bool> Function($$ChaptersTableFilterComposer f) f,
  ) {
    final $$ChaptersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chapters,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChaptersTableFilterComposer(
            $db: $db,
            $table: $db.chapters,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> bookmarksRefs(
    Expression<bool> Function($$BookmarksTableFilterComposer f) f,
  ) {
    final $$BookmarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bookmarks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BookmarksTableFilterComposer(
            $db: $db,
            $table: $db.bookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> listeningHistoryRefs(
    Expression<bool> Function($$ListeningHistoryTableFilterComposer f) f,
  ) {
    final $$ListeningHistoryTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.listeningHistory,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListeningHistoryTableFilterComposer(
            $db: $db,
            $table: $db.listeningHistory,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> playedPassagesRefs(
    Expression<bool> Function($$PlayedPassagesTableFilterComposer f) f,
  ) {
    final $$PlayedPassagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playedPassages,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayedPassagesTableFilterComposer(
            $db: $db,
            $table: $db.playedPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> playbackCoverageRefs(
    Expression<bool> Function($$PlaybackCoverageTableFilterComposer f) f,
  ) {
    final $$PlaybackCoverageTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playbackCoverage,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaybackCoverageTableFilterComposer(
            $db: $db,
            $table: $db.playbackCoverage,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> listeningJournalRefs(
    Expression<bool> Function($$ListeningJournalTableFilterComposer f) f,
  ) {
    final $$ListeningJournalTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.listeningJournal,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListeningJournalTableFilterComposer(
            $db: $db,
            $table: $db.listeningJournal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> playbackQueueRefs(
    Expression<bool> Function($$PlaybackQueueTableFilterComposer f) f,
  ) {
    final $$PlaybackQueueTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playbackQueue,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaybackQueueTableFilterComposer(
            $db: $db,
            $table: $db.playbackQueue,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> remoteLinksRefs(
    Expression<bool> Function($$RemoteLinksTableFilterComposer f) f,
  ) {
    final $$RemoteLinksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.remoteLinks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemoteLinksTableFilterComposer(
            $db: $db,
            $table: $db.remoteLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> podcastEpisodesRefs(
    Expression<bool> Function($$PodcastEpisodesTableFilterComposer f) f,
  ) {
    final $$PodcastEpisodesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.podcastEpisodes,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PodcastEpisodesTableFilterComposer(
            $db: $db,
            $table: $db.podcastEpisodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> catalogImportsRefs(
    Expression<bool> Function($$CatalogImportsTableFilterComposer f) f,
  ) {
    final $$CatalogImportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.catalogImports,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogImportsTableFilterComposer(
            $db: $db,
            $table: $db.catalogImports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transcriptsRefs(
    Expression<bool> Function($$TranscriptsTableFilterComposer f) f,
  ) {
    final $$TranscriptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transcripts,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TranscriptsTableFilterComposer(
            $db: $db,
            $table: $db.transcripts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BooksTableOrderingComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get seriesOrder => $composableBuilder(
    column: $table.seriesOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playbackPreferencesJson => $composableBuilder(
    column: $table.playbackPreferencesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get albumArtist => $composableBuilder(
    column: $table.albumArtist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePathsJson => $composableBuilder(
    column: $table.filePathsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalDurationMs => $composableBuilder(
    column: $table.totalDurationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPlayedAtMs => $composableBuilder(
    column: $table.lastPlayedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastPositionFilePath => $composableBuilder(
    column: $table.lastPositionFilePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalProgress => $composableBuilder(
    column: $table.totalProgress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get finishedOverride => $composableBuilder(
    column: $table.finishedOverride,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BooksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get series =>
      $composableBuilder(column: $table.series, builder: (column) => column);

  GeneratedColumn<double> get seriesOrder => $composableBuilder(
    column: $table.seriesOrder,
    builder: (column) => column,
  );

  GeneratedColumn<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => column,
  );

  GeneratedColumn<String> get playbackPreferencesJson => $composableBuilder(
    column: $table.playbackPreferencesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mediaType =>
      $composableBuilder(column: $table.mediaType, builder: (column) => column);

  GeneratedColumn<String> get albumArtist => $composableBuilder(
    column: $table.albumArtist,
    builder: (column) => column,
  );

  GeneratedColumn<String> get genre =>
      $composableBuilder(column: $table.genre, builder: (column) => column);

  GeneratedColumn<String> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get coverPath =>
      $composableBuilder(column: $table.coverPath, builder: (column) => column);

  GeneratedColumn<String> get filePathsJson => $composableBuilder(
    column: $table.filePathsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalDurationMs => $composableBuilder(
    column: $table.totalDurationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get addedAtMs =>
      $composableBuilder(column: $table.addedAtMs, builder: (column) => column);

  GeneratedColumn<int> get lastPlayedAtMs => $composableBuilder(
    column: $table.lastPlayedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastPositionFilePath => $composableBuilder(
    column: $table.lastPositionFilePath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => column,
  );

  GeneratedColumn<double> get totalProgress => $composableBuilder(
    column: $table.totalProgress,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get finishedOverride => $composableBuilder(
    column: $table.finishedOverride,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFinished => $composableBuilder(
    column: $table.isFinished,
    builder: (column) => column,
  );

  Expression<T> bookTracksRefs<T extends Object>(
    Expression<T> Function($$BookTracksTableAnnotationComposer a) f,
  ) {
    final $$BookTracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bookTracks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BookTracksTableAnnotationComposer(
            $db: $db,
            $table: $db.bookTracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> chaptersRefs<T extends Object>(
    Expression<T> Function($$ChaptersTableAnnotationComposer a) f,
  ) {
    final $$ChaptersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chapters,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChaptersTableAnnotationComposer(
            $db: $db,
            $table: $db.chapters,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> bookmarksRefs<T extends Object>(
    Expression<T> Function($$BookmarksTableAnnotationComposer a) f,
  ) {
    final $$BookmarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bookmarks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BookmarksTableAnnotationComposer(
            $db: $db,
            $table: $db.bookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> listeningHistoryRefs<T extends Object>(
    Expression<T> Function($$ListeningHistoryTableAnnotationComposer a) f,
  ) {
    final $$ListeningHistoryTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.listeningHistory,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListeningHistoryTableAnnotationComposer(
            $db: $db,
            $table: $db.listeningHistory,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> playedPassagesRefs<T extends Object>(
    Expression<T> Function($$PlayedPassagesTableAnnotationComposer a) f,
  ) {
    final $$PlayedPassagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playedPassages,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayedPassagesTableAnnotationComposer(
            $db: $db,
            $table: $db.playedPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> playbackCoverageRefs<T extends Object>(
    Expression<T> Function($$PlaybackCoverageTableAnnotationComposer a) f,
  ) {
    final $$PlaybackCoverageTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playbackCoverage,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaybackCoverageTableAnnotationComposer(
            $db: $db,
            $table: $db.playbackCoverage,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> listeningJournalRefs<T extends Object>(
    Expression<T> Function($$ListeningJournalTableAnnotationComposer a) f,
  ) {
    final $$ListeningJournalTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.listeningJournal,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ListeningJournalTableAnnotationComposer(
            $db: $db,
            $table: $db.listeningJournal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> playbackQueueRefs<T extends Object>(
    Expression<T> Function($$PlaybackQueueTableAnnotationComposer a) f,
  ) {
    final $$PlaybackQueueTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playbackQueue,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaybackQueueTableAnnotationComposer(
            $db: $db,
            $table: $db.playbackQueue,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> remoteLinksRefs<T extends Object>(
    Expression<T> Function($$RemoteLinksTableAnnotationComposer a) f,
  ) {
    final $$RemoteLinksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.remoteLinks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemoteLinksTableAnnotationComposer(
            $db: $db,
            $table: $db.remoteLinks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> podcastEpisodesRefs<T extends Object>(
    Expression<T> Function($$PodcastEpisodesTableAnnotationComposer a) f,
  ) {
    final $$PodcastEpisodesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.podcastEpisodes,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PodcastEpisodesTableAnnotationComposer(
            $db: $db,
            $table: $db.podcastEpisodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> catalogImportsRefs<T extends Object>(
    Expression<T> Function($$CatalogImportsTableAnnotationComposer a) f,
  ) {
    final $$CatalogImportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.catalogImports,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogImportsTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogImports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transcriptsRefs<T extends Object>(
    Expression<T> Function($$TranscriptsTableAnnotationComposer a) f,
  ) {
    final $$TranscriptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transcripts,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TranscriptsTableAnnotationComposer(
            $db: $db,
            $table: $db.transcripts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BooksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BooksTable,
          Book,
          $$BooksTableFilterComposer,
          $$BooksTableOrderingComposer,
          $$BooksTableAnnotationComposer,
          $$BooksTableCreateCompanionBuilder,
          $$BooksTableUpdateCompanionBuilder,
          (Book, $$BooksTableReferences),
          Book,
          PrefetchHooks Function({
            bool bookTracksRefs,
            bool chaptersRefs,
            bool bookmarksRefs,
            bool listeningHistoryRefs,
            bool playedPassagesRefs,
            bool playbackCoverageRefs,
            bool listeningJournalRefs,
            bool playbackQueueRefs,
            bool remoteLinksRefs,
            bool podcastEpisodesRefs,
            bool catalogImportsRefs,
            bool transcriptsRefs,
          })
        > {
  $$BooksTableTableManager(_$AppDatabase db, $BooksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> series = const Value.absent(),
                Value<double?> seriesOrder = const Value.absent(),
                Value<String> collection = const Value.absent(),
                Value<String> playbackPreferencesJson = const Value.absent(),
                Value<String> mediaType = const Value.absent(),
                Value<String> albumArtist = const Value.absent(),
                Value<String> genre = const Value.absent(),
                Value<String> year = const Value.absent(),
                Value<String> author = const Value.absent(),
                Value<String> coverPath = const Value.absent(),
                Value<String> filePathsJson = const Value.absent(),
                Value<int> totalDurationMs = const Value.absent(),
                Value<int> addedAtMs = const Value.absent(),
                Value<int?> lastPlayedAtMs = const Value.absent(),
                Value<String?> lastPositionFilePath = const Value.absent(),
                Value<int> lastPositionMs = const Value.absent(),
                Value<double> totalProgress = const Value.absent(),
                Value<bool?> finishedOverride = const Value.absent(),
                Value<bool> isFinished = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BooksCompanion(
                id: id,
                title: title,
                series: series,
                seriesOrder: seriesOrder,
                collection: collection,
                playbackPreferencesJson: playbackPreferencesJson,
                mediaType: mediaType,
                albumArtist: albumArtist,
                genre: genre,
                year: year,
                author: author,
                coverPath: coverPath,
                filePathsJson: filePathsJson,
                totalDurationMs: totalDurationMs,
                addedAtMs: addedAtMs,
                lastPlayedAtMs: lastPlayedAtMs,
                lastPositionFilePath: lastPositionFilePath,
                lastPositionMs: lastPositionMs,
                totalProgress: totalProgress,
                finishedOverride: finishedOverride,
                isFinished: isFinished,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String> series = const Value.absent(),
                Value<double?> seriesOrder = const Value.absent(),
                Value<String> collection = const Value.absent(),
                Value<String> playbackPreferencesJson = const Value.absent(),
                Value<String> mediaType = const Value.absent(),
                Value<String> albumArtist = const Value.absent(),
                Value<String> genre = const Value.absent(),
                Value<String> year = const Value.absent(),
                Value<String> author = const Value.absent(),
                Value<String> coverPath = const Value.absent(),
                required String filePathsJson,
                Value<int> totalDurationMs = const Value.absent(),
                required int addedAtMs,
                Value<int?> lastPlayedAtMs = const Value.absent(),
                Value<String?> lastPositionFilePath = const Value.absent(),
                Value<int> lastPositionMs = const Value.absent(),
                Value<double> totalProgress = const Value.absent(),
                Value<bool?> finishedOverride = const Value.absent(),
                Value<bool> isFinished = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BooksCompanion.insert(
                id: id,
                title: title,
                series: series,
                seriesOrder: seriesOrder,
                collection: collection,
                playbackPreferencesJson: playbackPreferencesJson,
                mediaType: mediaType,
                albumArtist: albumArtist,
                genre: genre,
                year: year,
                author: author,
                coverPath: coverPath,
                filePathsJson: filePathsJson,
                totalDurationMs: totalDurationMs,
                addedAtMs: addedAtMs,
                lastPlayedAtMs: lastPlayedAtMs,
                lastPositionFilePath: lastPositionFilePath,
                lastPositionMs: lastPositionMs,
                totalProgress: totalProgress,
                finishedOverride: finishedOverride,
                isFinished: isFinished,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$BooksTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                bookTracksRefs = false,
                chaptersRefs = false,
                bookmarksRefs = false,
                listeningHistoryRefs = false,
                playedPassagesRefs = false,
                playbackCoverageRefs = false,
                listeningJournalRefs = false,
                playbackQueueRefs = false,
                remoteLinksRefs = false,
                podcastEpisodesRefs = false,
                catalogImportsRefs = false,
                transcriptsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (bookTracksRefs) db.bookTracks,
                    if (chaptersRefs) db.chapters,
                    if (bookmarksRefs) db.bookmarks,
                    if (listeningHistoryRefs) db.listeningHistory,
                    if (playedPassagesRefs) db.playedPassages,
                    if (playbackCoverageRefs) db.playbackCoverage,
                    if (listeningJournalRefs) db.listeningJournal,
                    if (playbackQueueRefs) db.playbackQueue,
                    if (remoteLinksRefs) db.remoteLinks,
                    if (podcastEpisodesRefs) db.podcastEpisodes,
                    if (catalogImportsRefs) db.catalogImports,
                    if (transcriptsRefs) db.transcripts,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (bookTracksRefs)
                        await $_getPrefetchedData<Book, $BooksTable, BookTrack>(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._bookTracksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).bookTracksRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (chaptersRefs)
                        await $_getPrefetchedData<Book, $BooksTable, Chapter>(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._chaptersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).chaptersRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (bookmarksRefs)
                        await $_getPrefetchedData<Book, $BooksTable, Bookmark>(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._bookmarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).bookmarksRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (listeningHistoryRefs)
                        await $_getPrefetchedData<
                          Book,
                          $BooksTable,
                          ListeningHistoryData
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._listeningHistoryRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).listeningHistoryRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (playedPassagesRefs)
                        await $_getPrefetchedData<
                          Book,
                          $BooksTable,
                          PlayedPassage
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._playedPassagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).playedPassagesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (playbackCoverageRefs)
                        await $_getPrefetchedData<
                          Book,
                          $BooksTable,
                          CoverageRange
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._playbackCoverageRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).playbackCoverageRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (listeningJournalRefs)
                        await $_getPrefetchedData<
                          Book,
                          $BooksTable,
                          JournalRecord
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._listeningJournalRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).listeningJournalRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (playbackQueueRefs)
                        await $_getPrefetchedData<
                          Book,
                          $BooksTable,
                          PlaybackQueueData
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._playbackQueueRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).playbackQueueRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (remoteLinksRefs)
                        await $_getPrefetchedData<
                          Book,
                          $BooksTable,
                          RemoteLink
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._remoteLinksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).remoteLinksRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (podcastEpisodesRefs)
                        await $_getPrefetchedData<
                          Book,
                          $BooksTable,
                          PodcastEpisode
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._podcastEpisodesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).podcastEpisodesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (catalogImportsRefs)
                        await $_getPrefetchedData<
                          Book,
                          $BooksTable,
                          CatalogImport
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._catalogImportsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).catalogImportsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (transcriptsRefs)
                        await $_getPrefetchedData<
                          Book,
                          $BooksTable,
                          Transcript
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._transcriptsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).transcriptsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.bookId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$BooksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BooksTable,
      Book,
      $$BooksTableFilterComposer,
      $$BooksTableOrderingComposer,
      $$BooksTableAnnotationComposer,
      $$BooksTableCreateCompanionBuilder,
      $$BooksTableUpdateCompanionBuilder,
      (Book, $$BooksTableReferences),
      Book,
      PrefetchHooks Function({
        bool bookTracksRefs,
        bool chaptersRefs,
        bool bookmarksRefs,
        bool listeningHistoryRefs,
        bool playedPassagesRefs,
        bool playbackCoverageRefs,
        bool listeningJournalRefs,
        bool playbackQueueRefs,
        bool remoteLinksRefs,
        bool podcastEpisodesRefs,
        bool catalogImportsRefs,
        bool transcriptsRefs,
      })
    >;
typedef $$BookTracksTableCreateCompanionBuilder =
    BookTracksCompanion Function({
      required String bookId,
      required int trackIndex,
      required String filePath,
      Value<String?> trackTitle,
      Value<int?> trackNumber,
      Value<int?> discNumber,
      Value<int?> durationMs,
      Value<int> rowid,
    });
typedef $$BookTracksTableUpdateCompanionBuilder =
    BookTracksCompanion Function({
      Value<String> bookId,
      Value<int> trackIndex,
      Value<String> filePath,
      Value<String?> trackTitle,
      Value<int?> trackNumber,
      Value<int?> discNumber,
      Value<int?> durationMs,
      Value<int> rowid,
    });

final class $$BookTracksTableReferences
    extends BaseReferences<_$AppDatabase, $BookTracksTable, BookTrack> {
  $$BookTracksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.bookTracks.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BookTracksTableFilterComposer
    extends Composer<_$AppDatabase, $BookTracksTable> {
  $$BookTracksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackTitle => $composableBuilder(
    column: $table.trackTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discNumber => $composableBuilder(
    column: $table.discNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BookTracksTableOrderingComposer
    extends Composer<_$AppDatabase, $BookTracksTable> {
  $$BookTracksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackTitle => $composableBuilder(
    column: $table.trackTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discNumber => $composableBuilder(
    column: $table.discNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BookTracksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookTracksTable> {
  $$BookTracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get trackTitle => $composableBuilder(
    column: $table.trackTitle,
    builder: (column) => column,
  );

  GeneratedColumn<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get discNumber => $composableBuilder(
    column: $table.discNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BookTracksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BookTracksTable,
          BookTrack,
          $$BookTracksTableFilterComposer,
          $$BookTracksTableOrderingComposer,
          $$BookTracksTableAnnotationComposer,
          $$BookTracksTableCreateCompanionBuilder,
          $$BookTracksTableUpdateCompanionBuilder,
          (BookTrack, $$BookTracksTableReferences),
          BookTrack,
          PrefetchHooks Function({bool bookId})
        > {
  $$BookTracksTableTableManager(_$AppDatabase db, $BookTracksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookTracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookTracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookTracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bookId = const Value.absent(),
                Value<int> trackIndex = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String?> trackTitle = const Value.absent(),
                Value<int?> trackNumber = const Value.absent(),
                Value<int?> discNumber = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BookTracksCompanion(
                bookId: bookId,
                trackIndex: trackIndex,
                filePath: filePath,
                trackTitle: trackTitle,
                trackNumber: trackNumber,
                discNumber: discNumber,
                durationMs: durationMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bookId,
                required int trackIndex,
                required String filePath,
                Value<String?> trackTitle = const Value.absent(),
                Value<int?> trackNumber = const Value.absent(),
                Value<int?> discNumber = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BookTracksCompanion.insert(
                bookId: bookId,
                trackIndex: trackIndex,
                filePath: filePath,
                trackTitle: trackTitle,
                trackNumber: trackNumber,
                discNumber: discNumber,
                durationMs: durationMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$BookTracksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable: $$BookTracksTableReferences
                                    ._bookIdTable(db),
                                referencedColumn: $$BookTracksTableReferences
                                    ._bookIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BookTracksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BookTracksTable,
      BookTrack,
      $$BookTracksTableFilterComposer,
      $$BookTracksTableOrderingComposer,
      $$BookTracksTableAnnotationComposer,
      $$BookTracksTableCreateCompanionBuilder,
      $$BookTracksTableUpdateCompanionBuilder,
      (BookTrack, $$BookTracksTableReferences),
      BookTrack,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$ChaptersTableCreateCompanionBuilder =
    ChaptersCompanion Function({
      required String id,
      required String bookId,
      required String title,
      required int startMs,
      required int endMs,
      Value<String?> filePath,
      Value<int> trackIndex,
      Value<int> rowid,
    });
typedef $$ChaptersTableUpdateCompanionBuilder =
    ChaptersCompanion Function({
      Value<String> id,
      Value<String> bookId,
      Value<String> title,
      Value<int> startMs,
      Value<int> endMs,
      Value<String?> filePath,
      Value<int> trackIndex,
      Value<int> rowid,
    });

final class $$ChaptersTableReferences
    extends BaseReferences<_$AppDatabase, $ChaptersTable, Chapter> {
  $$ChaptersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.chapters.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ChaptersTableFilterComposer
    extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChaptersTableOrderingComposer
    extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChaptersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<int> get trackIndex => $composableBuilder(
    column: $table.trackIndex,
    builder: (column) => column,
  );

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChaptersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChaptersTable,
          Chapter,
          $$ChaptersTableFilterComposer,
          $$ChaptersTableOrderingComposer,
          $$ChaptersTableAnnotationComposer,
          $$ChaptersTableCreateCompanionBuilder,
          $$ChaptersTableUpdateCompanionBuilder,
          (Chapter, $$ChaptersTableReferences),
          Chapter,
          PrefetchHooks Function({bool bookId})
        > {
  $$ChaptersTableTableManager(_$AppDatabase db, $ChaptersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChaptersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChaptersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChaptersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
                Value<String?> filePath = const Value.absent(),
                Value<int> trackIndex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChaptersCompanion(
                id: id,
                bookId: bookId,
                title: title,
                startMs: startMs,
                endMs: endMs,
                filePath: filePath,
                trackIndex: trackIndex,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bookId,
                required String title,
                required int startMs,
                required int endMs,
                Value<String?> filePath = const Value.absent(),
                Value<int> trackIndex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChaptersCompanion.insert(
                id: id,
                bookId: bookId,
                title: title,
                startMs: startMs,
                endMs: endMs,
                filePath: filePath,
                trackIndex: trackIndex,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ChaptersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable: $$ChaptersTableReferences
                                    ._bookIdTable(db),
                                referencedColumn: $$ChaptersTableReferences
                                    ._bookIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ChaptersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChaptersTable,
      Chapter,
      $$ChaptersTableFilterComposer,
      $$ChaptersTableOrderingComposer,
      $$ChaptersTableAnnotationComposer,
      $$ChaptersTableCreateCompanionBuilder,
      $$ChaptersTableUpdateCompanionBuilder,
      (Chapter, $$ChaptersTableReferences),
      Chapter,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$BookmarksTableCreateCompanionBuilder =
    BookmarksCompanion Function({
      required String id,
      required String bookId,
      required String title,
      Value<String?> note,
      Value<String> kind,
      required String filePath,
      required int positionMs,
      required int bookPositionMs,
      required int createdAtMs,
      Value<int?> chapterIndex,
      Value<int> rowid,
    });
typedef $$BookmarksTableUpdateCompanionBuilder =
    BookmarksCompanion Function({
      Value<String> id,
      Value<String> bookId,
      Value<String> title,
      Value<String?> note,
      Value<String> kind,
      Value<String> filePath,
      Value<int> positionMs,
      Value<int> bookPositionMs,
      Value<int> createdAtMs,
      Value<int?> chapterIndex,
      Value<int> rowid,
    });

final class $$BookmarksTableReferences
    extends BaseReferences<_$AppDatabase, $BookmarksTable, Bookmark> {
  $$BookmarksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.bookmarks.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bookPositionMs => $composableBuilder(
    column: $table.bookPositionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapterIndex => $composableBuilder(
    column: $table.chapterIndex,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bookPositionMs => $composableBuilder(
    column: $table.bookPositionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapterIndex => $composableBuilder(
    column: $table.chapterIndex,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bookPositionMs => $composableBuilder(
    column: $table.bookPositionMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get chapterIndex => $composableBuilder(
    column: $table.chapterIndex,
    builder: (column) => column,
  );

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BookmarksTable,
          Bookmark,
          $$BookmarksTableFilterComposer,
          $$BookmarksTableOrderingComposer,
          $$BookmarksTableAnnotationComposer,
          $$BookmarksTableCreateCompanionBuilder,
          $$BookmarksTableUpdateCompanionBuilder,
          (Bookmark, $$BookmarksTableReferences),
          Bookmark,
          PrefetchHooks Function({bool bookId})
        > {
  $$BookmarksTableTableManager(_$AppDatabase db, $BookmarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<int> bookPositionMs = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int?> chapterIndex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BookmarksCompanion(
                id: id,
                bookId: bookId,
                title: title,
                note: note,
                kind: kind,
                filePath: filePath,
                positionMs: positionMs,
                bookPositionMs: bookPositionMs,
                createdAtMs: createdAtMs,
                chapterIndex: chapterIndex,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bookId,
                required String title,
                Value<String?> note = const Value.absent(),
                Value<String> kind = const Value.absent(),
                required String filePath,
                required int positionMs,
                required int bookPositionMs,
                required int createdAtMs,
                Value<int?> chapterIndex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BookmarksCompanion.insert(
                id: id,
                bookId: bookId,
                title: title,
                note: note,
                kind: kind,
                filePath: filePath,
                positionMs: positionMs,
                bookPositionMs: bookPositionMs,
                createdAtMs: createdAtMs,
                chapterIndex: chapterIndex,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$BookmarksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable: $$BookmarksTableReferences
                                    ._bookIdTable(db),
                                referencedColumn: $$BookmarksTableReferences
                                    ._bookIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BookmarksTable,
      Bookmark,
      $$BookmarksTableFilterComposer,
      $$BookmarksTableOrderingComposer,
      $$BookmarksTableAnnotationComposer,
      $$BookmarksTableCreateCompanionBuilder,
      $$BookmarksTableUpdateCompanionBuilder,
      (Bookmark, $$BookmarksTableReferences),
      Bookmark,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$ListeningHistoryTableCreateCompanionBuilder =
    ListeningHistoryCompanion Function({
      required String id,
      required String bookId,
      required int startedAtMs,
      Value<int?> endedAtMs,
      Value<int> startMs,
      Value<int> endMs,
      Value<int> listenedMs,
      Value<double> speed,
      Value<int> rowid,
    });
typedef $$ListeningHistoryTableUpdateCompanionBuilder =
    ListeningHistoryCompanion Function({
      Value<String> id,
      Value<String> bookId,
      Value<int> startedAtMs,
      Value<int?> endedAtMs,
      Value<int> startMs,
      Value<int> endMs,
      Value<int> listenedMs,
      Value<double> speed,
      Value<int> rowid,
    });

final class $$ListeningHistoryTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ListeningHistoryTable,
          ListeningHistoryData
        > {
  $$ListeningHistoryTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.listeningHistory.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ListeningHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $ListeningHistoryTable> {
  $$ListeningHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get listenedMs => $composableBuilder(
    column: $table.listenedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ListeningHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $ListeningHistoryTable> {
  $$ListeningHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get listenedMs => $composableBuilder(
    column: $table.listenedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ListeningHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $ListeningHistoryTable> {
  $$ListeningHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endedAtMs =>
      $composableBuilder(column: $table.endedAtMs, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<int> get listenedMs => $composableBuilder(
    column: $table.listenedMs,
    builder: (column) => column,
  );

  GeneratedColumn<double> get speed =>
      $composableBuilder(column: $table.speed, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ListeningHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ListeningHistoryTable,
          ListeningHistoryData,
          $$ListeningHistoryTableFilterComposer,
          $$ListeningHistoryTableOrderingComposer,
          $$ListeningHistoryTableAnnotationComposer,
          $$ListeningHistoryTableCreateCompanionBuilder,
          $$ListeningHistoryTableUpdateCompanionBuilder,
          (ListeningHistoryData, $$ListeningHistoryTableReferences),
          ListeningHistoryData,
          PrefetchHooks Function({bool bookId})
        > {
  $$ListeningHistoryTableTableManager(
    _$AppDatabase db,
    $ListeningHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ListeningHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ListeningHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ListeningHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<int> startedAtMs = const Value.absent(),
                Value<int?> endedAtMs = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
                Value<int> listenedMs = const Value.absent(),
                Value<double> speed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ListeningHistoryCompanion(
                id: id,
                bookId: bookId,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                startMs: startMs,
                endMs: endMs,
                listenedMs: listenedMs,
                speed: speed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bookId,
                required int startedAtMs,
                Value<int?> endedAtMs = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
                Value<int> listenedMs = const Value.absent(),
                Value<double> speed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ListeningHistoryCompanion.insert(
                id: id,
                bookId: bookId,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                startMs: startMs,
                endMs: endMs,
                listenedMs: listenedMs,
                speed: speed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ListeningHistoryTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable:
                                    $$ListeningHistoryTableReferences
                                        ._bookIdTable(db),
                                referencedColumn:
                                    $$ListeningHistoryTableReferences
                                        ._bookIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ListeningHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ListeningHistoryTable,
      ListeningHistoryData,
      $$ListeningHistoryTableFilterComposer,
      $$ListeningHistoryTableOrderingComposer,
      $$ListeningHistoryTableAnnotationComposer,
      $$ListeningHistoryTableCreateCompanionBuilder,
      $$ListeningHistoryTableUpdateCompanionBuilder,
      (ListeningHistoryData, $$ListeningHistoryTableReferences),
      ListeningHistoryData,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$PlayedPassagesTableCreateCompanionBuilder =
    PlayedPassagesCompanion Function({
      Value<int> id,
      required String bookId,
      required String filePath,
      required int startMs,
      required int endMs,
      required int heardAtMs,
    });
typedef $$PlayedPassagesTableUpdateCompanionBuilder =
    PlayedPassagesCompanion Function({
      Value<int> id,
      Value<String> bookId,
      Value<String> filePath,
      Value<int> startMs,
      Value<int> endMs,
      Value<int> heardAtMs,
    });

final class $$PlayedPassagesTableReferences
    extends BaseReferences<_$AppDatabase, $PlayedPassagesTable, PlayedPassage> {
  $$PlayedPassagesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.playedPassages.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlayedPassagesTableFilterComposer
    extends Composer<_$AppDatabase, $PlayedPassagesTable> {
  $$PlayedPassagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get heardAtMs => $composableBuilder(
    column: $table.heardAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayedPassagesTableOrderingComposer
    extends Composer<_$AppDatabase, $PlayedPassagesTable> {
  $$PlayedPassagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get heardAtMs => $composableBuilder(
    column: $table.heardAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayedPassagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlayedPassagesTable> {
  $$PlayedPassagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<int> get heardAtMs =>
      $composableBuilder(column: $table.heardAtMs, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayedPassagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlayedPassagesTable,
          PlayedPassage,
          $$PlayedPassagesTableFilterComposer,
          $$PlayedPassagesTableOrderingComposer,
          $$PlayedPassagesTableAnnotationComposer,
          $$PlayedPassagesTableCreateCompanionBuilder,
          $$PlayedPassagesTableUpdateCompanionBuilder,
          (PlayedPassage, $$PlayedPassagesTableReferences),
          PlayedPassage,
          PrefetchHooks Function({bool bookId})
        > {
  $$PlayedPassagesTableTableManager(
    _$AppDatabase db,
    $PlayedPassagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlayedPassagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlayedPassagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlayedPassagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
                Value<int> heardAtMs = const Value.absent(),
              }) => PlayedPassagesCompanion(
                id: id,
                bookId: bookId,
                filePath: filePath,
                startMs: startMs,
                endMs: endMs,
                heardAtMs: heardAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String bookId,
                required String filePath,
                required int startMs,
                required int endMs,
                required int heardAtMs,
              }) => PlayedPassagesCompanion.insert(
                id: id,
                bookId: bookId,
                filePath: filePath,
                startMs: startMs,
                endMs: endMs,
                heardAtMs: heardAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PlayedPassagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable: $$PlayedPassagesTableReferences
                                    ._bookIdTable(db),
                                referencedColumn:
                                    $$PlayedPassagesTableReferences
                                        ._bookIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlayedPassagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlayedPassagesTable,
      PlayedPassage,
      $$PlayedPassagesTableFilterComposer,
      $$PlayedPassagesTableOrderingComposer,
      $$PlayedPassagesTableAnnotationComposer,
      $$PlayedPassagesTableCreateCompanionBuilder,
      $$PlayedPassagesTableUpdateCompanionBuilder,
      (PlayedPassage, $$PlayedPassagesTableReferences),
      PlayedPassage,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$PlaybackCoverageTableCreateCompanionBuilder =
    PlaybackCoverageCompanion Function({
      Value<int> id,
      required String bookId,
      required String filePath,
      required int startMs,
      required int endMs,
    });
typedef $$PlaybackCoverageTableUpdateCompanionBuilder =
    PlaybackCoverageCompanion Function({
      Value<int> id,
      Value<String> bookId,
      Value<String> filePath,
      Value<int> startMs,
      Value<int> endMs,
    });

final class $$PlaybackCoverageTableReferences
    extends
        BaseReferences<_$AppDatabase, $PlaybackCoverageTable, CoverageRange> {
  $$PlaybackCoverageTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.playbackCoverage.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlaybackCoverageTableFilterComposer
    extends Composer<_$AppDatabase, $PlaybackCoverageTable> {
  $$PlaybackCoverageTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaybackCoverageTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaybackCoverageTable> {
  $$PlaybackCoverageTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaybackCoverageTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaybackCoverageTable> {
  $$PlaybackCoverageTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaybackCoverageTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaybackCoverageTable,
          CoverageRange,
          $$PlaybackCoverageTableFilterComposer,
          $$PlaybackCoverageTableOrderingComposer,
          $$PlaybackCoverageTableAnnotationComposer,
          $$PlaybackCoverageTableCreateCompanionBuilder,
          $$PlaybackCoverageTableUpdateCompanionBuilder,
          (CoverageRange, $$PlaybackCoverageTableReferences),
          CoverageRange,
          PrefetchHooks Function({bool bookId})
        > {
  $$PlaybackCoverageTableTableManager(
    _$AppDatabase db,
    $PlaybackCoverageTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackCoverageTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackCoverageTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackCoverageTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
              }) => PlaybackCoverageCompanion(
                id: id,
                bookId: bookId,
                filePath: filePath,
                startMs: startMs,
                endMs: endMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String bookId,
                required String filePath,
                required int startMs,
                required int endMs,
              }) => PlaybackCoverageCompanion.insert(
                id: id,
                bookId: bookId,
                filePath: filePath,
                startMs: startMs,
                endMs: endMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PlaybackCoverageTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable:
                                    $$PlaybackCoverageTableReferences
                                        ._bookIdTable(db),
                                referencedColumn:
                                    $$PlaybackCoverageTableReferences
                                        ._bookIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlaybackCoverageTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaybackCoverageTable,
      CoverageRange,
      $$PlaybackCoverageTableFilterComposer,
      $$PlaybackCoverageTableOrderingComposer,
      $$PlaybackCoverageTableAnnotationComposer,
      $$PlaybackCoverageTableCreateCompanionBuilder,
      $$PlaybackCoverageTableUpdateCompanionBuilder,
      (CoverageRange, $$PlaybackCoverageTableReferences),
      CoverageRange,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$ListeningJournalTableCreateCompanionBuilder =
    ListeningJournalCompanion Function({
      required String id,
      required String bookId,
      required String kind,
      Value<String> bookTitle,
      Value<String?> chapterTitle,
      required String filePath,
      required int startMs,
      required int endMs,
      Value<String?> targetFilePath,
      Value<int?> targetPositionMs,
      required int startedAtMs,
      required int endedAtMs,
      required int utcOffsetMinutes,
      Value<double> speed,
      Value<String?> reason,
      Value<int> rowid,
    });
typedef $$ListeningJournalTableUpdateCompanionBuilder =
    ListeningJournalCompanion Function({
      Value<String> id,
      Value<String> bookId,
      Value<String> kind,
      Value<String> bookTitle,
      Value<String?> chapterTitle,
      Value<String> filePath,
      Value<int> startMs,
      Value<int> endMs,
      Value<String?> targetFilePath,
      Value<int?> targetPositionMs,
      Value<int> startedAtMs,
      Value<int> endedAtMs,
      Value<int> utcOffsetMinutes,
      Value<double> speed,
      Value<String?> reason,
      Value<int> rowid,
    });

final class $$ListeningJournalTableReferences
    extends
        BaseReferences<_$AppDatabase, $ListeningJournalTable, JournalRecord> {
  $$ListeningJournalTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.listeningJournal.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ListeningJournalTableFilterComposer
    extends Composer<_$AppDatabase, $ListeningJournalTable> {
  $$ListeningJournalTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookTitle => $composableBuilder(
    column: $table.bookTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetFilePath => $composableBuilder(
    column: $table.targetFilePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetPositionMs => $composableBuilder(
    column: $table.targetPositionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ListeningJournalTableOrderingComposer
    extends Composer<_$AppDatabase, $ListeningJournalTable> {
  $$ListeningJournalTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookTitle => $composableBuilder(
    column: $table.bookTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetFilePath => $composableBuilder(
    column: $table.targetFilePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetPositionMs => $composableBuilder(
    column: $table.targetPositionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ListeningJournalTableAnnotationComposer
    extends Composer<_$AppDatabase, $ListeningJournalTable> {
  $$ListeningJournalTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get bookTitle =>
      $composableBuilder(column: $table.bookTitle, builder: (column) => column);

  GeneratedColumn<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<String> get targetFilePath => $composableBuilder(
    column: $table.targetFilePath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetPositionMs => $composableBuilder(
    column: $table.targetPositionMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endedAtMs =>
      $composableBuilder(column: $table.endedAtMs, builder: (column) => column);

  GeneratedColumn<int> get utcOffsetMinutes => $composableBuilder(
    column: $table.utcOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<double> get speed =>
      $composableBuilder(column: $table.speed, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ListeningJournalTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ListeningJournalTable,
          JournalRecord,
          $$ListeningJournalTableFilterComposer,
          $$ListeningJournalTableOrderingComposer,
          $$ListeningJournalTableAnnotationComposer,
          $$ListeningJournalTableCreateCompanionBuilder,
          $$ListeningJournalTableUpdateCompanionBuilder,
          (JournalRecord, $$ListeningJournalTableReferences),
          JournalRecord,
          PrefetchHooks Function({bool bookId})
        > {
  $$ListeningJournalTableTableManager(
    _$AppDatabase db,
    $ListeningJournalTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ListeningJournalTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ListeningJournalTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ListeningJournalTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> bookTitle = const Value.absent(),
                Value<String?> chapterTitle = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
                Value<String?> targetFilePath = const Value.absent(),
                Value<int?> targetPositionMs = const Value.absent(),
                Value<int> startedAtMs = const Value.absent(),
                Value<int> endedAtMs = const Value.absent(),
                Value<int> utcOffsetMinutes = const Value.absent(),
                Value<double> speed = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ListeningJournalCompanion(
                id: id,
                bookId: bookId,
                kind: kind,
                bookTitle: bookTitle,
                chapterTitle: chapterTitle,
                filePath: filePath,
                startMs: startMs,
                endMs: endMs,
                targetFilePath: targetFilePath,
                targetPositionMs: targetPositionMs,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                utcOffsetMinutes: utcOffsetMinutes,
                speed: speed,
                reason: reason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bookId,
                required String kind,
                Value<String> bookTitle = const Value.absent(),
                Value<String?> chapterTitle = const Value.absent(),
                required String filePath,
                required int startMs,
                required int endMs,
                Value<String?> targetFilePath = const Value.absent(),
                Value<int?> targetPositionMs = const Value.absent(),
                required int startedAtMs,
                required int endedAtMs,
                required int utcOffsetMinutes,
                Value<double> speed = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ListeningJournalCompanion.insert(
                id: id,
                bookId: bookId,
                kind: kind,
                bookTitle: bookTitle,
                chapterTitle: chapterTitle,
                filePath: filePath,
                startMs: startMs,
                endMs: endMs,
                targetFilePath: targetFilePath,
                targetPositionMs: targetPositionMs,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                utcOffsetMinutes: utcOffsetMinutes,
                speed: speed,
                reason: reason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ListeningJournalTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable:
                                    $$ListeningJournalTableReferences
                                        ._bookIdTable(db),
                                referencedColumn:
                                    $$ListeningJournalTableReferences
                                        ._bookIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ListeningJournalTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ListeningJournalTable,
      JournalRecord,
      $$ListeningJournalTableFilterComposer,
      $$ListeningJournalTableOrderingComposer,
      $$ListeningJournalTableAnnotationComposer,
      $$ListeningJournalTableCreateCompanionBuilder,
      $$ListeningJournalTableUpdateCompanionBuilder,
      (JournalRecord, $$ListeningJournalTableReferences),
      JournalRecord,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$PlaybackQueueTableCreateCompanionBuilder =
    PlaybackQueueCompanion Function({
      required String bookId,
      required int position,
      Value<int> rowid,
    });
typedef $$PlaybackQueueTableUpdateCompanionBuilder =
    PlaybackQueueCompanion Function({
      Value<String> bookId,
      Value<int> position,
      Value<int> rowid,
    });

final class $$PlaybackQueueTableReferences
    extends
        BaseReferences<_$AppDatabase, $PlaybackQueueTable, PlaybackQueueData> {
  $$PlaybackQueueTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.playbackQueue.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlaybackQueueTableFilterComposer
    extends Composer<_$AppDatabase, $PlaybackQueueTable> {
  $$PlaybackQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaybackQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaybackQueueTable> {
  $$PlaybackQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaybackQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaybackQueueTable> {
  $$PlaybackQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaybackQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaybackQueueTable,
          PlaybackQueueData,
          $$PlaybackQueueTableFilterComposer,
          $$PlaybackQueueTableOrderingComposer,
          $$PlaybackQueueTableAnnotationComposer,
          $$PlaybackQueueTableCreateCompanionBuilder,
          $$PlaybackQueueTableUpdateCompanionBuilder,
          (PlaybackQueueData, $$PlaybackQueueTableReferences),
          PlaybackQueueData,
          PrefetchHooks Function({bool bookId})
        > {
  $$PlaybackQueueTableTableManager(_$AppDatabase db, $PlaybackQueueTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaybackQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaybackQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaybackQueueTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bookId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlaybackQueueCompanion(
                bookId: bookId,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bookId,
                required int position,
                Value<int> rowid = const Value.absent(),
              }) => PlaybackQueueCompanion.insert(
                bookId: bookId,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PlaybackQueueTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable: $$PlaybackQueueTableReferences
                                    ._bookIdTable(db),
                                referencedColumn: $$PlaybackQueueTableReferences
                                    ._bookIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlaybackQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaybackQueueTable,
      PlaybackQueueData,
      $$PlaybackQueueTableFilterComposer,
      $$PlaybackQueueTableOrderingComposer,
      $$PlaybackQueueTableAnnotationComposer,
      $$PlaybackQueueTableCreateCompanionBuilder,
      $$PlaybackQueueTableUpdateCompanionBuilder,
      (PlaybackQueueData, $$PlaybackQueueTableReferences),
      PlaybackQueueData,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$RemoteLinksTableCreateCompanionBuilder =
    RemoteLinksCompanion Function({
      required String bookId,
      required String serverUrl,
      required String userId,
      required String itemId,
      Value<int> rowid,
    });
typedef $$RemoteLinksTableUpdateCompanionBuilder =
    RemoteLinksCompanion Function({
      Value<String> bookId,
      Value<String> serverUrl,
      Value<String> userId,
      Value<String> itemId,
      Value<int> rowid,
    });

final class $$RemoteLinksTableReferences
    extends BaseReferences<_$AppDatabase, $RemoteLinksTable, RemoteLink> {
  $$RemoteLinksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.remoteLinks.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RemoteLinksTableFilterComposer
    extends Composer<_$AppDatabase, $RemoteLinksTable> {
  $$RemoteLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get serverUrl => $composableBuilder(
    column: $table.serverUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemoteLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $RemoteLinksTable> {
  $$RemoteLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get serverUrl => $composableBuilder(
    column: $table.serverUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemoteLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $RemoteLinksTable> {
  $$RemoteLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get serverUrl =>
      $composableBuilder(column: $table.serverUrl, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RemoteLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RemoteLinksTable,
          RemoteLink,
          $$RemoteLinksTableFilterComposer,
          $$RemoteLinksTableOrderingComposer,
          $$RemoteLinksTableAnnotationComposer,
          $$RemoteLinksTableCreateCompanionBuilder,
          $$RemoteLinksTableUpdateCompanionBuilder,
          (RemoteLink, $$RemoteLinksTableReferences),
          RemoteLink,
          PrefetchHooks Function({bool bookId})
        > {
  $$RemoteLinksTableTableManager(_$AppDatabase db, $RemoteLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RemoteLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RemoteLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RemoteLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bookId = const Value.absent(),
                Value<String> serverUrl = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RemoteLinksCompanion(
                bookId: bookId,
                serverUrl: serverUrl,
                userId: userId,
                itemId: itemId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bookId,
                required String serverUrl,
                required String userId,
                required String itemId,
                Value<int> rowid = const Value.absent(),
              }) => RemoteLinksCompanion.insert(
                bookId: bookId,
                serverUrl: serverUrl,
                userId: userId,
                itemId: itemId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$RemoteLinksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable: $$RemoteLinksTableReferences
                                    ._bookIdTable(db),
                                referencedColumn: $$RemoteLinksTableReferences
                                    ._bookIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RemoteLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RemoteLinksTable,
      RemoteLink,
      $$RemoteLinksTableFilterComposer,
      $$RemoteLinksTableOrderingComposer,
      $$RemoteLinksTableAnnotationComposer,
      $$RemoteLinksTableCreateCompanionBuilder,
      $$RemoteLinksTableUpdateCompanionBuilder,
      (RemoteLink, $$RemoteLinksTableReferences),
      RemoteLink,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$RadioStationsTableCreateCompanionBuilder =
    RadioStationsCompanion Function({
      required String id,
      required String name,
      required String streamUrl,
      Value<String> homepage,
      Value<bool> favorite,
      required int addedAtMs,
      Value<int?> lastPlayedAtMs,
      Value<String> codec,
      Value<int> bitrate,
      Value<bool> hls,
      Value<String> countryCode,
      Value<String> language,
      Value<String> tags,
      Value<String> logoUrl,
      Value<String> directoryUuid,
      Value<int> rowid,
    });
typedef $$RadioStationsTableUpdateCompanionBuilder =
    RadioStationsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> streamUrl,
      Value<String> homepage,
      Value<bool> favorite,
      Value<int> addedAtMs,
      Value<int?> lastPlayedAtMs,
      Value<String> codec,
      Value<int> bitrate,
      Value<bool> hls,
      Value<String> countryCode,
      Value<String> language,
      Value<String> tags,
      Value<String> logoUrl,
      Value<String> directoryUuid,
      Value<int> rowid,
    });

class $$RadioStationsTableFilterComposer
    extends Composer<_$AppDatabase, $RadioStationsTable> {
  $$RadioStationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get streamUrl => $composableBuilder(
    column: $table.streamUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get homepage => $composableBuilder(
    column: $table.homepage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPlayedAtMs => $composableBuilder(
    column: $table.lastPlayedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get codec => $composableBuilder(
    column: $table.codec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bitrate => $composableBuilder(
    column: $table.bitrate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hls => $composableBuilder(
    column: $table.hls,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get logoUrl => $composableBuilder(
    column: $table.logoUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get directoryUuid => $composableBuilder(
    column: $table.directoryUuid,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RadioStationsTableOrderingComposer
    extends Composer<_$AppDatabase, $RadioStationsTable> {
  $$RadioStationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get streamUrl => $composableBuilder(
    column: $table.streamUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get homepage => $composableBuilder(
    column: $table.homepage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPlayedAtMs => $composableBuilder(
    column: $table.lastPlayedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get codec => $composableBuilder(
    column: $table.codec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bitrate => $composableBuilder(
    column: $table.bitrate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hls => $composableBuilder(
    column: $table.hls,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get logoUrl => $composableBuilder(
    column: $table.logoUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get directoryUuid => $composableBuilder(
    column: $table.directoryUuid,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RadioStationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RadioStationsTable> {
  $$RadioStationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get streamUrl =>
      $composableBuilder(column: $table.streamUrl, builder: (column) => column);

  GeneratedColumn<String> get homepage =>
      $composableBuilder(column: $table.homepage, builder: (column) => column);

  GeneratedColumn<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => column);

  GeneratedColumn<int> get addedAtMs =>
      $composableBuilder(column: $table.addedAtMs, builder: (column) => column);

  GeneratedColumn<int> get lastPlayedAtMs => $composableBuilder(
    column: $table.lastPlayedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get codec =>
      $composableBuilder(column: $table.codec, builder: (column) => column);

  GeneratedColumn<int> get bitrate =>
      $composableBuilder(column: $table.bitrate, builder: (column) => column);

  GeneratedColumn<bool> get hls =>
      $composableBuilder(column: $table.hls, builder: (column) => column);

  GeneratedColumn<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<String> get logoUrl =>
      $composableBuilder(column: $table.logoUrl, builder: (column) => column);

  GeneratedColumn<String> get directoryUuid => $composableBuilder(
    column: $table.directoryUuid,
    builder: (column) => column,
  );
}

class $$RadioStationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RadioStationsTable,
          RadioStation,
          $$RadioStationsTableFilterComposer,
          $$RadioStationsTableOrderingComposer,
          $$RadioStationsTableAnnotationComposer,
          $$RadioStationsTableCreateCompanionBuilder,
          $$RadioStationsTableUpdateCompanionBuilder,
          (
            RadioStation,
            BaseReferences<_$AppDatabase, $RadioStationsTable, RadioStation>,
          ),
          RadioStation,
          PrefetchHooks Function()
        > {
  $$RadioStationsTableTableManager(_$AppDatabase db, $RadioStationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RadioStationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RadioStationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RadioStationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> streamUrl = const Value.absent(),
                Value<String> homepage = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<int> addedAtMs = const Value.absent(),
                Value<int?> lastPlayedAtMs = const Value.absent(),
                Value<String> codec = const Value.absent(),
                Value<int> bitrate = const Value.absent(),
                Value<bool> hls = const Value.absent(),
                Value<String> countryCode = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<String> logoUrl = const Value.absent(),
                Value<String> directoryUuid = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RadioStationsCompanion(
                id: id,
                name: name,
                streamUrl: streamUrl,
                homepage: homepage,
                favorite: favorite,
                addedAtMs: addedAtMs,
                lastPlayedAtMs: lastPlayedAtMs,
                codec: codec,
                bitrate: bitrate,
                hls: hls,
                countryCode: countryCode,
                language: language,
                tags: tags,
                logoUrl: logoUrl,
                directoryUuid: directoryUuid,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String streamUrl,
                Value<String> homepage = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                required int addedAtMs,
                Value<int?> lastPlayedAtMs = const Value.absent(),
                Value<String> codec = const Value.absent(),
                Value<int> bitrate = const Value.absent(),
                Value<bool> hls = const Value.absent(),
                Value<String> countryCode = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<String> logoUrl = const Value.absent(),
                Value<String> directoryUuid = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RadioStationsCompanion.insert(
                id: id,
                name: name,
                streamUrl: streamUrl,
                homepage: homepage,
                favorite: favorite,
                addedAtMs: addedAtMs,
                lastPlayedAtMs: lastPlayedAtMs,
                codec: codec,
                bitrate: bitrate,
                hls: hls,
                countryCode: countryCode,
                language: language,
                tags: tags,
                logoUrl: logoUrl,
                directoryUuid: directoryUuid,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RadioStationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RadioStationsTable,
      RadioStation,
      $$RadioStationsTableFilterComposer,
      $$RadioStationsTableOrderingComposer,
      $$RadioStationsTableAnnotationComposer,
      $$RadioStationsTableCreateCompanionBuilder,
      $$RadioStationsTableUpdateCompanionBuilder,
      (
        RadioStation,
        BaseReferences<_$AppDatabase, $RadioStationsTable, RadioStation>,
      ),
      RadioStation,
      PrefetchHooks Function()
    >;
typedef $$PodcastsTableCreateCompanionBuilder =
    PodcastsCompanion Function({
      required String id,
      required String title,
      Value<String> author,
      Value<String> description,
      Value<String> feedUrl,
      Value<bool> isPrivate,
      Value<String> homepage,
      Value<String> imageUrl,
      Value<String> license,
      Value<String> licenseUrl,
      Value<bool> autoDownload,
      Value<String> etag,
      Value<String> lastModified,
      Value<int?> lastRefreshedAtMs,
      required int addedAtMs,
      Value<int> rowid,
    });
typedef $$PodcastsTableUpdateCompanionBuilder =
    PodcastsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> author,
      Value<String> description,
      Value<String> feedUrl,
      Value<bool> isPrivate,
      Value<String> homepage,
      Value<String> imageUrl,
      Value<String> license,
      Value<String> licenseUrl,
      Value<bool> autoDownload,
      Value<String> etag,
      Value<String> lastModified,
      Value<int?> lastRefreshedAtMs,
      Value<int> addedAtMs,
      Value<int> rowid,
    });

final class $$PodcastsTableReferences
    extends BaseReferences<_$AppDatabase, $PodcastsTable, Podcast> {
  $$PodcastsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PodcastEpisodesTable, List<PodcastEpisode>>
  _podcastEpisodesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.podcastEpisodes,
    aliasName: $_aliasNameGenerator(
      db.podcasts.id,
      db.podcastEpisodes.podcastId,
    ),
  );

  $$PodcastEpisodesTableProcessedTableManager get podcastEpisodesRefs {
    final manager = $$PodcastEpisodesTableTableManager(
      $_db,
      $_db.podcastEpisodes,
    ).filter((f) => f.podcastId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _podcastEpisodesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PodcastsTableFilterComposer
    extends Composer<_$AppDatabase, $PodcastsTable> {
  $$PodcastsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get homepage => $composableBuilder(
    column: $table.homepage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get license => $composableBuilder(
    column: $table.license,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get licenseUrl => $composableBuilder(
    column: $table.licenseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoDownload => $composableBuilder(
    column: $table.autoDownload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastModified => $composableBuilder(
    column: $table.lastModified,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastRefreshedAtMs => $composableBuilder(
    column: $table.lastRefreshedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> podcastEpisodesRefs(
    Expression<bool> Function($$PodcastEpisodesTableFilterComposer f) f,
  ) {
    final $$PodcastEpisodesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.podcastEpisodes,
      getReferencedColumn: (t) => t.podcastId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PodcastEpisodesTableFilterComposer(
            $db: $db,
            $table: $db.podcastEpisodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PodcastsTableOrderingComposer
    extends Composer<_$AppDatabase, $PodcastsTable> {
  $$PodcastsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPrivate => $composableBuilder(
    column: $table.isPrivate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get homepage => $composableBuilder(
    column: $table.homepage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get license => $composableBuilder(
    column: $table.license,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get licenseUrl => $composableBuilder(
    column: $table.licenseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoDownload => $composableBuilder(
    column: $table.autoDownload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastModified => $composableBuilder(
    column: $table.lastModified,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastRefreshedAtMs => $composableBuilder(
    column: $table.lastRefreshedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PodcastsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PodcastsTable> {
  $$PodcastsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feedUrl =>
      $composableBuilder(column: $table.feedUrl, builder: (column) => column);

  GeneratedColumn<bool> get isPrivate =>
      $composableBuilder(column: $table.isPrivate, builder: (column) => column);

  GeneratedColumn<String> get homepage =>
      $composableBuilder(column: $table.homepage, builder: (column) => column);

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<String> get license =>
      $composableBuilder(column: $table.license, builder: (column) => column);

  GeneratedColumn<String> get licenseUrl => $composableBuilder(
    column: $table.licenseUrl,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get autoDownload => $composableBuilder(
    column: $table.autoDownload,
    builder: (column) => column,
  );

  GeneratedColumn<String> get etag =>
      $composableBuilder(column: $table.etag, builder: (column) => column);

  GeneratedColumn<String> get lastModified => $composableBuilder(
    column: $table.lastModified,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastRefreshedAtMs => $composableBuilder(
    column: $table.lastRefreshedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get addedAtMs =>
      $composableBuilder(column: $table.addedAtMs, builder: (column) => column);

  Expression<T> podcastEpisodesRefs<T extends Object>(
    Expression<T> Function($$PodcastEpisodesTableAnnotationComposer a) f,
  ) {
    final $$PodcastEpisodesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.podcastEpisodes,
      getReferencedColumn: (t) => t.podcastId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PodcastEpisodesTableAnnotationComposer(
            $db: $db,
            $table: $db.podcastEpisodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PodcastsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PodcastsTable,
          Podcast,
          $$PodcastsTableFilterComposer,
          $$PodcastsTableOrderingComposer,
          $$PodcastsTableAnnotationComposer,
          $$PodcastsTableCreateCompanionBuilder,
          $$PodcastsTableUpdateCompanionBuilder,
          (Podcast, $$PodcastsTableReferences),
          Podcast,
          PrefetchHooks Function({bool podcastEpisodesRefs})
        > {
  $$PodcastsTableTableManager(_$AppDatabase db, $PodcastsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PodcastsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PodcastsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PodcastsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> author = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> feedUrl = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<String> homepage = const Value.absent(),
                Value<String> imageUrl = const Value.absent(),
                Value<String> license = const Value.absent(),
                Value<String> licenseUrl = const Value.absent(),
                Value<bool> autoDownload = const Value.absent(),
                Value<String> etag = const Value.absent(),
                Value<String> lastModified = const Value.absent(),
                Value<int?> lastRefreshedAtMs = const Value.absent(),
                Value<int> addedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PodcastsCompanion(
                id: id,
                title: title,
                author: author,
                description: description,
                feedUrl: feedUrl,
                isPrivate: isPrivate,
                homepage: homepage,
                imageUrl: imageUrl,
                license: license,
                licenseUrl: licenseUrl,
                autoDownload: autoDownload,
                etag: etag,
                lastModified: lastModified,
                lastRefreshedAtMs: lastRefreshedAtMs,
                addedAtMs: addedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String> author = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> feedUrl = const Value.absent(),
                Value<bool> isPrivate = const Value.absent(),
                Value<String> homepage = const Value.absent(),
                Value<String> imageUrl = const Value.absent(),
                Value<String> license = const Value.absent(),
                Value<String> licenseUrl = const Value.absent(),
                Value<bool> autoDownload = const Value.absent(),
                Value<String> etag = const Value.absent(),
                Value<String> lastModified = const Value.absent(),
                Value<int?> lastRefreshedAtMs = const Value.absent(),
                required int addedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => PodcastsCompanion.insert(
                id: id,
                title: title,
                author: author,
                description: description,
                feedUrl: feedUrl,
                isPrivate: isPrivate,
                homepage: homepage,
                imageUrl: imageUrl,
                license: license,
                licenseUrl: licenseUrl,
                autoDownload: autoDownload,
                etag: etag,
                lastModified: lastModified,
                lastRefreshedAtMs: lastRefreshedAtMs,
                addedAtMs: addedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PodcastsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({podcastEpisodesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (podcastEpisodesRefs) db.podcastEpisodes,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (podcastEpisodesRefs)
                    await $_getPrefetchedData<
                      Podcast,
                      $PodcastsTable,
                      PodcastEpisode
                    >(
                      currentTable: table,
                      referencedTable: $$PodcastsTableReferences
                          ._podcastEpisodesRefsTable(db),
                      managerFromTypedResult: (p0) => $$PodcastsTableReferences(
                        db,
                        table,
                        p0,
                      ).podcastEpisodesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.podcastId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PodcastsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PodcastsTable,
      Podcast,
      $$PodcastsTableFilterComposer,
      $$PodcastsTableOrderingComposer,
      $$PodcastsTableAnnotationComposer,
      $$PodcastsTableCreateCompanionBuilder,
      $$PodcastsTableUpdateCompanionBuilder,
      (Podcast, $$PodcastsTableReferences),
      Podcast,
      PrefetchHooks Function({bool podcastEpisodesRefs})
    >;
typedef $$PodcastEpisodesTableCreateCompanionBuilder =
    PodcastEpisodesCompanion Function({
      required String id,
      required String podcastId,
      required String episodeKey,
      required String title,
      Value<String> enclosureUrl,
      Value<String> mimeType,
      Value<int?> lengthBytes,
      Value<int?> publishedAtMs,
      Value<int?> durationMs,
      Value<String> description,
      required int feedOrder,
      Value<String?> bookId,
      required int firstSeenAtMs,
      Value<String> chaptersUrl,
      Value<String> transcriptUrl,
      Value<String> transcriptType,
      Value<String> transcriptLanguage,
      Value<int> rowid,
    });
typedef $$PodcastEpisodesTableUpdateCompanionBuilder =
    PodcastEpisodesCompanion Function({
      Value<String> id,
      Value<String> podcastId,
      Value<String> episodeKey,
      Value<String> title,
      Value<String> enclosureUrl,
      Value<String> mimeType,
      Value<int?> lengthBytes,
      Value<int?> publishedAtMs,
      Value<int?> durationMs,
      Value<String> description,
      Value<int> feedOrder,
      Value<String?> bookId,
      Value<int> firstSeenAtMs,
      Value<String> chaptersUrl,
      Value<String> transcriptUrl,
      Value<String> transcriptType,
      Value<String> transcriptLanguage,
      Value<int> rowid,
    });

final class $$PodcastEpisodesTableReferences
    extends
        BaseReferences<_$AppDatabase, $PodcastEpisodesTable, PodcastEpisode> {
  $$PodcastEpisodesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PodcastsTable _podcastIdTable(_$AppDatabase db) =>
      db.podcasts.createAlias(
        $_aliasNameGenerator(db.podcastEpisodes.podcastId, db.podcasts.id),
      );

  $$PodcastsTableProcessedTableManager get podcastId {
    final $_column = $_itemColumn<String>('podcast_id')!;

    final manager = $$PodcastsTableTableManager(
      $_db,
      $_db.podcasts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_podcastIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.podcastEpisodes.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager? get bookId {
    final $_column = $_itemColumn<String>('book_id');
    if ($_column == null) return null;
    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PodcastEpisodesTableFilterComposer
    extends Composer<_$AppDatabase, $PodcastEpisodesTable> {
  $$PodcastEpisodesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get enclosureUrl => $composableBuilder(
    column: $table.enclosureUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lengthBytes => $composableBuilder(
    column: $table.lengthBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get publishedAtMs => $composableBuilder(
    column: $table.publishedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get feedOrder => $composableBuilder(
    column: $table.feedOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get firstSeenAtMs => $composableBuilder(
    column: $table.firstSeenAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chaptersUrl => $composableBuilder(
    column: $table.chaptersUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transcriptUrl => $composableBuilder(
    column: $table.transcriptUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transcriptType => $composableBuilder(
    column: $table.transcriptType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transcriptLanguage => $composableBuilder(
    column: $table.transcriptLanguage,
    builder: (column) => ColumnFilters(column),
  );

  $$PodcastsTableFilterComposer get podcastId {
    final $$PodcastsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.podcastId,
      referencedTable: $db.podcasts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PodcastsTableFilterComposer(
            $db: $db,
            $table: $db.podcasts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PodcastEpisodesTableOrderingComposer
    extends Composer<_$AppDatabase, $PodcastEpisodesTable> {
  $$PodcastEpisodesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get enclosureUrl => $composableBuilder(
    column: $table.enclosureUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lengthBytes => $composableBuilder(
    column: $table.lengthBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get publishedAtMs => $composableBuilder(
    column: $table.publishedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get feedOrder => $composableBuilder(
    column: $table.feedOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get firstSeenAtMs => $composableBuilder(
    column: $table.firstSeenAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chaptersUrl => $composableBuilder(
    column: $table.chaptersUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transcriptUrl => $composableBuilder(
    column: $table.transcriptUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transcriptType => $composableBuilder(
    column: $table.transcriptType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transcriptLanguage => $composableBuilder(
    column: $table.transcriptLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  $$PodcastsTableOrderingComposer get podcastId {
    final $$PodcastsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.podcastId,
      referencedTable: $db.podcasts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PodcastsTableOrderingComposer(
            $db: $db,
            $table: $db.podcasts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PodcastEpisodesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PodcastEpisodesTable> {
  $$PodcastEpisodesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get enclosureUrl => $composableBuilder(
    column: $table.enclosureUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get lengthBytes => $composableBuilder(
    column: $table.lengthBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get publishedAtMs => $composableBuilder(
    column: $table.publishedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get feedOrder =>
      $composableBuilder(column: $table.feedOrder, builder: (column) => column);

  GeneratedColumn<int> get firstSeenAtMs => $composableBuilder(
    column: $table.firstSeenAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chaptersUrl => $composableBuilder(
    column: $table.chaptersUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transcriptUrl => $composableBuilder(
    column: $table.transcriptUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transcriptType => $composableBuilder(
    column: $table.transcriptType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transcriptLanguage => $composableBuilder(
    column: $table.transcriptLanguage,
    builder: (column) => column,
  );

  $$PodcastsTableAnnotationComposer get podcastId {
    final $$PodcastsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.podcastId,
      referencedTable: $db.podcasts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PodcastsTableAnnotationComposer(
            $db: $db,
            $table: $db.podcasts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PodcastEpisodesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PodcastEpisodesTable,
          PodcastEpisode,
          $$PodcastEpisodesTableFilterComposer,
          $$PodcastEpisodesTableOrderingComposer,
          $$PodcastEpisodesTableAnnotationComposer,
          $$PodcastEpisodesTableCreateCompanionBuilder,
          $$PodcastEpisodesTableUpdateCompanionBuilder,
          (PodcastEpisode, $$PodcastEpisodesTableReferences),
          PodcastEpisode,
          PrefetchHooks Function({bool podcastId, bool bookId})
        > {
  $$PodcastEpisodesTableTableManager(
    _$AppDatabase db,
    $PodcastEpisodesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PodcastEpisodesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PodcastEpisodesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PodcastEpisodesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> podcastId = const Value.absent(),
                Value<String> episodeKey = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> enclosureUrl = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<int?> lengthBytes = const Value.absent(),
                Value<int?> publishedAtMs = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int> feedOrder = const Value.absent(),
                Value<String?> bookId = const Value.absent(),
                Value<int> firstSeenAtMs = const Value.absent(),
                Value<String> chaptersUrl = const Value.absent(),
                Value<String> transcriptUrl = const Value.absent(),
                Value<String> transcriptType = const Value.absent(),
                Value<String> transcriptLanguage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PodcastEpisodesCompanion(
                id: id,
                podcastId: podcastId,
                episodeKey: episodeKey,
                title: title,
                enclosureUrl: enclosureUrl,
                mimeType: mimeType,
                lengthBytes: lengthBytes,
                publishedAtMs: publishedAtMs,
                durationMs: durationMs,
                description: description,
                feedOrder: feedOrder,
                bookId: bookId,
                firstSeenAtMs: firstSeenAtMs,
                chaptersUrl: chaptersUrl,
                transcriptUrl: transcriptUrl,
                transcriptType: transcriptType,
                transcriptLanguage: transcriptLanguage,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String podcastId,
                required String episodeKey,
                required String title,
                Value<String> enclosureUrl = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<int?> lengthBytes = const Value.absent(),
                Value<int?> publishedAtMs = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String> description = const Value.absent(),
                required int feedOrder,
                Value<String?> bookId = const Value.absent(),
                required int firstSeenAtMs,
                Value<String> chaptersUrl = const Value.absent(),
                Value<String> transcriptUrl = const Value.absent(),
                Value<String> transcriptType = const Value.absent(),
                Value<String> transcriptLanguage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PodcastEpisodesCompanion.insert(
                id: id,
                podcastId: podcastId,
                episodeKey: episodeKey,
                title: title,
                enclosureUrl: enclosureUrl,
                mimeType: mimeType,
                lengthBytes: lengthBytes,
                publishedAtMs: publishedAtMs,
                durationMs: durationMs,
                description: description,
                feedOrder: feedOrder,
                bookId: bookId,
                firstSeenAtMs: firstSeenAtMs,
                chaptersUrl: chaptersUrl,
                transcriptUrl: transcriptUrl,
                transcriptType: transcriptType,
                transcriptLanguage: transcriptLanguage,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PodcastEpisodesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({podcastId = false, bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (podcastId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.podcastId,
                                referencedTable:
                                    $$PodcastEpisodesTableReferences
                                        ._podcastIdTable(db),
                                referencedColumn:
                                    $$PodcastEpisodesTableReferences
                                        ._podcastIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable:
                                    $$PodcastEpisodesTableReferences
                                        ._bookIdTable(db),
                                referencedColumn:
                                    $$PodcastEpisodesTableReferences
                                        ._bookIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PodcastEpisodesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PodcastEpisodesTable,
      PodcastEpisode,
      $$PodcastEpisodesTableFilterComposer,
      $$PodcastEpisodesTableOrderingComposer,
      $$PodcastEpisodesTableAnnotationComposer,
      $$PodcastEpisodesTableCreateCompanionBuilder,
      $$PodcastEpisodesTableUpdateCompanionBuilder,
      (PodcastEpisode, $$PodcastEpisodesTableReferences),
      PodcastEpisode,
      PrefetchHooks Function({bool podcastId, bool bookId})
    >;
typedef $$CatalogImportsTableCreateCompanionBuilder =
    CatalogImportsCompanion Function({
      required String source,
      required String sourceId,
      required String bookId,
      Value<String> catalogUrl,
      Value<String> creditsJson,
      required int importedAtMs,
      Value<int> rowid,
    });
typedef $$CatalogImportsTableUpdateCompanionBuilder =
    CatalogImportsCompanion Function({
      Value<String> source,
      Value<String> sourceId,
      Value<String> bookId,
      Value<String> catalogUrl,
      Value<String> creditsJson,
      Value<int> importedAtMs,
      Value<int> rowid,
    });

final class $$CatalogImportsTableReferences
    extends BaseReferences<_$AppDatabase, $CatalogImportsTable, CatalogImport> {
  $$CatalogImportsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.catalogImports.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CatalogImportsTableFilterComposer
    extends Composer<_$AppDatabase, $CatalogImportsTable> {
  $$CatalogImportsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get catalogUrl => $composableBuilder(
    column: $table.catalogUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creditsJson => $composableBuilder(
    column: $table.creditsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get importedAtMs => $composableBuilder(
    column: $table.importedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CatalogImportsTableOrderingComposer
    extends Composer<_$AppDatabase, $CatalogImportsTable> {
  $$CatalogImportsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get catalogUrl => $composableBuilder(
    column: $table.catalogUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creditsJson => $composableBuilder(
    column: $table.creditsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get importedAtMs => $composableBuilder(
    column: $table.importedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CatalogImportsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CatalogImportsTable> {
  $$CatalogImportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get catalogUrl => $composableBuilder(
    column: $table.catalogUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get creditsJson => $composableBuilder(
    column: $table.creditsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get importedAtMs => $composableBuilder(
    column: $table.importedAtMs,
    builder: (column) => column,
  );

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CatalogImportsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CatalogImportsTable,
          CatalogImport,
          $$CatalogImportsTableFilterComposer,
          $$CatalogImportsTableOrderingComposer,
          $$CatalogImportsTableAnnotationComposer,
          $$CatalogImportsTableCreateCompanionBuilder,
          $$CatalogImportsTableUpdateCompanionBuilder,
          (CatalogImport, $$CatalogImportsTableReferences),
          CatalogImport,
          PrefetchHooks Function({bool bookId})
        > {
  $$CatalogImportsTableTableManager(
    _$AppDatabase db,
    $CatalogImportsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CatalogImportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CatalogImportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CatalogImportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> source = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> catalogUrl = const Value.absent(),
                Value<String> creditsJson = const Value.absent(),
                Value<int> importedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CatalogImportsCompanion(
                source: source,
                sourceId: sourceId,
                bookId: bookId,
                catalogUrl: catalogUrl,
                creditsJson: creditsJson,
                importedAtMs: importedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String source,
                required String sourceId,
                required String bookId,
                Value<String> catalogUrl = const Value.absent(),
                Value<String> creditsJson = const Value.absent(),
                required int importedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => CatalogImportsCompanion.insert(
                source: source,
                sourceId: sourceId,
                bookId: bookId,
                catalogUrl: catalogUrl,
                creditsJson: creditsJson,
                importedAtMs: importedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CatalogImportsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable: $$CatalogImportsTableReferences
                                    ._bookIdTable(db),
                                referencedColumn:
                                    $$CatalogImportsTableReferences
                                        ._bookIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CatalogImportsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CatalogImportsTable,
      CatalogImport,
      $$CatalogImportsTableFilterComposer,
      $$CatalogImportsTableOrderingComposer,
      $$CatalogImportsTableAnnotationComposer,
      $$CatalogImportsTableCreateCompanionBuilder,
      $$CatalogImportsTableUpdateCompanionBuilder,
      (CatalogImport, $$CatalogImportsTableReferences),
      CatalogImport,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$TranscriptsTableCreateCompanionBuilder =
    TranscriptsCompanion Function({
      required String bookId,
      Value<String> language,
      Value<String> sourceUrl,
      required String cuesJson,
      Value<int> rowid,
    });
typedef $$TranscriptsTableUpdateCompanionBuilder =
    TranscriptsCompanion Function({
      Value<String> bookId,
      Value<String> language,
      Value<String> sourceUrl,
      Value<String> cuesJson,
      Value<int> rowid,
    });

final class $$TranscriptsTableReferences
    extends BaseReferences<_$AppDatabase, $TranscriptsTable, Transcript> {
  $$TranscriptsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) => db.books.createAlias(
    $_aliasNameGenerator(db.transcripts.bookId, db.books.id),
  );

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TranscriptsTableFilterComposer
    extends Composer<_$AppDatabase, $TranscriptsTable> {
  $$TranscriptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceUrl => $composableBuilder(
    column: $table.sourceUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cuesJson => $composableBuilder(
    column: $table.cuesJson,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TranscriptsTableOrderingComposer
    extends Composer<_$AppDatabase, $TranscriptsTable> {
  $$TranscriptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceUrl => $composableBuilder(
    column: $table.sourceUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cuesJson => $composableBuilder(
    column: $table.cuesJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TranscriptsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TranscriptsTable> {
  $$TranscriptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get sourceUrl =>
      $composableBuilder(column: $table.sourceUrl, builder: (column) => column);

  GeneratedColumn<String> get cuesJson =>
      $composableBuilder(column: $table.cuesJson, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TranscriptsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TranscriptsTable,
          Transcript,
          $$TranscriptsTableFilterComposer,
          $$TranscriptsTableOrderingComposer,
          $$TranscriptsTableAnnotationComposer,
          $$TranscriptsTableCreateCompanionBuilder,
          $$TranscriptsTableUpdateCompanionBuilder,
          (Transcript, $$TranscriptsTableReferences),
          Transcript,
          PrefetchHooks Function({bool bookId})
        > {
  $$TranscriptsTableTableManager(_$AppDatabase db, $TranscriptsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TranscriptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TranscriptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TranscriptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bookId = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> sourceUrl = const Value.absent(),
                Value<String> cuesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TranscriptsCompanion(
                bookId: bookId,
                language: language,
                sourceUrl: sourceUrl,
                cuesJson: cuesJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bookId,
                Value<String> language = const Value.absent(),
                Value<String> sourceUrl = const Value.absent(),
                required String cuesJson,
                Value<int> rowid = const Value.absent(),
              }) => TranscriptsCompanion.insert(
                bookId: bookId,
                language: language,
                sourceUrl: sourceUrl,
                cuesJson: cuesJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TranscriptsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.bookId,
                                referencedTable: $$TranscriptsTableReferences
                                    ._bookIdTable(db),
                                referencedColumn: $$TranscriptsTableReferences
                                    ._bookIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TranscriptsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TranscriptsTable,
      Transcript,
      $$TranscriptsTableFilterComposer,
      $$TranscriptsTableOrderingComposer,
      $$TranscriptsTableAnnotationComposer,
      $$TranscriptsTableCreateCompanionBuilder,
      $$TranscriptsTableUpdateCompanionBuilder,
      (Transcript, $$TranscriptsTableReferences),
      Transcript,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$ExternalShortcutsTableCreateCompanionBuilder =
    ExternalShortcutsCompanion Function({
      required String id,
      required String title,
      required String url,
      required int addedAtMs,
      Value<int> rowid,
    });
typedef $$ExternalShortcutsTableUpdateCompanionBuilder =
    ExternalShortcutsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> url,
      Value<int> addedAtMs,
      Value<int> rowid,
    });

class $$ExternalShortcutsTableFilterComposer
    extends Composer<_$AppDatabase, $ExternalShortcutsTable> {
  $$ExternalShortcutsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ExternalShortcutsTableOrderingComposer
    extends Composer<_$AppDatabase, $ExternalShortcutsTable> {
  $$ExternalShortcutsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAtMs => $composableBuilder(
    column: $table.addedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ExternalShortcutsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExternalShortcutsTable> {
  $$ExternalShortcutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<int> get addedAtMs =>
      $composableBuilder(column: $table.addedAtMs, builder: (column) => column);
}

class $$ExternalShortcutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExternalShortcutsTable,
          ExternalShortcut,
          $$ExternalShortcutsTableFilterComposer,
          $$ExternalShortcutsTableOrderingComposer,
          $$ExternalShortcutsTableAnnotationComposer,
          $$ExternalShortcutsTableCreateCompanionBuilder,
          $$ExternalShortcutsTableUpdateCompanionBuilder,
          (
            ExternalShortcut,
            BaseReferences<
              _$AppDatabase,
              $ExternalShortcutsTable,
              ExternalShortcut
            >,
          ),
          ExternalShortcut,
          PrefetchHooks Function()
        > {
  $$ExternalShortcutsTableTableManager(
    _$AppDatabase db,
    $ExternalShortcutsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExternalShortcutsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExternalShortcutsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExternalShortcutsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<int> addedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExternalShortcutsCompanion(
                id: id,
                title: title,
                url: url,
                addedAtMs: addedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String url,
                required int addedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => ExternalShortcutsCompanion.insert(
                id: id,
                title: title,
                url: url,
                addedAtMs: addedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ExternalShortcutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExternalShortcutsTable,
      ExternalShortcut,
      $$ExternalShortcutsTableFilterComposer,
      $$ExternalShortcutsTableOrderingComposer,
      $$ExternalShortcutsTableAnnotationComposer,
      $$ExternalShortcutsTableCreateCompanionBuilder,
      $$ExternalShortcutsTableUpdateCompanionBuilder,
      (
        ExternalShortcut,
        BaseReferences<
          _$AppDatabase,
          $ExternalShortcutsTable,
          ExternalShortcut
        >,
      ),
      ExternalShortcut,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db, _db.books);
  $$BookTracksTableTableManager get bookTracks =>
      $$BookTracksTableTableManager(_db, _db.bookTracks);
  $$ChaptersTableTableManager get chapters =>
      $$ChaptersTableTableManager(_db, _db.chapters);
  $$BookmarksTableTableManager get bookmarks =>
      $$BookmarksTableTableManager(_db, _db.bookmarks);
  $$ListeningHistoryTableTableManager get listeningHistory =>
      $$ListeningHistoryTableTableManager(_db, _db.listeningHistory);
  $$PlayedPassagesTableTableManager get playedPassages =>
      $$PlayedPassagesTableTableManager(_db, _db.playedPassages);
  $$PlaybackCoverageTableTableManager get playbackCoverage =>
      $$PlaybackCoverageTableTableManager(_db, _db.playbackCoverage);
  $$ListeningJournalTableTableManager get listeningJournal =>
      $$ListeningJournalTableTableManager(_db, _db.listeningJournal);
  $$PlaybackQueueTableTableManager get playbackQueue =>
      $$PlaybackQueueTableTableManager(_db, _db.playbackQueue);
  $$RemoteLinksTableTableManager get remoteLinks =>
      $$RemoteLinksTableTableManager(_db, _db.remoteLinks);
  $$RadioStationsTableTableManager get radioStations =>
      $$RadioStationsTableTableManager(_db, _db.radioStations);
  $$PodcastsTableTableManager get podcasts =>
      $$PodcastsTableTableManager(_db, _db.podcasts);
  $$PodcastEpisodesTableTableManager get podcastEpisodes =>
      $$PodcastEpisodesTableTableManager(_db, _db.podcastEpisodes);
  $$CatalogImportsTableTableManager get catalogImports =>
      $$CatalogImportsTableTableManager(_db, _db.catalogImports);
  $$TranscriptsTableTableManager get transcripts =>
      $$TranscriptsTableTableManager(_db, _db.transcripts);
  $$ExternalShortcutsTableTableManager get externalShortcuts =>
      $$ExternalShortcutsTableTableManager(_db, _db.externalShortcuts);
}
