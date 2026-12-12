// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SessionsTable extends Sessions
    with TableInfo<$SessionsTable, SessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, startedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class SessionRow extends DataClass implements Insertable<SessionRow> {
  final String id;
  final DateTime startedAt;
  const SessionRow({required this.id, required this.startedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['started_at'] = Variable<DateTime>(startedAt);
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(id: Value(id), startedAt: Value(startedAt));
  }

  factory SessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionRow(
      id: serializer.fromJson<String>(json['id']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'startedAt': serializer.toJson<DateTime>(startedAt),
    };
  }

  SessionRow copyWith({String? id, DateTime? startedAt}) =>
      SessionRow(id: id ?? this.id, startedAt: startedAt ?? this.startedAt);
  SessionRow copyWithCompanion(SessionsCompanion data) {
    return SessionRow(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionRow(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, startedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionRow &&
          other.id == this.id &&
          other.startedAt == this.startedAt);
}

class SessionsCompanion extends UpdateCompanion<SessionRow> {
  final Value<String> id;
  final Value<DateTime> startedAt;
  final Value<int> rowid;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionsCompanion.insert({
    required String id,
    required DateTime startedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       startedAt = Value(startedAt);
  static Insertable<SessionRow> custom({
    Expression<String>? id,
    Expression<DateTime>? startedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? startedAt,
    Value<int>? rowid,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SetEventsTable extends SetEvents
    with TableInfo<$SetEventsTable, SetEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SetEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id)',
    ),
  );
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta(
    'exerciseId',
  );
  @override
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _loadKgMeta = const VerificationMeta('loadKg');
  @override
  late final GeneratedColumn<double> loadKg = GeneratedColumn<double>(
    'load_kg',
    aliasedName,
    false,
    check: () => ComparableExpr(loadKg).isBiggerOrEqualValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
    'reps',
    aliasedName,
    false,
    check: () => ComparableExpr(reps).isBiggerOrEqualValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rirMeta = const VerificationMeta('rir');
  @override
  late final GeneratedColumn<int> rir = GeneratedColumn<int>(
    'rir',
    aliasedName,
    true,
    check: () => ComparableExpr(rir).isBetweenValues(0, 10),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isWarmupMeta = const VerificationMeta(
    'isWarmup',
  );
  @override
  late final GeneratedColumn<bool> isWarmup = GeneratedColumn<bool>(
    'is_warmup',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_warmup" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _performedAtMeta = const VerificationMeta(
    'performedAt',
  );
  @override
  late final GeneratedColumn<DateTime> performedAt = GeneratedColumn<DateTime>(
    'performed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _supersedesMeta = const VerificationMeta(
    'supersedes',
  );
  @override
  late final GeneratedColumn<String> supersedes = GeneratedColumn<String>(
    'supersedes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES set_events (id)',
    ),
  );
  static const VerificationMeta _isDeletionMeta = const VerificationMeta(
    'isDeletion',
  );
  @override
  late final GeneratedColumn<bool> isDeletion = GeneratedColumn<bool>(
    'is_deletion',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deletion" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    exerciseId,
    loadKg,
    reps,
    rir,
    isWarmup,
    performedAt,
    recordedAt,
    supersedes,
    isDeletion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'set_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<SetEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('exercise_id')) {
      context.handle(
        _exerciseIdMeta,
        exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_exerciseIdMeta);
    }
    if (data.containsKey('load_kg')) {
      context.handle(
        _loadKgMeta,
        loadKg.isAcceptableOrUnknown(data['load_kg']!, _loadKgMeta),
      );
    } else if (isInserting) {
      context.missing(_loadKgMeta);
    }
    if (data.containsKey('reps')) {
      context.handle(
        _repsMeta,
        reps.isAcceptableOrUnknown(data['reps']!, _repsMeta),
      );
    } else if (isInserting) {
      context.missing(_repsMeta);
    }
    if (data.containsKey('rir')) {
      context.handle(
        _rirMeta,
        rir.isAcceptableOrUnknown(data['rir']!, _rirMeta),
      );
    }
    if (data.containsKey('is_warmup')) {
      context.handle(
        _isWarmupMeta,
        isWarmup.isAcceptableOrUnknown(data['is_warmup']!, _isWarmupMeta),
      );
    }
    if (data.containsKey('performed_at')) {
      context.handle(
        _performedAtMeta,
        performedAt.isAcceptableOrUnknown(
          data['performed_at']!,
          _performedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_performedAtMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('supersedes')) {
      context.handle(
        _supersedesMeta,
        supersedes.isAcceptableOrUnknown(data['supersedes']!, _supersedesMeta),
      );
    }
    if (data.containsKey('is_deletion')) {
      context.handle(
        _isDeletionMeta,
        isDeletion.isAcceptableOrUnknown(data['is_deletion']!, _isDeletionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SetEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SetEventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      exerciseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_id'],
      )!,
      loadKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}load_kg'],
      )!,
      reps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reps'],
      )!,
      rir: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rir'],
      ),
      isWarmup: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_warmup'],
      )!,
      performedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}performed_at'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at'],
      )!,
      supersedes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supersedes'],
      ),
      isDeletion: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deletion'],
      )!,
    );
  }

  @override
  $SetEventsTable createAlias(String alias) {
    return $SetEventsTable(attachedDatabase, alias);
  }
}

class SetEventRow extends DataClass implements Insertable<SetEventRow> {
  final String id;
  final String sessionId;
  final String exerciseId;
  final double loadKg;
  final int reps;
  final int? rir;
  final bool isWarmup;

  /// Cuándo hiciste la serie.
  final DateTime performedAt;

  /// Cuándo se escribió este evento (difiere en correcciones).
  final DateTime recordedAt;

  /// Único: una versión solo puede ser reemplazada una vez. Dos correcciones
  /// simultáneas de la misma versión son un conflicto explícito, no una
  /// sobrescritura silenciosa.
  final String? supersedes;
  final bool isDeletion;
  const SetEventRow({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.loadKg,
    required this.reps,
    this.rir,
    required this.isWarmup,
    required this.performedAt,
    required this.recordedAt,
    this.supersedes,
    required this.isDeletion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['exercise_id'] = Variable<String>(exerciseId);
    map['load_kg'] = Variable<double>(loadKg);
    map['reps'] = Variable<int>(reps);
    if (!nullToAbsent || rir != null) {
      map['rir'] = Variable<int>(rir);
    }
    map['is_warmup'] = Variable<bool>(isWarmup);
    map['performed_at'] = Variable<DateTime>(performedAt);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    if (!nullToAbsent || supersedes != null) {
      map['supersedes'] = Variable<String>(supersedes);
    }
    map['is_deletion'] = Variable<bool>(isDeletion);
    return map;
  }

  SetEventsCompanion toCompanion(bool nullToAbsent) {
    return SetEventsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      exerciseId: Value(exerciseId),
      loadKg: Value(loadKg),
      reps: Value(reps),
      rir: rir == null && nullToAbsent ? const Value.absent() : Value(rir),
      isWarmup: Value(isWarmup),
      performedAt: Value(performedAt),
      recordedAt: Value(recordedAt),
      supersedes: supersedes == null && nullToAbsent
          ? const Value.absent()
          : Value(supersedes),
      isDeletion: Value(isDeletion),
    );
  }

  factory SetEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SetEventRow(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      exerciseId: serializer.fromJson<String>(json['exerciseId']),
      loadKg: serializer.fromJson<double>(json['loadKg']),
      reps: serializer.fromJson<int>(json['reps']),
      rir: serializer.fromJson<int?>(json['rir']),
      isWarmup: serializer.fromJson<bool>(json['isWarmup']),
      performedAt: serializer.fromJson<DateTime>(json['performedAt']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
      supersedes: serializer.fromJson<String?>(json['supersedes']),
      isDeletion: serializer.fromJson<bool>(json['isDeletion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'exerciseId': serializer.toJson<String>(exerciseId),
      'loadKg': serializer.toJson<double>(loadKg),
      'reps': serializer.toJson<int>(reps),
      'rir': serializer.toJson<int?>(rir),
      'isWarmup': serializer.toJson<bool>(isWarmup),
      'performedAt': serializer.toJson<DateTime>(performedAt),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
      'supersedes': serializer.toJson<String?>(supersedes),
      'isDeletion': serializer.toJson<bool>(isDeletion),
    };
  }

  SetEventRow copyWith({
    String? id,
    String? sessionId,
    String? exerciseId,
    double? loadKg,
    int? reps,
    Value<int?> rir = const Value.absent(),
    bool? isWarmup,
    DateTime? performedAt,
    DateTime? recordedAt,
    Value<String?> supersedes = const Value.absent(),
    bool? isDeletion,
  }) => SetEventRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    exerciseId: exerciseId ?? this.exerciseId,
    loadKg: loadKg ?? this.loadKg,
    reps: reps ?? this.reps,
    rir: rir.present ? rir.value : this.rir,
    isWarmup: isWarmup ?? this.isWarmup,
    performedAt: performedAt ?? this.performedAt,
    recordedAt: recordedAt ?? this.recordedAt,
    supersedes: supersedes.present ? supersedes.value : this.supersedes,
    isDeletion: isDeletion ?? this.isDeletion,
  );
  SetEventRow copyWithCompanion(SetEventsCompanion data) {
    return SetEventRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      exerciseId: data.exerciseId.present
          ? data.exerciseId.value
          : this.exerciseId,
      loadKg: data.loadKg.present ? data.loadKg.value : this.loadKg,
      reps: data.reps.present ? data.reps.value : this.reps,
      rir: data.rir.present ? data.rir.value : this.rir,
      isWarmup: data.isWarmup.present ? data.isWarmup.value : this.isWarmup,
      performedAt: data.performedAt.present
          ? data.performedAt.value
          : this.performedAt,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      supersedes: data.supersedes.present
          ? data.supersedes.value
          : this.supersedes,
      isDeletion: data.isDeletion.present
          ? data.isDeletion.value
          : this.isDeletion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SetEventRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('loadKg: $loadKg, ')
          ..write('reps: $reps, ')
          ..write('rir: $rir, ')
          ..write('isWarmup: $isWarmup, ')
          ..write('performedAt: $performedAt, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('supersedes: $supersedes, ')
          ..write('isDeletion: $isDeletion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    exerciseId,
    loadKg,
    reps,
    rir,
    isWarmup,
    performedAt,
    recordedAt,
    supersedes,
    isDeletion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SetEventRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.exerciseId == this.exerciseId &&
          other.loadKg == this.loadKg &&
          other.reps == this.reps &&
          other.rir == this.rir &&
          other.isWarmup == this.isWarmup &&
          other.performedAt == this.performedAt &&
          other.recordedAt == this.recordedAt &&
          other.supersedes == this.supersedes &&
          other.isDeletion == this.isDeletion);
}

class SetEventsCompanion extends UpdateCompanion<SetEventRow> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> exerciseId;
  final Value<double> loadKg;
  final Value<int> reps;
  final Value<int?> rir;
  final Value<bool> isWarmup;
  final Value<DateTime> performedAt;
  final Value<DateTime> recordedAt;
  final Value<String?> supersedes;
  final Value<bool> isDeletion;
  final Value<int> rowid;
  const SetEventsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.exerciseId = const Value.absent(),
    this.loadKg = const Value.absent(),
    this.reps = const Value.absent(),
    this.rir = const Value.absent(),
    this.isWarmup = const Value.absent(),
    this.performedAt = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.supersedes = const Value.absent(),
    this.isDeletion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SetEventsCompanion.insert({
    required String id,
    required String sessionId,
    required String exerciseId,
    required double loadKg,
    required int reps,
    this.rir = const Value.absent(),
    this.isWarmup = const Value.absent(),
    required DateTime performedAt,
    required DateTime recordedAt,
    this.supersedes = const Value.absent(),
    this.isDeletion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       exerciseId = Value(exerciseId),
       loadKg = Value(loadKg),
       reps = Value(reps),
       performedAt = Value(performedAt),
       recordedAt = Value(recordedAt);
  static Insertable<SetEventRow> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? exerciseId,
    Expression<double>? loadKg,
    Expression<int>? reps,
    Expression<int>? rir,
    Expression<bool>? isWarmup,
    Expression<DateTime>? performedAt,
    Expression<DateTime>? recordedAt,
    Expression<String>? supersedes,
    Expression<bool>? isDeletion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (loadKg != null) 'load_kg': loadKg,
      if (reps != null) 'reps': reps,
      if (rir != null) 'rir': rir,
      if (isWarmup != null) 'is_warmup': isWarmup,
      if (performedAt != null) 'performed_at': performedAt,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (supersedes != null) 'supersedes': supersedes,
      if (isDeletion != null) 'is_deletion': isDeletion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SetEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? exerciseId,
    Value<double>? loadKg,
    Value<int>? reps,
    Value<int?>? rir,
    Value<bool>? isWarmup,
    Value<DateTime>? performedAt,
    Value<DateTime>? recordedAt,
    Value<String?>? supersedes,
    Value<bool>? isDeletion,
    Value<int>? rowid,
  }) {
    return SetEventsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      exerciseId: exerciseId ?? this.exerciseId,
      loadKg: loadKg ?? this.loadKg,
      reps: reps ?? this.reps,
      rir: rir ?? this.rir,
      isWarmup: isWarmup ?? this.isWarmup,
      performedAt: performedAt ?? this.performedAt,
      recordedAt: recordedAt ?? this.recordedAt,
      supersedes: supersedes ?? this.supersedes,
      isDeletion: isDeletion ?? this.isDeletion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (loadKg.present) {
      map['load_kg'] = Variable<double>(loadKg.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (rir.present) {
      map['rir'] = Variable<int>(rir.value);
    }
    if (isWarmup.present) {
      map['is_warmup'] = Variable<bool>(isWarmup.value);
    }
    if (performedAt.present) {
      map['performed_at'] = Variable<DateTime>(performedAt.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (supersedes.present) {
      map['supersedes'] = Variable<String>(supersedes.value);
    }
    if (isDeletion.present) {
      map['is_deletion'] = Variable<bool>(isDeletion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SetEventsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('loadKg: $loadKg, ')
          ..write('reps: $reps, ')
          ..write('rir: $rir, ')
          ..write('isWarmup: $isWarmup, ')
          ..write('performedAt: $performedAt, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('supersedes: $supersedes, ')
          ..write('isDeletion: $isDeletion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WeightEntriesTable extends WeightEntries
    with TableInfo<$WeightEntriesTable, WeightRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeightEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _measuredAtMeta = const VerificationMeta(
    'measuredAt',
  );
  @override
  late final GeneratedColumn<DateTime> measuredAt = GeneratedColumn<DateTime>(
    'measured_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kgMeta = const VerificationMeta('kg');
  @override
  late final GeneratedColumn<double> kg = GeneratedColumn<double>(
    'kg',
    aliasedName,
    false,
    check: () =>
        ComparableExpr(kg).isBiggerThanValue(0) &
        ComparableExpr(kg).isSmallerOrEqualValue(400),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<WeightSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<WeightSource>($WeightEntriesTable.$convertersource);
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    measuredAt,
    kg,
    source,
    externalId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'weight_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<WeightRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('measured_at')) {
      context.handle(
        _measuredAtMeta,
        measuredAt.isAcceptableOrUnknown(data['measured_at']!, _measuredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_measuredAtMeta);
    }
    if (data.containsKey('kg')) {
      context.handle(_kgMeta, kg.isAcceptableOrUnknown(data['kg']!, _kgMeta));
    } else if (isInserting) {
      context.missing(_kgMeta);
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WeightRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeightRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      measuredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}measured_at'],
      )!,
      kg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}kg'],
      )!,
      source: $WeightEntriesTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
    );
  }

  @override
  $WeightEntriesTable createAlias(String alias) {
    return $WeightEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<WeightSource, String, String> $convertersource =
      const EnumNameConverter<WeightSource>(WeightSource.values);
}

class WeightRow extends DataClass implements Insertable<WeightRow> {
  final String id;
  final DateTime measuredAt;
  final double kg;
  final WeightSource source;

  /// Id del registro en Health Connect. Único: sincronizar dos veces no
  /// duplica pesajes (la operación es idempotente).
  final String? externalId;
  const WeightRow({
    required this.id,
    required this.measuredAt,
    required this.kg,
    required this.source,
    this.externalId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['measured_at'] = Variable<DateTime>(measuredAt);
    map['kg'] = Variable<double>(kg);
    {
      map['source'] = Variable<String>(
        $WeightEntriesTable.$convertersource.toSql(source),
      );
    }
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    return map;
  }

  WeightEntriesCompanion toCompanion(bool nullToAbsent) {
    return WeightEntriesCompanion(
      id: Value(id),
      measuredAt: Value(measuredAt),
      kg: Value(kg),
      source: Value(source),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
    );
  }

  factory WeightRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeightRow(
      id: serializer.fromJson<String>(json['id']),
      measuredAt: serializer.fromJson<DateTime>(json['measuredAt']),
      kg: serializer.fromJson<double>(json['kg']),
      source: $WeightEntriesTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      externalId: serializer.fromJson<String?>(json['externalId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'measuredAt': serializer.toJson<DateTime>(measuredAt),
      'kg': serializer.toJson<double>(kg),
      'source': serializer.toJson<String>(
        $WeightEntriesTable.$convertersource.toJson(source),
      ),
      'externalId': serializer.toJson<String?>(externalId),
    };
  }

  WeightRow copyWith({
    String? id,
    DateTime? measuredAt,
    double? kg,
    WeightSource? source,
    Value<String?> externalId = const Value.absent(),
  }) => WeightRow(
    id: id ?? this.id,
    measuredAt: measuredAt ?? this.measuredAt,
    kg: kg ?? this.kg,
    source: source ?? this.source,
    externalId: externalId.present ? externalId.value : this.externalId,
  );
  WeightRow copyWithCompanion(WeightEntriesCompanion data) {
    return WeightRow(
      id: data.id.present ? data.id.value : this.id,
      measuredAt: data.measuredAt.present
          ? data.measuredAt.value
          : this.measuredAt,
      kg: data.kg.present ? data.kg.value : this.kg,
      source: data.source.present ? data.source.value : this.source,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeightRow(')
          ..write('id: $id, ')
          ..write('measuredAt: $measuredAt, ')
          ..write('kg: $kg, ')
          ..write('source: $source, ')
          ..write('externalId: $externalId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, measuredAt, kg, source, externalId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeightRow &&
          other.id == this.id &&
          other.measuredAt == this.measuredAt &&
          other.kg == this.kg &&
          other.source == this.source &&
          other.externalId == this.externalId);
}

class WeightEntriesCompanion extends UpdateCompanion<WeightRow> {
  final Value<String> id;
  final Value<DateTime> measuredAt;
  final Value<double> kg;
  final Value<WeightSource> source;
  final Value<String?> externalId;
  final Value<int> rowid;
  const WeightEntriesCompanion({
    this.id = const Value.absent(),
    this.measuredAt = const Value.absent(),
    this.kg = const Value.absent(),
    this.source = const Value.absent(),
    this.externalId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WeightEntriesCompanion.insert({
    required String id,
    required DateTime measuredAt,
    required double kg,
    required WeightSource source,
    this.externalId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       measuredAt = Value(measuredAt),
       kg = Value(kg),
       source = Value(source);
  static Insertable<WeightRow> custom({
    Expression<String>? id,
    Expression<DateTime>? measuredAt,
    Expression<double>? kg,
    Expression<String>? source,
    Expression<String>? externalId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (measuredAt != null) 'measured_at': measuredAt,
      if (kg != null) 'kg': kg,
      if (source != null) 'source': source,
      if (externalId != null) 'external_id': externalId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WeightEntriesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? measuredAt,
    Value<double>? kg,
    Value<WeightSource>? source,
    Value<String?>? externalId,
    Value<int>? rowid,
  }) {
    return WeightEntriesCompanion(
      id: id ?? this.id,
      measuredAt: measuredAt ?? this.measuredAt,
      kg: kg ?? this.kg,
      source: source ?? this.source,
      externalId: externalId ?? this.externalId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (measuredAt.present) {
      map['measured_at'] = Variable<DateTime>(measuredAt.value);
    }
    if (kg.present) {
      map['kg'] = Variable<double>(kg.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $WeightEntriesTable.$convertersource.toSql(source.value),
      );
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeightEntriesCompanion(')
          ..write('id: $id, ')
          ..write('measuredAt: $measuredAt, ')
          ..write('kg: $kg, ')
          ..write('source: $source, ')
          ..write('externalId: $externalId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IntakeEntriesTable extends IntakeEntries
    with TableInfo<$IntakeEntriesTable, IntakeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IntakeEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eatenAtMeta = const VerificationMeta(
    'eatenAt',
  );
  @override
  late final GeneratedColumn<DateTime> eatenAt = GeneratedColumn<DateTime>(
    'eaten_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kcalMeta = const VerificationMeta('kcal');
  @override
  late final GeneratedColumn<double> kcal = GeneratedColumn<double>(
    'kcal',
    aliasedName,
    false,
    check: () => ComparableExpr(kcal).isBiggerOrEqualValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proteinGMeta = const VerificationMeta(
    'proteinG',
  );
  @override
  late final GeneratedColumn<double> proteinG = GeneratedColumn<double>(
    'protein_g',
    aliasedName,
    false,
    check: () => ComparableExpr(proteinG).isBiggerOrEqualValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, eatenAt, label, kcal, proteinG];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'intake_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<IntakeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('eaten_at')) {
      context.handle(
        _eatenAtMeta,
        eatenAt.isAcceptableOrUnknown(data['eaten_at']!, _eatenAtMeta),
      );
    } else if (isInserting) {
      context.missing(_eatenAtMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('kcal')) {
      context.handle(
        _kcalMeta,
        kcal.isAcceptableOrUnknown(data['kcal']!, _kcalMeta),
      );
    } else if (isInserting) {
      context.missing(_kcalMeta);
    }
    if (data.containsKey('protein_g')) {
      context.handle(
        _proteinGMeta,
        proteinG.isAcceptableOrUnknown(data['protein_g']!, _proteinGMeta),
      );
    } else if (isInserting) {
      context.missing(_proteinGMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IntakeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IntakeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      eatenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}eaten_at'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      kcal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}kcal'],
      )!,
      proteinG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein_g'],
      )!,
    );
  }

  @override
  $IntakeEntriesTable createAlias(String alias) {
    return $IntakeEntriesTable(attachedDatabase, alias);
  }
}

class IntakeRow extends DataClass implements Insertable<IntakeRow> {
  final String id;
  final DateTime eatenAt;
  final String label;
  final double kcal;
  final double proteinG;
  const IntakeRow({
    required this.id,
    required this.eatenAt,
    required this.label,
    required this.kcal,
    required this.proteinG,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['eaten_at'] = Variable<DateTime>(eatenAt);
    map['label'] = Variable<String>(label);
    map['kcal'] = Variable<double>(kcal);
    map['protein_g'] = Variable<double>(proteinG);
    return map;
  }

  IntakeEntriesCompanion toCompanion(bool nullToAbsent) {
    return IntakeEntriesCompanion(
      id: Value(id),
      eatenAt: Value(eatenAt),
      label: Value(label),
      kcal: Value(kcal),
      proteinG: Value(proteinG),
    );
  }

  factory IntakeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IntakeRow(
      id: serializer.fromJson<String>(json['id']),
      eatenAt: serializer.fromJson<DateTime>(json['eatenAt']),
      label: serializer.fromJson<String>(json['label']),
      kcal: serializer.fromJson<double>(json['kcal']),
      proteinG: serializer.fromJson<double>(json['proteinG']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'eatenAt': serializer.toJson<DateTime>(eatenAt),
      'label': serializer.toJson<String>(label),
      'kcal': serializer.toJson<double>(kcal),
      'proteinG': serializer.toJson<double>(proteinG),
    };
  }

  IntakeRow copyWith({
    String? id,
    DateTime? eatenAt,
    String? label,
    double? kcal,
    double? proteinG,
  }) => IntakeRow(
    id: id ?? this.id,
    eatenAt: eatenAt ?? this.eatenAt,
    label: label ?? this.label,
    kcal: kcal ?? this.kcal,
    proteinG: proteinG ?? this.proteinG,
  );
  IntakeRow copyWithCompanion(IntakeEntriesCompanion data) {
    return IntakeRow(
      id: data.id.present ? data.id.value : this.id,
      eatenAt: data.eatenAt.present ? data.eatenAt.value : this.eatenAt,
      label: data.label.present ? data.label.value : this.label,
      kcal: data.kcal.present ? data.kcal.value : this.kcal,
      proteinG: data.proteinG.present ? data.proteinG.value : this.proteinG,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IntakeRow(')
          ..write('id: $id, ')
          ..write('eatenAt: $eatenAt, ')
          ..write('label: $label, ')
          ..write('kcal: $kcal, ')
          ..write('proteinG: $proteinG')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, eatenAt, label, kcal, proteinG);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IntakeRow &&
          other.id == this.id &&
          other.eatenAt == this.eatenAt &&
          other.label == this.label &&
          other.kcal == this.kcal &&
          other.proteinG == this.proteinG);
}

class IntakeEntriesCompanion extends UpdateCompanion<IntakeRow> {
  final Value<String> id;
  final Value<DateTime> eatenAt;
  final Value<String> label;
  final Value<double> kcal;
  final Value<double> proteinG;
  final Value<int> rowid;
  const IntakeEntriesCompanion({
    this.id = const Value.absent(),
    this.eatenAt = const Value.absent(),
    this.label = const Value.absent(),
    this.kcal = const Value.absent(),
    this.proteinG = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IntakeEntriesCompanion.insert({
    required String id,
    required DateTime eatenAt,
    required String label,
    required double kcal,
    required double proteinG,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       eatenAt = Value(eatenAt),
       label = Value(label),
       kcal = Value(kcal),
       proteinG = Value(proteinG);
  static Insertable<IntakeRow> custom({
    Expression<String>? id,
    Expression<DateTime>? eatenAt,
    Expression<String>? label,
    Expression<double>? kcal,
    Expression<double>? proteinG,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eatenAt != null) 'eaten_at': eatenAt,
      if (label != null) 'label': label,
      if (kcal != null) 'kcal': kcal,
      if (proteinG != null) 'protein_g': proteinG,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IntakeEntriesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? eatenAt,
    Value<String>? label,
    Value<double>? kcal,
    Value<double>? proteinG,
    Value<int>? rowid,
  }) {
    return IntakeEntriesCompanion(
      id: id ?? this.id,
      eatenAt: eatenAt ?? this.eatenAt,
      label: label ?? this.label,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (eatenAt.present) {
      map['eaten_at'] = Variable<DateTime>(eatenAt.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (kcal.present) {
      map['kcal'] = Variable<double>(kcal.value);
    }
    if (proteinG.present) {
      map['protein_g'] = Variable<double>(proteinG.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IntakeEntriesCompanion(')
          ..write('id: $id, ')
          ..write('eatenAt: $eatenAt, ')
          ..write('label: $label, ')
          ..write('kcal: $kcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserProfileTable extends UserProfile
    with TableInfo<$UserProfileTable, ProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserProfileTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => id.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sexMeta = const VerificationMeta('sex');
  @override
  late final GeneratedColumn<String> sex = GeneratedColumn<String>(
    'sex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _birthYearMeta = const VerificationMeta(
    'birthYear',
  );
  @override
  late final GeneratedColumn<int> birthYear = GeneratedColumn<int>(
    'birth_year',
    aliasedName,
    false,
    check: () => ComparableExpr(birthYear).isBetweenValues(1900, 2100),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightCmMeta = const VerificationMeta(
    'heightCm',
  );
  @override
  late final GeneratedColumn<double> heightCm = GeneratedColumn<double>(
    'height_cm',
    aliasedName,
    false,
    check: () => ComparableExpr(heightCm).isBetweenValues(100, 250),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetGainPctMeta = const VerificationMeta(
    'targetGainPct',
  );
  @override
  late final GeneratedColumn<double> targetGainPct = GeneratedColumn<double>(
    'target_gain_pct',
    aliasedName,
    false,
    check: () => ComparableExpr(targetGainPct).isBetweenValues(-1, 1),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _equipmentMeta = const VerificationMeta(
    'equipment',
  );
  @override
  late final GeneratedColumn<String> equipment = GeneratedColumn<String>(
    'equipment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _handleKgMeta = const VerificationMeta(
    'handleKg',
  );
  @override
  late final GeneratedColumn<double> handleKg = GeneratedColumn<double>(
    'handle_kg',
    aliasedName,
    false,
    check: () => ComparableExpr(handleKg).isBiggerThanValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _platesJsonMeta = const VerificationMeta(
    'platesJson',
  );
  @override
  late final GeneratedColumn<String> platesJson = GeneratedColumn<String>(
    'plates_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gymEquipmentMeta = const VerificationMeta(
    'gymEquipment',
  );
  @override
  late final GeneratedColumn<String> gymEquipment = GeneratedColumn<String>(
    'gym_equipment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _locationMeta = const VerificationMeta(
    'location',
  );
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
    'location',
    aliasedName,
    false,
    check: () => location.isIn(['home', 'gym']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('home'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sex,
    birthYear,
    heightCm,
    targetGainPct,
    equipment,
    handleKg,
    platesJson,
    gymEquipment,
    location,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_profile';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sex')) {
      context.handle(
        _sexMeta,
        sex.isAcceptableOrUnknown(data['sex']!, _sexMeta),
      );
    } else if (isInserting) {
      context.missing(_sexMeta);
    }
    if (data.containsKey('birth_year')) {
      context.handle(
        _birthYearMeta,
        birthYear.isAcceptableOrUnknown(data['birth_year']!, _birthYearMeta),
      );
    } else if (isInserting) {
      context.missing(_birthYearMeta);
    }
    if (data.containsKey('height_cm')) {
      context.handle(
        _heightCmMeta,
        heightCm.isAcceptableOrUnknown(data['height_cm']!, _heightCmMeta),
      );
    } else if (isInserting) {
      context.missing(_heightCmMeta);
    }
    if (data.containsKey('target_gain_pct')) {
      context.handle(
        _targetGainPctMeta,
        targetGainPct.isAcceptableOrUnknown(
          data['target_gain_pct']!,
          _targetGainPctMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetGainPctMeta);
    }
    if (data.containsKey('equipment')) {
      context.handle(
        _equipmentMeta,
        equipment.isAcceptableOrUnknown(data['equipment']!, _equipmentMeta),
      );
    } else if (isInserting) {
      context.missing(_equipmentMeta);
    }
    if (data.containsKey('handle_kg')) {
      context.handle(
        _handleKgMeta,
        handleKg.isAcceptableOrUnknown(data['handle_kg']!, _handleKgMeta),
      );
    } else if (isInserting) {
      context.missing(_handleKgMeta);
    }
    if (data.containsKey('plates_json')) {
      context.handle(
        _platesJsonMeta,
        platesJson.isAcceptableOrUnknown(data['plates_json']!, _platesJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_platesJsonMeta);
    }
    if (data.containsKey('gym_equipment')) {
      context.handle(
        _gymEquipmentMeta,
        gymEquipment.isAcceptableOrUnknown(
          data['gym_equipment']!,
          _gymEquipmentMeta,
        ),
      );
    }
    if (data.containsKey('location')) {
      context.handle(
        _locationMeta,
        location.isAcceptableOrUnknown(data['location']!, _locationMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sex'],
      )!,
      birthYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}birth_year'],
      )!,
      heightCm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height_cm'],
      )!,
      targetGainPct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_gain_pct'],
      )!,
      equipment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equipment'],
      )!,
      handleKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}handle_kg'],
      )!,
      platesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plates_json'],
      )!,
      gymEquipment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gym_equipment'],
      )!,
      location: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location'],
      )!,
    );
  }

  @override
  $UserProfileTable createAlias(String alias) {
    return $UserProfileTable(attachedDatabase, alias);
  }
}

class ProfileRow extends DataClass implements Insertable<ProfileRow> {
  final int id;
  final String sex;
  final int birthYear;
  final double heightCm;

  /// Ritmo de ganancia objetivo, % del peso por semana.
  final double targetGainPct;

  /// Equipo disponible: nombres de `Equipment` separados por coma.
  final String equipment;
  final double handleKg;

  /// Discos como JSON: {"2.0": 4, "1.0": 8}.
  final String platesJson;

  /// Equipo del gimnasio (mismo formato que [equipment]). Vacío = sin gimnasio.
  final String gymEquipment;

  /// Dónde entrenas ahora: 'home' | 'gym'.
  final String location;
  const ProfileRow({
    required this.id,
    required this.sex,
    required this.birthYear,
    required this.heightCm,
    required this.targetGainPct,
    required this.equipment,
    required this.handleKg,
    required this.platesJson,
    required this.gymEquipment,
    required this.location,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sex'] = Variable<String>(sex);
    map['birth_year'] = Variable<int>(birthYear);
    map['height_cm'] = Variable<double>(heightCm);
    map['target_gain_pct'] = Variable<double>(targetGainPct);
    map['equipment'] = Variable<String>(equipment);
    map['handle_kg'] = Variable<double>(handleKg);
    map['plates_json'] = Variable<String>(platesJson);
    map['gym_equipment'] = Variable<String>(gymEquipment);
    map['location'] = Variable<String>(location);
    return map;
  }

  UserProfileCompanion toCompanion(bool nullToAbsent) {
    return UserProfileCompanion(
      id: Value(id),
      sex: Value(sex),
      birthYear: Value(birthYear),
      heightCm: Value(heightCm),
      targetGainPct: Value(targetGainPct),
      equipment: Value(equipment),
      handleKg: Value(handleKg),
      platesJson: Value(platesJson),
      gymEquipment: Value(gymEquipment),
      location: Value(location),
    );
  }

  factory ProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileRow(
      id: serializer.fromJson<int>(json['id']),
      sex: serializer.fromJson<String>(json['sex']),
      birthYear: serializer.fromJson<int>(json['birthYear']),
      heightCm: serializer.fromJson<double>(json['heightCm']),
      targetGainPct: serializer.fromJson<double>(json['targetGainPct']),
      equipment: serializer.fromJson<String>(json['equipment']),
      handleKg: serializer.fromJson<double>(json['handleKg']),
      platesJson: serializer.fromJson<String>(json['platesJson']),
      gymEquipment: serializer.fromJson<String>(json['gymEquipment']),
      location: serializer.fromJson<String>(json['location']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sex': serializer.toJson<String>(sex),
      'birthYear': serializer.toJson<int>(birthYear),
      'heightCm': serializer.toJson<double>(heightCm),
      'targetGainPct': serializer.toJson<double>(targetGainPct),
      'equipment': serializer.toJson<String>(equipment),
      'handleKg': serializer.toJson<double>(handleKg),
      'platesJson': serializer.toJson<String>(platesJson),
      'gymEquipment': serializer.toJson<String>(gymEquipment),
      'location': serializer.toJson<String>(location),
    };
  }

  ProfileRow copyWith({
    int? id,
    String? sex,
    int? birthYear,
    double? heightCm,
    double? targetGainPct,
    String? equipment,
    double? handleKg,
    String? platesJson,
    String? gymEquipment,
    String? location,
  }) => ProfileRow(
    id: id ?? this.id,
    sex: sex ?? this.sex,
    birthYear: birthYear ?? this.birthYear,
    heightCm: heightCm ?? this.heightCm,
    targetGainPct: targetGainPct ?? this.targetGainPct,
    equipment: equipment ?? this.equipment,
    handleKg: handleKg ?? this.handleKg,
    platesJson: platesJson ?? this.platesJson,
    gymEquipment: gymEquipment ?? this.gymEquipment,
    location: location ?? this.location,
  );
  ProfileRow copyWithCompanion(UserProfileCompanion data) {
    return ProfileRow(
      id: data.id.present ? data.id.value : this.id,
      sex: data.sex.present ? data.sex.value : this.sex,
      birthYear: data.birthYear.present ? data.birthYear.value : this.birthYear,
      heightCm: data.heightCm.present ? data.heightCm.value : this.heightCm,
      targetGainPct: data.targetGainPct.present
          ? data.targetGainPct.value
          : this.targetGainPct,
      equipment: data.equipment.present ? data.equipment.value : this.equipment,
      handleKg: data.handleKg.present ? data.handleKg.value : this.handleKg,
      platesJson: data.platesJson.present
          ? data.platesJson.value
          : this.platesJson,
      gymEquipment: data.gymEquipment.present
          ? data.gymEquipment.value
          : this.gymEquipment,
      location: data.location.present ? data.location.value : this.location,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRow(')
          ..write('id: $id, ')
          ..write('sex: $sex, ')
          ..write('birthYear: $birthYear, ')
          ..write('heightCm: $heightCm, ')
          ..write('targetGainPct: $targetGainPct, ')
          ..write('equipment: $equipment, ')
          ..write('handleKg: $handleKg, ')
          ..write('platesJson: $platesJson, ')
          ..write('gymEquipment: $gymEquipment, ')
          ..write('location: $location')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sex,
    birthYear,
    heightCm,
    targetGainPct,
    equipment,
    handleKg,
    platesJson,
    gymEquipment,
    location,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileRow &&
          other.id == this.id &&
          other.sex == this.sex &&
          other.birthYear == this.birthYear &&
          other.heightCm == this.heightCm &&
          other.targetGainPct == this.targetGainPct &&
          other.equipment == this.equipment &&
          other.handleKg == this.handleKg &&
          other.platesJson == this.platesJson &&
          other.gymEquipment == this.gymEquipment &&
          other.location == this.location);
}

class UserProfileCompanion extends UpdateCompanion<ProfileRow> {
  final Value<int> id;
  final Value<String> sex;
  final Value<int> birthYear;
  final Value<double> heightCm;
  final Value<double> targetGainPct;
  final Value<String> equipment;
  final Value<double> handleKg;
  final Value<String> platesJson;
  final Value<String> gymEquipment;
  final Value<String> location;
  const UserProfileCompanion({
    this.id = const Value.absent(),
    this.sex = const Value.absent(),
    this.birthYear = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.targetGainPct = const Value.absent(),
    this.equipment = const Value.absent(),
    this.handleKg = const Value.absent(),
    this.platesJson = const Value.absent(),
    this.gymEquipment = const Value.absent(),
    this.location = const Value.absent(),
  });
  UserProfileCompanion.insert({
    this.id = const Value.absent(),
    required String sex,
    required int birthYear,
    required double heightCm,
    required double targetGainPct,
    required String equipment,
    required double handleKg,
    required String platesJson,
    this.gymEquipment = const Value.absent(),
    this.location = const Value.absent(),
  }) : sex = Value(sex),
       birthYear = Value(birthYear),
       heightCm = Value(heightCm),
       targetGainPct = Value(targetGainPct),
       equipment = Value(equipment),
       handleKg = Value(handleKg),
       platesJson = Value(platesJson);
  static Insertable<ProfileRow> custom({
    Expression<int>? id,
    Expression<String>? sex,
    Expression<int>? birthYear,
    Expression<double>? heightCm,
    Expression<double>? targetGainPct,
    Expression<String>? equipment,
    Expression<double>? handleKg,
    Expression<String>? platesJson,
    Expression<String>? gymEquipment,
    Expression<String>? location,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sex != null) 'sex': sex,
      if (birthYear != null) 'birth_year': birthYear,
      if (heightCm != null) 'height_cm': heightCm,
      if (targetGainPct != null) 'target_gain_pct': targetGainPct,
      if (equipment != null) 'equipment': equipment,
      if (handleKg != null) 'handle_kg': handleKg,
      if (platesJson != null) 'plates_json': platesJson,
      if (gymEquipment != null) 'gym_equipment': gymEquipment,
      if (location != null) 'location': location,
    });
  }

  UserProfileCompanion copyWith({
    Value<int>? id,
    Value<String>? sex,
    Value<int>? birthYear,
    Value<double>? heightCm,
    Value<double>? targetGainPct,
    Value<String>? equipment,
    Value<double>? handleKg,
    Value<String>? platesJson,
    Value<String>? gymEquipment,
    Value<String>? location,
  }) {
    return UserProfileCompanion(
      id: id ?? this.id,
      sex: sex ?? this.sex,
      birthYear: birthYear ?? this.birthYear,
      heightCm: heightCm ?? this.heightCm,
      targetGainPct: targetGainPct ?? this.targetGainPct,
      equipment: equipment ?? this.equipment,
      handleKg: handleKg ?? this.handleKg,
      platesJson: platesJson ?? this.platesJson,
      gymEquipment: gymEquipment ?? this.gymEquipment,
      location: location ?? this.location,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sex.present) {
      map['sex'] = Variable<String>(sex.value);
    }
    if (birthYear.present) {
      map['birth_year'] = Variable<int>(birthYear.value);
    }
    if (heightCm.present) {
      map['height_cm'] = Variable<double>(heightCm.value);
    }
    if (targetGainPct.present) {
      map['target_gain_pct'] = Variable<double>(targetGainPct.value);
    }
    if (equipment.present) {
      map['equipment'] = Variable<String>(equipment.value);
    }
    if (handleKg.present) {
      map['handle_kg'] = Variable<double>(handleKg.value);
    }
    if (platesJson.present) {
      map['plates_json'] = Variable<String>(platesJson.value);
    }
    if (gymEquipment.present) {
      map['gym_equipment'] = Variable<String>(gymEquipment.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserProfileCompanion(')
          ..write('id: $id, ')
          ..write('sex: $sex, ')
          ..write('birthYear: $birthYear, ')
          ..write('heightCm: $heightCm, ')
          ..write('targetGainPct: $targetGainPct, ')
          ..write('equipment: $equipment, ')
          ..write('handleKg: $handleKg, ')
          ..write('platesJson: $platesJson, ')
          ..write('gymEquipment: $gymEquipment, ')
          ..write('location: $location')
          ..write(')'))
        .toString();
  }
}

class $TrainingPlanTable extends TrainingPlan
    with TableInfo<$TrainingPlanTable, PlanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrainingPlanTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    check: () => id.equals(1),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _splitIdMeta = const VerificationMeta(
    'splitId',
  );
  @override
  late final GeneratedColumn<String> splitId = GeneratedColumn<String>(
    'split_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weekdaysMeta = const VerificationMeta(
    'weekdays',
  );
  @override
  late final GeneratedColumn<String> weekdays = GeneratedColumn<String>(
    'weekdays',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _blockStartMeta = const VerificationMeta(
    'blockStart',
  );
  @override
  late final GeneratedColumn<DateTime> blockStart = GeneratedColumn<DateTime>(
    'block_start',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prioritiesMeta = const VerificationMeta(
    'priorities',
  );
  @override
  late final GeneratedColumn<String> priorities = GeneratedColumn<String>(
    'priorities',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sessionMinutesMeta = const VerificationMeta(
    'sessionMinutes',
  );
  @override
  late final GeneratedColumn<int> sessionMinutes = GeneratedColumn<int>(
    'session_minutes',
    aliasedName,
    true,
    check: () => ComparableExpr(sessionMinutes).isBetweenValues(20, 180),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(defaultSessionMinutes),
  );
  static const VerificationMeta _jointsMeta = const VerificationMeta('joints');
  @override
  late final GeneratedColumn<String> joints = GeneratedColumn<String>(
    'joints',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _favoritesMeta = const VerificationMeta(
    'favorites',
  );
  @override
  late final GeneratedColumn<String> favorites = GeneratedColumn<String>(
    'favorites',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bannedMeta = const VerificationMeta('banned');
  @override
  late final GeneratedColumn<String> banned = GeneratedColumn<String>(
    'banned',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _recoveryProfileMeta = const VerificationMeta(
    'recoveryProfile',
  );
  @override
  late final GeneratedColumn<String> recoveryProfile = GeneratedColumn<String>(
    'recovery_profile',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    splitId,
    level,
    weekdays,
    blockStart,
    priorities,
    sessionMinutes,
    joints,
    favorites,
    banned,
    recoveryProfile,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'training_plan';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('split_id')) {
      context.handle(
        _splitIdMeta,
        splitId.isAcceptableOrUnknown(data['split_id']!, _splitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_splitIdMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('weekdays')) {
      context.handle(
        _weekdaysMeta,
        weekdays.isAcceptableOrUnknown(data['weekdays']!, _weekdaysMeta),
      );
    } else if (isInserting) {
      context.missing(_weekdaysMeta);
    }
    if (data.containsKey('block_start')) {
      context.handle(
        _blockStartMeta,
        blockStart.isAcceptableOrUnknown(data['block_start']!, _blockStartMeta),
      );
    } else if (isInserting) {
      context.missing(_blockStartMeta);
    }
    if (data.containsKey('priorities')) {
      context.handle(
        _prioritiesMeta,
        priorities.isAcceptableOrUnknown(data['priorities']!, _prioritiesMeta),
      );
    }
    if (data.containsKey('session_minutes')) {
      context.handle(
        _sessionMinutesMeta,
        sessionMinutes.isAcceptableOrUnknown(
          data['session_minutes']!,
          _sessionMinutesMeta,
        ),
      );
    }
    if (data.containsKey('joints')) {
      context.handle(
        _jointsMeta,
        joints.isAcceptableOrUnknown(data['joints']!, _jointsMeta),
      );
    }
    if (data.containsKey('favorites')) {
      context.handle(
        _favoritesMeta,
        favorites.isAcceptableOrUnknown(data['favorites']!, _favoritesMeta),
      );
    }
    if (data.containsKey('banned')) {
      context.handle(
        _bannedMeta,
        banned.isAcceptableOrUnknown(data['banned']!, _bannedMeta),
      );
    }
    if (data.containsKey('recovery_profile')) {
      context.handle(
        _recoveryProfileMeta,
        recoveryProfile.isAcceptableOrUnknown(
          data['recovery_profile']!,
          _recoveryProfileMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      splitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}split_id'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      )!,
      weekdays: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}weekdays'],
      )!,
      blockStart: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}block_start'],
      )!,
      priorities: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priorities'],
      )!,
      sessionMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_minutes'],
      ),
      joints: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}joints'],
      )!,
      favorites: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}favorites'],
      )!,
      banned: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}banned'],
      )!,
      recoveryProfile: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recovery_profile'],
      )!,
    );
  }

  @override
  $TrainingPlanTable createAlias(String alias) {
    return $TrainingPlanTable(attachedDatabase, alias);
  }
}

class PlanRow extends DataClass implements Insertable<PlanRow> {
  final int id;

  /// Id de la división (`assets/splits/<id>.yaml`).
  final String splitId;

  /// Nombre de `TrainingLevel` del motor.
  final String level;

  /// Días de entrenamiento: 1 = lunes … 7 = domingo, separados por coma.
  final String weekdays;

  /// Inicio del bloque actual (las semanas del bloque cuentan desde aquí).
  final DateTime blockStart;

  /// `músculo:prioridad` (nombres de `Muscle` y `MusclePriority`).
  final String priorities;

  /// Minutos por sesión; null = sin límite. Los planes que ya existían al
  /// migrar reciben 60: sin límite, el plan por prioridades hace sesiones
  /// de más de hora y media.
  final int? sessionMinutes;

  /// Nombres de `JointArea` con molestias.
  final String joints;

  /// Ids de ejercicios favoritos y vetados.
  final String favorites;
  final String banned;

  /// Perfil de recuperación para el volumen óptimo personal (ADR 0018):
  /// `sueño,estrés,recuperación` (p. ej. `7.5,3,4`); vacío = sin responder.
  final String recoveryProfile;
  const PlanRow({
    required this.id,
    required this.splitId,
    required this.level,
    required this.weekdays,
    required this.blockStart,
    required this.priorities,
    this.sessionMinutes,
    required this.joints,
    required this.favorites,
    required this.banned,
    required this.recoveryProfile,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['split_id'] = Variable<String>(splitId);
    map['level'] = Variable<String>(level);
    map['weekdays'] = Variable<String>(weekdays);
    map['block_start'] = Variable<DateTime>(blockStart);
    map['priorities'] = Variable<String>(priorities);
    if (!nullToAbsent || sessionMinutes != null) {
      map['session_minutes'] = Variable<int>(sessionMinutes);
    }
    map['joints'] = Variable<String>(joints);
    map['favorites'] = Variable<String>(favorites);
    map['banned'] = Variable<String>(banned);
    map['recovery_profile'] = Variable<String>(recoveryProfile);
    return map;
  }

  TrainingPlanCompanion toCompanion(bool nullToAbsent) {
    return TrainingPlanCompanion(
      id: Value(id),
      splitId: Value(splitId),
      level: Value(level),
      weekdays: Value(weekdays),
      blockStart: Value(blockStart),
      priorities: Value(priorities),
      sessionMinutes: sessionMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionMinutes),
      joints: Value(joints),
      favorites: Value(favorites),
      banned: Value(banned),
      recoveryProfile: Value(recoveryProfile),
    );
  }

  factory PlanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanRow(
      id: serializer.fromJson<int>(json['id']),
      splitId: serializer.fromJson<String>(json['splitId']),
      level: serializer.fromJson<String>(json['level']),
      weekdays: serializer.fromJson<String>(json['weekdays']),
      blockStart: serializer.fromJson<DateTime>(json['blockStart']),
      priorities: serializer.fromJson<String>(json['priorities']),
      sessionMinutes: serializer.fromJson<int?>(json['sessionMinutes']),
      joints: serializer.fromJson<String>(json['joints']),
      favorites: serializer.fromJson<String>(json['favorites']),
      banned: serializer.fromJson<String>(json['banned']),
      recoveryProfile: serializer.fromJson<String>(json['recoveryProfile']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'splitId': serializer.toJson<String>(splitId),
      'level': serializer.toJson<String>(level),
      'weekdays': serializer.toJson<String>(weekdays),
      'blockStart': serializer.toJson<DateTime>(blockStart),
      'priorities': serializer.toJson<String>(priorities),
      'sessionMinutes': serializer.toJson<int?>(sessionMinutes),
      'joints': serializer.toJson<String>(joints),
      'favorites': serializer.toJson<String>(favorites),
      'banned': serializer.toJson<String>(banned),
      'recoveryProfile': serializer.toJson<String>(recoveryProfile),
    };
  }

  PlanRow copyWith({
    int? id,
    String? splitId,
    String? level,
    String? weekdays,
    DateTime? blockStart,
    String? priorities,
    Value<int?> sessionMinutes = const Value.absent(),
    String? joints,
    String? favorites,
    String? banned,
    String? recoveryProfile,
  }) => PlanRow(
    id: id ?? this.id,
    splitId: splitId ?? this.splitId,
    level: level ?? this.level,
    weekdays: weekdays ?? this.weekdays,
    blockStart: blockStart ?? this.blockStart,
    priorities: priorities ?? this.priorities,
    sessionMinutes: sessionMinutes.present
        ? sessionMinutes.value
        : this.sessionMinutes,
    joints: joints ?? this.joints,
    favorites: favorites ?? this.favorites,
    banned: banned ?? this.banned,
    recoveryProfile: recoveryProfile ?? this.recoveryProfile,
  );
  PlanRow copyWithCompanion(TrainingPlanCompanion data) {
    return PlanRow(
      id: data.id.present ? data.id.value : this.id,
      splitId: data.splitId.present ? data.splitId.value : this.splitId,
      level: data.level.present ? data.level.value : this.level,
      weekdays: data.weekdays.present ? data.weekdays.value : this.weekdays,
      blockStart: data.blockStart.present
          ? data.blockStart.value
          : this.blockStart,
      priorities: data.priorities.present
          ? data.priorities.value
          : this.priorities,
      sessionMinutes: data.sessionMinutes.present
          ? data.sessionMinutes.value
          : this.sessionMinutes,
      joints: data.joints.present ? data.joints.value : this.joints,
      favorites: data.favorites.present ? data.favorites.value : this.favorites,
      banned: data.banned.present ? data.banned.value : this.banned,
      recoveryProfile: data.recoveryProfile.present
          ? data.recoveryProfile.value
          : this.recoveryProfile,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanRow(')
          ..write('id: $id, ')
          ..write('splitId: $splitId, ')
          ..write('level: $level, ')
          ..write('weekdays: $weekdays, ')
          ..write('blockStart: $blockStart, ')
          ..write('priorities: $priorities, ')
          ..write('sessionMinutes: $sessionMinutes, ')
          ..write('joints: $joints, ')
          ..write('favorites: $favorites, ')
          ..write('banned: $banned, ')
          ..write('recoveryProfile: $recoveryProfile')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    splitId,
    level,
    weekdays,
    blockStart,
    priorities,
    sessionMinutes,
    joints,
    favorites,
    banned,
    recoveryProfile,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanRow &&
          other.id == this.id &&
          other.splitId == this.splitId &&
          other.level == this.level &&
          other.weekdays == this.weekdays &&
          other.blockStart == this.blockStart &&
          other.priorities == this.priorities &&
          other.sessionMinutes == this.sessionMinutes &&
          other.joints == this.joints &&
          other.favorites == this.favorites &&
          other.banned == this.banned &&
          other.recoveryProfile == this.recoveryProfile);
}

class TrainingPlanCompanion extends UpdateCompanion<PlanRow> {
  final Value<int> id;
  final Value<String> splitId;
  final Value<String> level;
  final Value<String> weekdays;
  final Value<DateTime> blockStart;
  final Value<String> priorities;
  final Value<int?> sessionMinutes;
  final Value<String> joints;
  final Value<String> favorites;
  final Value<String> banned;
  final Value<String> recoveryProfile;
  const TrainingPlanCompanion({
    this.id = const Value.absent(),
    this.splitId = const Value.absent(),
    this.level = const Value.absent(),
    this.weekdays = const Value.absent(),
    this.blockStart = const Value.absent(),
    this.priorities = const Value.absent(),
    this.sessionMinutes = const Value.absent(),
    this.joints = const Value.absent(),
    this.favorites = const Value.absent(),
    this.banned = const Value.absent(),
    this.recoveryProfile = const Value.absent(),
  });
  TrainingPlanCompanion.insert({
    this.id = const Value.absent(),
    required String splitId,
    required String level,
    required String weekdays,
    required DateTime blockStart,
    this.priorities = const Value.absent(),
    this.sessionMinutes = const Value.absent(),
    this.joints = const Value.absent(),
    this.favorites = const Value.absent(),
    this.banned = const Value.absent(),
    this.recoveryProfile = const Value.absent(),
  }) : splitId = Value(splitId),
       level = Value(level),
       weekdays = Value(weekdays),
       blockStart = Value(blockStart);
  static Insertable<PlanRow> custom({
    Expression<int>? id,
    Expression<String>? splitId,
    Expression<String>? level,
    Expression<String>? weekdays,
    Expression<DateTime>? blockStart,
    Expression<String>? priorities,
    Expression<int>? sessionMinutes,
    Expression<String>? joints,
    Expression<String>? favorites,
    Expression<String>? banned,
    Expression<String>? recoveryProfile,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (splitId != null) 'split_id': splitId,
      if (level != null) 'level': level,
      if (weekdays != null) 'weekdays': weekdays,
      if (blockStart != null) 'block_start': blockStart,
      if (priorities != null) 'priorities': priorities,
      if (sessionMinutes != null) 'session_minutes': sessionMinutes,
      if (joints != null) 'joints': joints,
      if (favorites != null) 'favorites': favorites,
      if (banned != null) 'banned': banned,
      if (recoveryProfile != null) 'recovery_profile': recoveryProfile,
    });
  }

  TrainingPlanCompanion copyWith({
    Value<int>? id,
    Value<String>? splitId,
    Value<String>? level,
    Value<String>? weekdays,
    Value<DateTime>? blockStart,
    Value<String>? priorities,
    Value<int?>? sessionMinutes,
    Value<String>? joints,
    Value<String>? favorites,
    Value<String>? banned,
    Value<String>? recoveryProfile,
  }) {
    return TrainingPlanCompanion(
      id: id ?? this.id,
      splitId: splitId ?? this.splitId,
      level: level ?? this.level,
      weekdays: weekdays ?? this.weekdays,
      blockStart: blockStart ?? this.blockStart,
      priorities: priorities ?? this.priorities,
      sessionMinutes: sessionMinutes ?? this.sessionMinutes,
      joints: joints ?? this.joints,
      favorites: favorites ?? this.favorites,
      banned: banned ?? this.banned,
      recoveryProfile: recoveryProfile ?? this.recoveryProfile,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (splitId.present) {
      map['split_id'] = Variable<String>(splitId.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (weekdays.present) {
      map['weekdays'] = Variable<String>(weekdays.value);
    }
    if (blockStart.present) {
      map['block_start'] = Variable<DateTime>(blockStart.value);
    }
    if (priorities.present) {
      map['priorities'] = Variable<String>(priorities.value);
    }
    if (sessionMinutes.present) {
      map['session_minutes'] = Variable<int>(sessionMinutes.value);
    }
    if (joints.present) {
      map['joints'] = Variable<String>(joints.value);
    }
    if (favorites.present) {
      map['favorites'] = Variable<String>(favorites.value);
    }
    if (banned.present) {
      map['banned'] = Variable<String>(banned.value);
    }
    if (recoveryProfile.present) {
      map['recovery_profile'] = Variable<String>(recoveryProfile.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrainingPlanCompanion(')
          ..write('id: $id, ')
          ..write('splitId: $splitId, ')
          ..write('level: $level, ')
          ..write('weekdays: $weekdays, ')
          ..write('blockStart: $blockStart, ')
          ..write('priorities: $priorities, ')
          ..write('sessionMinutes: $sessionMinutes, ')
          ..write('joints: $joints, ')
          ..write('favorites: $favorites, ')
          ..write('banned: $banned, ')
          ..write('recoveryProfile: $recoveryProfile')
          ..write(')'))
        .toString();
  }
}

class $CheckinsTable extends Checkins
    with TableInfo<$CheckinsTable, CheckinRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckinsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 10,
      maxTextLength: 10,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sleepMeta = const VerificationMeta('sleep');
  @override
  late final GeneratedColumn<int> sleep = GeneratedColumn<int>(
    'sleep',
    aliasedName,
    false,
    check: () => ComparableExpr(sleep).isBetweenValues(1, 5),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _energyMeta = const VerificationMeta('energy');
  @override
  late final GeneratedColumn<int> energy = GeneratedColumn<int>(
    'energy',
    aliasedName,
    false,
    check: () => ComparableExpr(energy).isBetweenValues(1, 5),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sorenessMeta = const VerificationMeta(
    'soreness',
  );
  @override
  late final GeneratedColumn<int> soreness = GeneratedColumn<int>(
    'soreness',
    aliasedName,
    false,
    check: () => ComparableExpr(soreness).isBetweenValues(1, 5),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jointsMeta = const VerificationMeta('joints');
  @override
  late final GeneratedColumn<int> joints = GeneratedColumn<int>(
    'joints',
    aliasedName,
    false,
    check: () => ComparableExpr(joints).isBetweenValues(1, 5),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    day,
    sleep,
    energy,
    soreness,
    joints,
    recordedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'checkins';
  @override
  VerificationContext validateIntegrity(
    Insertable<CheckinRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('sleep')) {
      context.handle(
        _sleepMeta,
        sleep.isAcceptableOrUnknown(data['sleep']!, _sleepMeta),
      );
    } else if (isInserting) {
      context.missing(_sleepMeta);
    }
    if (data.containsKey('energy')) {
      context.handle(
        _energyMeta,
        energy.isAcceptableOrUnknown(data['energy']!, _energyMeta),
      );
    } else if (isInserting) {
      context.missing(_energyMeta);
    }
    if (data.containsKey('soreness')) {
      context.handle(
        _sorenessMeta,
        soreness.isAcceptableOrUnknown(data['soreness']!, _sorenessMeta),
      );
    } else if (isInserting) {
      context.missing(_sorenessMeta);
    }
    if (data.containsKey('joints')) {
      context.handle(
        _jointsMeta,
        joints.isAcceptableOrUnknown(data['joints']!, _jointsMeta),
      );
    } else if (isInserting) {
      context.missing(_jointsMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  CheckinRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckinRow(
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      sleep: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sleep'],
      )!,
      energy: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}energy'],
      )!,
      soreness: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}soreness'],
      )!,
      joints: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}joints'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at'],
      )!,
    );
  }

  @override
  $CheckinsTable createAlias(String alias) {
    return $CheckinsTable(attachedDatabase, alias);
  }
}

class CheckinRow extends DataClass implements Insertable<CheckinRow> {
  /// Día local en formato AAAA-MM-DD (un día del calendario, no un instante).
  final String day;
  final int sleep;
  final int energy;
  final int soreness;
  final int joints;
  final DateTime recordedAt;
  const CheckinRow({
    required this.day,
    required this.sleep,
    required this.energy,
    required this.soreness,
    required this.joints,
    required this.recordedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['sleep'] = Variable<int>(sleep);
    map['energy'] = Variable<int>(energy);
    map['soreness'] = Variable<int>(soreness);
    map['joints'] = Variable<int>(joints);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    return map;
  }

  CheckinsCompanion toCompanion(bool nullToAbsent) {
    return CheckinsCompanion(
      day: Value(day),
      sleep: Value(sleep),
      energy: Value(energy),
      soreness: Value(soreness),
      joints: Value(joints),
      recordedAt: Value(recordedAt),
    );
  }

  factory CheckinRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckinRow(
      day: serializer.fromJson<String>(json['day']),
      sleep: serializer.fromJson<int>(json['sleep']),
      energy: serializer.fromJson<int>(json['energy']),
      soreness: serializer.fromJson<int>(json['soreness']),
      joints: serializer.fromJson<int>(json['joints']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'sleep': serializer.toJson<int>(sleep),
      'energy': serializer.toJson<int>(energy),
      'soreness': serializer.toJson<int>(soreness),
      'joints': serializer.toJson<int>(joints),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
    };
  }

  CheckinRow copyWith({
    String? day,
    int? sleep,
    int? energy,
    int? soreness,
    int? joints,
    DateTime? recordedAt,
  }) => CheckinRow(
    day: day ?? this.day,
    sleep: sleep ?? this.sleep,
    energy: energy ?? this.energy,
    soreness: soreness ?? this.soreness,
    joints: joints ?? this.joints,
    recordedAt: recordedAt ?? this.recordedAt,
  );
  CheckinRow copyWithCompanion(CheckinsCompanion data) {
    return CheckinRow(
      day: data.day.present ? data.day.value : this.day,
      sleep: data.sleep.present ? data.sleep.value : this.sleep,
      energy: data.energy.present ? data.energy.value : this.energy,
      soreness: data.soreness.present ? data.soreness.value : this.soreness,
      joints: data.joints.present ? data.joints.value : this.joints,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckinRow(')
          ..write('day: $day, ')
          ..write('sleep: $sleep, ')
          ..write('energy: $energy, ')
          ..write('soreness: $soreness, ')
          ..write('joints: $joints, ')
          ..write('recordedAt: $recordedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(day, sleep, energy, soreness, joints, recordedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckinRow &&
          other.day == this.day &&
          other.sleep == this.sleep &&
          other.energy == this.energy &&
          other.soreness == this.soreness &&
          other.joints == this.joints &&
          other.recordedAt == this.recordedAt);
}

class CheckinsCompanion extends UpdateCompanion<CheckinRow> {
  final Value<String> day;
  final Value<int> sleep;
  final Value<int> energy;
  final Value<int> soreness;
  final Value<int> joints;
  final Value<DateTime> recordedAt;
  final Value<int> rowid;
  const CheckinsCompanion({
    this.day = const Value.absent(),
    this.sleep = const Value.absent(),
    this.energy = const Value.absent(),
    this.soreness = const Value.absent(),
    this.joints = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CheckinsCompanion.insert({
    required String day,
    required int sleep,
    required int energy,
    required int soreness,
    required int joints,
    required DateTime recordedAt,
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       sleep = Value(sleep),
       energy = Value(energy),
       soreness = Value(soreness),
       joints = Value(joints),
       recordedAt = Value(recordedAt);
  static Insertable<CheckinRow> custom({
    Expression<String>? day,
    Expression<int>? sleep,
    Expression<int>? energy,
    Expression<int>? soreness,
    Expression<int>? joints,
    Expression<DateTime>? recordedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (sleep != null) 'sleep': sleep,
      if (energy != null) 'energy': energy,
      if (soreness != null) 'soreness': soreness,
      if (joints != null) 'joints': joints,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CheckinsCompanion copyWith({
    Value<String>? day,
    Value<int>? sleep,
    Value<int>? energy,
    Value<int>? soreness,
    Value<int>? joints,
    Value<DateTime>? recordedAt,
    Value<int>? rowid,
  }) {
    return CheckinsCompanion(
      day: day ?? this.day,
      sleep: sleep ?? this.sleep,
      energy: energy ?? this.energy,
      soreness: soreness ?? this.soreness,
      joints: joints ?? this.joints,
      recordedAt: recordedAt ?? this.recordedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (sleep.present) {
      map['sleep'] = Variable<int>(sleep.value);
    }
    if (energy.present) {
      map['energy'] = Variable<int>(energy.value);
    }
    if (soreness.present) {
      map['soreness'] = Variable<int>(soreness.value);
    }
    if (joints.present) {
      map['joints'] = Variable<int>(joints.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckinsCompanion(')
          ..write('day: $day, ')
          ..write('sleep: $sleep, ')
          ..write('energy: $energy, ')
          ..write('soreness: $soreness, ')
          ..write('joints: $joints, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BodyMeasurementsTable extends BodyMeasurements
    with TableInfo<$BodyMeasurementsTable, MeasurementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BodyMeasurementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _measuredAtMeta = const VerificationMeta(
    'measuredAt',
  );
  @override
  late final GeneratedColumn<DateTime> measuredAt = GeneratedColumn<DateTime>(
    'measured_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _waistCmMeta = const VerificationMeta(
    'waistCm',
  );
  @override
  late final GeneratedColumn<double> waistCm = GeneratedColumn<double>(
    'waist_cm',
    aliasedName,
    true,
    check: () => ComparableExpr(waistCm).isBetweenValues(30, 200),
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _armCmMeta = const VerificationMeta('armCm');
  @override
  late final GeneratedColumn<double> armCm = GeneratedColumn<double>(
    'arm_cm',
    aliasedName,
    true,
    check: () => ComparableExpr(armCm).isBetweenValues(15, 80),
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chestCmMeta = const VerificationMeta(
    'chestCm',
  );
  @override
  late final GeneratedColumn<double> chestCm = GeneratedColumn<double>(
    'chest_cm',
    aliasedName,
    true,
    check: () => ComparableExpr(chestCm).isBetweenValues(50, 200),
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thighCmMeta = const VerificationMeta(
    'thighCm',
  );
  @override
  late final GeneratedColumn<double> thighCm = GeneratedColumn<double>(
    'thigh_cm',
    aliasedName,
    true,
    check: () => ComparableExpr(thighCm).isBetweenValues(25, 120),
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    measuredAt,
    waistCm,
    armCm,
    chestCm,
    thighCm,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'body_measurements';
  @override
  VerificationContext validateIntegrity(
    Insertable<MeasurementRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('measured_at')) {
      context.handle(
        _measuredAtMeta,
        measuredAt.isAcceptableOrUnknown(data['measured_at']!, _measuredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_measuredAtMeta);
    }
    if (data.containsKey('waist_cm')) {
      context.handle(
        _waistCmMeta,
        waistCm.isAcceptableOrUnknown(data['waist_cm']!, _waistCmMeta),
      );
    }
    if (data.containsKey('arm_cm')) {
      context.handle(
        _armCmMeta,
        armCm.isAcceptableOrUnknown(data['arm_cm']!, _armCmMeta),
      );
    }
    if (data.containsKey('chest_cm')) {
      context.handle(
        _chestCmMeta,
        chestCm.isAcceptableOrUnknown(data['chest_cm']!, _chestCmMeta),
      );
    }
    if (data.containsKey('thigh_cm')) {
      context.handle(
        _thighCmMeta,
        thighCm.isAcceptableOrUnknown(data['thigh_cm']!, _thighCmMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MeasurementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeasurementRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      measuredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}measured_at'],
      )!,
      waistCm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}waist_cm'],
      ),
      armCm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}arm_cm'],
      ),
      chestCm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}chest_cm'],
      ),
      thighCm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}thigh_cm'],
      ),
    );
  }

  @override
  $BodyMeasurementsTable createAlias(String alias) {
    return $BodyMeasurementsTable(attachedDatabase, alias);
  }
}

class MeasurementRow extends DataClass implements Insertable<MeasurementRow> {
  final String id;
  final DateTime measuredAt;
  final double? waistCm;
  final double? armCm;
  final double? chestCm;
  final double? thighCm;
  const MeasurementRow({
    required this.id,
    required this.measuredAt,
    this.waistCm,
    this.armCm,
    this.chestCm,
    this.thighCm,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['measured_at'] = Variable<DateTime>(measuredAt);
    if (!nullToAbsent || waistCm != null) {
      map['waist_cm'] = Variable<double>(waistCm);
    }
    if (!nullToAbsent || armCm != null) {
      map['arm_cm'] = Variable<double>(armCm);
    }
    if (!nullToAbsent || chestCm != null) {
      map['chest_cm'] = Variable<double>(chestCm);
    }
    if (!nullToAbsent || thighCm != null) {
      map['thigh_cm'] = Variable<double>(thighCm);
    }
    return map;
  }

  BodyMeasurementsCompanion toCompanion(bool nullToAbsent) {
    return BodyMeasurementsCompanion(
      id: Value(id),
      measuredAt: Value(measuredAt),
      waistCm: waistCm == null && nullToAbsent
          ? const Value.absent()
          : Value(waistCm),
      armCm: armCm == null && nullToAbsent
          ? const Value.absent()
          : Value(armCm),
      chestCm: chestCm == null && nullToAbsent
          ? const Value.absent()
          : Value(chestCm),
      thighCm: thighCm == null && nullToAbsent
          ? const Value.absent()
          : Value(thighCm),
    );
  }

  factory MeasurementRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeasurementRow(
      id: serializer.fromJson<String>(json['id']),
      measuredAt: serializer.fromJson<DateTime>(json['measuredAt']),
      waistCm: serializer.fromJson<double?>(json['waistCm']),
      armCm: serializer.fromJson<double?>(json['armCm']),
      chestCm: serializer.fromJson<double?>(json['chestCm']),
      thighCm: serializer.fromJson<double?>(json['thighCm']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'measuredAt': serializer.toJson<DateTime>(measuredAt),
      'waistCm': serializer.toJson<double?>(waistCm),
      'armCm': serializer.toJson<double?>(armCm),
      'chestCm': serializer.toJson<double?>(chestCm),
      'thighCm': serializer.toJson<double?>(thighCm),
    };
  }

  MeasurementRow copyWith({
    String? id,
    DateTime? measuredAt,
    Value<double?> waistCm = const Value.absent(),
    Value<double?> armCm = const Value.absent(),
    Value<double?> chestCm = const Value.absent(),
    Value<double?> thighCm = const Value.absent(),
  }) => MeasurementRow(
    id: id ?? this.id,
    measuredAt: measuredAt ?? this.measuredAt,
    waistCm: waistCm.present ? waistCm.value : this.waistCm,
    armCm: armCm.present ? armCm.value : this.armCm,
    chestCm: chestCm.present ? chestCm.value : this.chestCm,
    thighCm: thighCm.present ? thighCm.value : this.thighCm,
  );
  MeasurementRow copyWithCompanion(BodyMeasurementsCompanion data) {
    return MeasurementRow(
      id: data.id.present ? data.id.value : this.id,
      measuredAt: data.measuredAt.present
          ? data.measuredAt.value
          : this.measuredAt,
      waistCm: data.waistCm.present ? data.waistCm.value : this.waistCm,
      armCm: data.armCm.present ? data.armCm.value : this.armCm,
      chestCm: data.chestCm.present ? data.chestCm.value : this.chestCm,
      thighCm: data.thighCm.present ? data.thighCm.value : this.thighCm,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeasurementRow(')
          ..write('id: $id, ')
          ..write('measuredAt: $measuredAt, ')
          ..write('waistCm: $waistCm, ')
          ..write('armCm: $armCm, ')
          ..write('chestCm: $chestCm, ')
          ..write('thighCm: $thighCm')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, measuredAt, waistCm, armCm, chestCm, thighCm);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeasurementRow &&
          other.id == this.id &&
          other.measuredAt == this.measuredAt &&
          other.waistCm == this.waistCm &&
          other.armCm == this.armCm &&
          other.chestCm == this.chestCm &&
          other.thighCm == this.thighCm);
}

class BodyMeasurementsCompanion extends UpdateCompanion<MeasurementRow> {
  final Value<String> id;
  final Value<DateTime> measuredAt;
  final Value<double?> waistCm;
  final Value<double?> armCm;
  final Value<double?> chestCm;
  final Value<double?> thighCm;
  final Value<int> rowid;
  const BodyMeasurementsCompanion({
    this.id = const Value.absent(),
    this.measuredAt = const Value.absent(),
    this.waistCm = const Value.absent(),
    this.armCm = const Value.absent(),
    this.chestCm = const Value.absent(),
    this.thighCm = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BodyMeasurementsCompanion.insert({
    required String id,
    required DateTime measuredAt,
    this.waistCm = const Value.absent(),
    this.armCm = const Value.absent(),
    this.chestCm = const Value.absent(),
    this.thighCm = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       measuredAt = Value(measuredAt);
  static Insertable<MeasurementRow> custom({
    Expression<String>? id,
    Expression<DateTime>? measuredAt,
    Expression<double>? waistCm,
    Expression<double>? armCm,
    Expression<double>? chestCm,
    Expression<double>? thighCm,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (measuredAt != null) 'measured_at': measuredAt,
      if (waistCm != null) 'waist_cm': waistCm,
      if (armCm != null) 'arm_cm': armCm,
      if (chestCm != null) 'chest_cm': chestCm,
      if (thighCm != null) 'thigh_cm': thighCm,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BodyMeasurementsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? measuredAt,
    Value<double?>? waistCm,
    Value<double?>? armCm,
    Value<double?>? chestCm,
    Value<double?>? thighCm,
    Value<int>? rowid,
  }) {
    return BodyMeasurementsCompanion(
      id: id ?? this.id,
      measuredAt: measuredAt ?? this.measuredAt,
      waistCm: waistCm ?? this.waistCm,
      armCm: armCm ?? this.armCm,
      chestCm: chestCm ?? this.chestCm,
      thighCm: thighCm ?? this.thighCm,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (measuredAt.present) {
      map['measured_at'] = Variable<DateTime>(measuredAt.value);
    }
    if (waistCm.present) {
      map['waist_cm'] = Variable<double>(waistCm.value);
    }
    if (armCm.present) {
      map['arm_cm'] = Variable<double>(armCm.value);
    }
    if (chestCm.present) {
      map['chest_cm'] = Variable<double>(chestCm.value);
    }
    if (thighCm.present) {
      map['thigh_cm'] = Variable<double>(thighCm.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BodyMeasurementsCompanion(')
          ..write('id: $id, ')
          ..write('measuredAt: $measuredAt, ')
          ..write('waistCm: $waistCm, ')
          ..write('armCm: $armCm, ')
          ..write('chestCm: $chestCm, ')
          ..write('thighCm: $thighCm, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProgressPhotosTable extends ProgressPhotos
    with TableInfo<$ProgressPhotosTable, PhotoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProgressPhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _takenAtMeta = const VerificationMeta(
    'takenAt',
  );
  @override
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
    'taken_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _poseMeta = const VerificationMeta('pose');
  @override
  late final GeneratedColumn<String> pose = GeneratedColumn<String>(
    'pose',
    aliasedName,
    false,
    check: () => pose.isIn(['front', 'side', 'back']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pngMeta = const VerificationMeta('png');
  @override
  late final GeneratedColumn<Uint8List> png = GeneratedColumn<Uint8List>(
    'png',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, takenAt, pose, png];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'progress_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<PhotoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('taken_at')) {
      context.handle(
        _takenAtMeta,
        takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta),
      );
    } else if (isInserting) {
      context.missing(_takenAtMeta);
    }
    if (data.containsKey('pose')) {
      context.handle(
        _poseMeta,
        pose.isAcceptableOrUnknown(data['pose']!, _poseMeta),
      );
    } else if (isInserting) {
      context.missing(_poseMeta);
    }
    if (data.containsKey('png')) {
      context.handle(
        _pngMeta,
        png.isAcceptableOrUnknown(data['png']!, _pngMeta),
      );
    } else if (isInserting) {
      context.missing(_pngMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PhotoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PhotoRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      takenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}taken_at'],
      )!,
      pose: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pose'],
      )!,
      png: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}png'],
      )!,
    );
  }

  @override
  $ProgressPhotosTable createAlias(String alias) {
    return $ProgressPhotosTable(attachedDatabase, alias);
  }
}

class PhotoRow extends DataClass implements Insertable<PhotoRow> {
  final String id;
  final DateTime takenAt;
  final String pose;
  final Uint8List png;
  const PhotoRow({
    required this.id,
    required this.takenAt,
    required this.pose,
    required this.png,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['taken_at'] = Variable<DateTime>(takenAt);
    map['pose'] = Variable<String>(pose);
    map['png'] = Variable<Uint8List>(png);
    return map;
  }

  ProgressPhotosCompanion toCompanion(bool nullToAbsent) {
    return ProgressPhotosCompanion(
      id: Value(id),
      takenAt: Value(takenAt),
      pose: Value(pose),
      png: Value(png),
    );
  }

  factory PhotoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PhotoRow(
      id: serializer.fromJson<String>(json['id']),
      takenAt: serializer.fromJson<DateTime>(json['takenAt']),
      pose: serializer.fromJson<String>(json['pose']),
      png: serializer.fromJson<Uint8List>(json['png']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'takenAt': serializer.toJson<DateTime>(takenAt),
      'pose': serializer.toJson<String>(pose),
      'png': serializer.toJson<Uint8List>(png),
    };
  }

  PhotoRow copyWith({
    String? id,
    DateTime? takenAt,
    String? pose,
    Uint8List? png,
  }) => PhotoRow(
    id: id ?? this.id,
    takenAt: takenAt ?? this.takenAt,
    pose: pose ?? this.pose,
    png: png ?? this.png,
  );
  PhotoRow copyWithCompanion(ProgressPhotosCompanion data) {
    return PhotoRow(
      id: data.id.present ? data.id.value : this.id,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
      pose: data.pose.present ? data.pose.value : this.pose,
      png: data.png.present ? data.png.value : this.png,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PhotoRow(')
          ..write('id: $id, ')
          ..write('takenAt: $takenAt, ')
          ..write('pose: $pose, ')
          ..write('png: $png')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, takenAt, pose, $driftBlobEquality.hash(png));
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PhotoRow &&
          other.id == this.id &&
          other.takenAt == this.takenAt &&
          other.pose == this.pose &&
          $driftBlobEquality.equals(other.png, this.png));
}

class ProgressPhotosCompanion extends UpdateCompanion<PhotoRow> {
  final Value<String> id;
  final Value<DateTime> takenAt;
  final Value<String> pose;
  final Value<Uint8List> png;
  final Value<int> rowid;
  const ProgressPhotosCompanion({
    this.id = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.pose = const Value.absent(),
    this.png = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProgressPhotosCompanion.insert({
    required String id,
    required DateTime takenAt,
    required String pose,
    required Uint8List png,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       takenAt = Value(takenAt),
       pose = Value(pose),
       png = Value(png);
  static Insertable<PhotoRow> custom({
    Expression<String>? id,
    Expression<DateTime>? takenAt,
    Expression<String>? pose,
    Expression<Uint8List>? png,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (takenAt != null) 'taken_at': takenAt,
      if (pose != null) 'pose': pose,
      if (png != null) 'png': png,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProgressPhotosCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? takenAt,
    Value<String>? pose,
    Value<Uint8List>? png,
    Value<int>? rowid,
  }) {
    return ProgressPhotosCompanion(
      id: id ?? this.id,
      takenAt: takenAt ?? this.takenAt,
      pose: pose ?? this.pose,
      png: png ?? this.png,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    if (pose.present) {
      map['pose'] = Variable<String>(pose.value);
    }
    if (png.present) {
      map['png'] = Variable<Uint8List>(png.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProgressPhotosCompanion(')
          ..write('id: $id, ')
          ..write('takenAt: $takenAt, ')
          ..write('pose: $pose, ')
          ..write('png: $png, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MuscleFeedbackEntriesTable extends MuscleFeedbackEntries
    with TableInfo<$MuscleFeedbackEntriesTable, FeedbackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MuscleFeedbackEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id)',
    ),
  );
  static const VerificationMeta _muscleMeta = const VerificationMeta('muscle');
  @override
  late final GeneratedColumn<String> muscle = GeneratedColumn<String>(
    'muscle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pumpMeta = const VerificationMeta('pump');
  @override
  late final GeneratedColumn<int> pump = GeneratedColumn<int>(
    'pump',
    aliasedName,
    false,
    check: () => ComparableExpr(pump).isBetweenValues(0, 2),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recoveryMeta = const VerificationMeta(
    'recovery',
  );
  @override
  late final GeneratedColumn<int> recovery = GeneratedColumn<int>(
    'recovery',
    aliasedName,
    false,
    check: () => ComparableExpr(recovery).isBetweenValues(0, 2),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _performanceMeta = const VerificationMeta(
    'performance',
  );
  @override
  late final GeneratedColumn<int> performance = GeneratedColumn<int>(
    'performance',
    aliasedName,
    false,
    check: () => ComparableExpr(performance).isBetweenValues(0, 2),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sessionId,
    muscle,
    pump,
    recovery,
    performance,
    recordedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'muscle_feedback_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<FeedbackRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('muscle')) {
      context.handle(
        _muscleMeta,
        muscle.isAcceptableOrUnknown(data['muscle']!, _muscleMeta),
      );
    } else if (isInserting) {
      context.missing(_muscleMeta);
    }
    if (data.containsKey('pump')) {
      context.handle(
        _pumpMeta,
        pump.isAcceptableOrUnknown(data['pump']!, _pumpMeta),
      );
    } else if (isInserting) {
      context.missing(_pumpMeta);
    }
    if (data.containsKey('recovery')) {
      context.handle(
        _recoveryMeta,
        recovery.isAcceptableOrUnknown(data['recovery']!, _recoveryMeta),
      );
    } else if (isInserting) {
      context.missing(_recoveryMeta);
    }
    if (data.containsKey('performance')) {
      context.handle(
        _performanceMeta,
        performance.isAcceptableOrUnknown(
          data['performance']!,
          _performanceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_performanceMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId, muscle};
  @override
  FeedbackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FeedbackRow(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      muscle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}muscle'],
      )!,
      pump: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pump'],
      )!,
      recovery: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recovery'],
      )!,
      performance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}performance'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at'],
      )!,
    );
  }

  @override
  $MuscleFeedbackEntriesTable createAlias(String alias) {
    return $MuscleFeedbackEntriesTable(attachedDatabase, alias);
  }
}

class FeedbackRow extends DataClass implements Insertable<FeedbackRow> {
  final String sessionId;
  final String muscle;
  final int pump;
  final int recovery;
  final int performance;
  final DateTime recordedAt;
  const FeedbackRow({
    required this.sessionId,
    required this.muscle,
    required this.pump,
    required this.recovery,
    required this.performance,
    required this.recordedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['muscle'] = Variable<String>(muscle);
    map['pump'] = Variable<int>(pump);
    map['recovery'] = Variable<int>(recovery);
    map['performance'] = Variable<int>(performance);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    return map;
  }

  MuscleFeedbackEntriesCompanion toCompanion(bool nullToAbsent) {
    return MuscleFeedbackEntriesCompanion(
      sessionId: Value(sessionId),
      muscle: Value(muscle),
      pump: Value(pump),
      recovery: Value(recovery),
      performance: Value(performance),
      recordedAt: Value(recordedAt),
    );
  }

  factory FeedbackRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FeedbackRow(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      muscle: serializer.fromJson<String>(json['muscle']),
      pump: serializer.fromJson<int>(json['pump']),
      recovery: serializer.fromJson<int>(json['recovery']),
      performance: serializer.fromJson<int>(json['performance']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'muscle': serializer.toJson<String>(muscle),
      'pump': serializer.toJson<int>(pump),
      'recovery': serializer.toJson<int>(recovery),
      'performance': serializer.toJson<int>(performance),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
    };
  }

  FeedbackRow copyWith({
    String? sessionId,
    String? muscle,
    int? pump,
    int? recovery,
    int? performance,
    DateTime? recordedAt,
  }) => FeedbackRow(
    sessionId: sessionId ?? this.sessionId,
    muscle: muscle ?? this.muscle,
    pump: pump ?? this.pump,
    recovery: recovery ?? this.recovery,
    performance: performance ?? this.performance,
    recordedAt: recordedAt ?? this.recordedAt,
  );
  FeedbackRow copyWithCompanion(MuscleFeedbackEntriesCompanion data) {
    return FeedbackRow(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      muscle: data.muscle.present ? data.muscle.value : this.muscle,
      pump: data.pump.present ? data.pump.value : this.pump,
      recovery: data.recovery.present ? data.recovery.value : this.recovery,
      performance: data.performance.present
          ? data.performance.value
          : this.performance,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FeedbackRow(')
          ..write('sessionId: $sessionId, ')
          ..write('muscle: $muscle, ')
          ..write('pump: $pump, ')
          ..write('recovery: $recovery, ')
          ..write('performance: $performance, ')
          ..write('recordedAt: $recordedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(sessionId, muscle, pump, recovery, performance, recordedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FeedbackRow &&
          other.sessionId == this.sessionId &&
          other.muscle == this.muscle &&
          other.pump == this.pump &&
          other.recovery == this.recovery &&
          other.performance == this.performance &&
          other.recordedAt == this.recordedAt);
}

class MuscleFeedbackEntriesCompanion extends UpdateCompanion<FeedbackRow> {
  final Value<String> sessionId;
  final Value<String> muscle;
  final Value<int> pump;
  final Value<int> recovery;
  final Value<int> performance;
  final Value<DateTime> recordedAt;
  final Value<int> rowid;
  const MuscleFeedbackEntriesCompanion({
    this.sessionId = const Value.absent(),
    this.muscle = const Value.absent(),
    this.pump = const Value.absent(),
    this.recovery = const Value.absent(),
    this.performance = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MuscleFeedbackEntriesCompanion.insert({
    required String sessionId,
    required String muscle,
    required int pump,
    required int recovery,
    required int performance,
    required DateTime recordedAt,
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       muscle = Value(muscle),
       pump = Value(pump),
       recovery = Value(recovery),
       performance = Value(performance),
       recordedAt = Value(recordedAt);
  static Insertable<FeedbackRow> custom({
    Expression<String>? sessionId,
    Expression<String>? muscle,
    Expression<int>? pump,
    Expression<int>? recovery,
    Expression<int>? performance,
    Expression<DateTime>? recordedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (muscle != null) 'muscle': muscle,
      if (pump != null) 'pump': pump,
      if (recovery != null) 'recovery': recovery,
      if (performance != null) 'performance': performance,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MuscleFeedbackEntriesCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? muscle,
    Value<int>? pump,
    Value<int>? recovery,
    Value<int>? performance,
    Value<DateTime>? recordedAt,
    Value<int>? rowid,
  }) {
    return MuscleFeedbackEntriesCompanion(
      sessionId: sessionId ?? this.sessionId,
      muscle: muscle ?? this.muscle,
      pump: pump ?? this.pump,
      recovery: recovery ?? this.recovery,
      performance: performance ?? this.performance,
      recordedAt: recordedAt ?? this.recordedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (muscle.present) {
      map['muscle'] = Variable<String>(muscle.value);
    }
    if (pump.present) {
      map['pump'] = Variable<int>(pump.value);
    }
    if (recovery.present) {
      map['recovery'] = Variable<int>(recovery.value);
    }
    if (performance.present) {
      map['performance'] = Variable<int>(performance.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MuscleFeedbackEntriesCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('muscle: $muscle, ')
          ..write('pump: $pump, ')
          ..write('recovery: $recovery, ')
          ..write('performance: $performance, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $SetEventsTable setEvents = $SetEventsTable(this);
  late final $WeightEntriesTable weightEntries = $WeightEntriesTable(this);
  late final $IntakeEntriesTable intakeEntries = $IntakeEntriesTable(this);
  late final $UserProfileTable userProfile = $UserProfileTable(this);
  late final $TrainingPlanTable trainingPlan = $TrainingPlanTable(this);
  late final $CheckinsTable checkins = $CheckinsTable(this);
  late final $BodyMeasurementsTable bodyMeasurements = $BodyMeasurementsTable(
    this,
  );
  late final $ProgressPhotosTable progressPhotos = $ProgressPhotosTable(this);
  late final $MuscleFeedbackEntriesTable muscleFeedbackEntries =
      $MuscleFeedbackEntriesTable(this);
  late final Index setEventsExerciseTime = Index(
    'set_events_exercise_time',
    'CREATE INDEX set_events_exercise_time ON set_events (exercise_id, performed_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sessions,
    setEvents,
    weightEntries,
    intakeEntries,
    userProfile,
    trainingPlan,
    checkins,
    bodyMeasurements,
    progressPhotos,
    muscleFeedbackEntries,
    setEventsExerciseTime,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$SessionsTableCreateCompanionBuilder = SessionsCompanion Function({
  required String id,
  required DateTime startedAt,
  Value<int> rowid,
});
typedef $$SessionsTableUpdateCompanionBuilder = SessionsCompanion Function({
  Value<String> id,
  Value<DateTime> startedAt,
  Value<int> rowid,
});

final class $$SessionsTableReferences
    extends BaseReferences<_$AppDatabase, $SessionsTable, SessionRow> {
  $$SessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SetEventsTable, List<SetEventRow>>
  _setEventsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.setEvents,
    aliasName: 'sessions__id__set_events__session_id',
  );

  $$SetEventsTableProcessedTableManager get setEventsRefs {
    final manager = $$SetEventsTableTableManager(
      $_db,
      $_db.setEvents,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_setEventsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MuscleFeedbackEntriesTable, List<FeedbackRow>>
  _muscleFeedbackEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.muscleFeedbackEntries,
        aliasName: 'sessions__id__muscle_feedback_entries__session_id',
      );

  $$MuscleFeedbackEntriesTableProcessedTableManager
  get muscleFeedbackEntriesRefs {
    final manager = $$MuscleFeedbackEntriesTableTableManager(
      $_db,
      $_db.muscleFeedbackEntries,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _muscleFeedbackEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SessionsTableFilterComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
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

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> setEventsRefs(
    Expression<bool> Function($$SetEventsTableFilterComposer f) f,
  ) {
    final $$SetEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.setEvents,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetEventsTableFilterComposer(
            $db: $db,
            $table: $db.setEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> muscleFeedbackEntriesRefs(
    Expression<bool> Function($$MuscleFeedbackEntriesTableFilterComposer f) f,
  ) {
    final $$MuscleFeedbackEntriesTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.muscleFeedbackEntries,
          getReferencedColumn: (t) => t.sessionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$MuscleFeedbackEntriesTableFilterComposer(
                $db: $db,
                $table: $db.muscleFeedbackEntries,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  Expression<T> setEventsRefs<T extends Object>(
    Expression<T> Function($$SetEventsTableAnnotationComposer a) f,
  ) {
    final $$SetEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.setEvents,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.setEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> muscleFeedbackEntriesRefs<T extends Object>(
    Expression<T> Function($$MuscleFeedbackEntriesTableAnnotationComposer a) f,
  ) {
    final $$MuscleFeedbackEntriesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.muscleFeedbackEntries,
          getReferencedColumn: (t) => t.sessionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$MuscleFeedbackEntriesTableAnnotationComposer(
                $db: $db,
                $table: $db.muscleFeedbackEntries,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionsTable,
          SessionRow,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (SessionRow, $$SessionsTableReferences),
          SessionRow,
          PrefetchHooks Function({
            bool setEventsRefs,
            bool muscleFeedbackEntriesRefs,
          })
        > {
  $$SessionsTableTableManager(_$AppDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<DateTime> startedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SessionsCompanion(id: id, startedAt: startedAt, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required DateTime startedAt,
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                startedAt: startedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionsTable, SessionRow>(table),
                  $$SessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({setEventsRefs = false, muscleFeedbackEntriesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (setEventsRefs) db.setEvents,
                    if (muscleFeedbackEntriesRefs) db.muscleFeedbackEntries,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (setEventsRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionRow,
                          $SessionsTable,
                          SetEventRow,
                          $SetEventsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences
                              ._setEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).setEventsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (muscleFeedbackEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionRow,
                          $SessionsTable,
                          FeedbackRow,
                          $MuscleFeedbackEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences
                              ._muscleFeedbackEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).muscleFeedbackEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionsTable,
      SessionRow,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (SessionRow, $$SessionsTableReferences),
      SessionRow,
      PrefetchHooks Function({
        bool setEventsRefs,
        bool muscleFeedbackEntriesRefs,
      })
    >;
typedef $$SetEventsTableCreateCompanionBuilder = SetEventsCompanion Function({
  required String id,
  required String sessionId,
  required String exerciseId,
  required double loadKg,
  required int reps,
  Value<int?> rir,
  Value<bool> isWarmup,
  required DateTime performedAt,
  required DateTime recordedAt,
  Value<String?> supersedes,
  Value<bool> isDeletion,
  Value<int> rowid,
});
typedef $$SetEventsTableUpdateCompanionBuilder = SetEventsCompanion Function({
  Value<String> id,
  Value<String> sessionId,
  Value<String> exerciseId,
  Value<double> loadKg,
  Value<int> reps,
  Value<int?> rir,
  Value<bool> isWarmup,
  Value<DateTime> performedAt,
  Value<DateTime> recordedAt,
  Value<String?> supersedes,
  Value<bool> isDeletion,
  Value<int> rowid,
});

final class $$SetEventsTableReferences
    extends BaseReferences<_$AppDatabase, $SetEventsTable, SetEventRow> {
  $$SetEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.sessions.createAlias('set_events__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SetEventsTable _supersedesTable(_$AppDatabase db) =>
      db.setEvents.createAlias('set_events__supersedes__set_events__id');

  $$SetEventsTableProcessedTableManager? get supersedes {
    final $_column = $_itemColumn<String>('supersedes');
    if ($_column == null) return null;
    final manager = $$SetEventsTableTableManager(
      $_db,
      $_db.setEvents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_supersedesTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SetEventsTableFilterComposer
    extends Composer<_$AppDatabase, $SetEventsTable> {
  $$SetEventsTableFilterComposer({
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

  ColumnFilters<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get loadKg => $composableBuilder(
    column: $table.loadKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rir => $composableBuilder(
    column: $table.rir,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isWarmup => $composableBuilder(
    column: $table.isWarmup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get performedAt => $composableBuilder(
    column: $table.performedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeletion => $composableBuilder(
    column: $table.isDeletion,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SetEventsTableFilterComposer get supersedes {
    final $$SetEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supersedes,
      referencedTable: $db.setEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetEventsTableFilterComposer(
            $db: $db,
            $table: $db.setEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SetEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $SetEventsTable> {
  $$SetEventsTableOrderingComposer({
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

  ColumnOrderings<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get loadKg => $composableBuilder(
    column: $table.loadKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rir => $composableBuilder(
    column: $table.rir,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isWarmup => $composableBuilder(
    column: $table.isWarmup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get performedAt => $composableBuilder(
    column: $table.performedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeletion => $composableBuilder(
    column: $table.isDeletion,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SetEventsTableOrderingComposer get supersedes {
    final $$SetEventsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supersedes,
      referencedTable: $db.setEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetEventsTableOrderingComposer(
            $db: $db,
            $table: $db.setEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SetEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SetEventsTable> {
  $$SetEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => column,
  );

  GeneratedColumn<double> get loadKg =>
      $composableBuilder(column: $table.loadKg, builder: (column) => column);

  GeneratedColumn<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<int> get rir =>
      $composableBuilder(column: $table.rir, builder: (column) => column);

  GeneratedColumn<bool> get isWarmup =>
      $composableBuilder(column: $table.isWarmup, builder: (column) => column);

  GeneratedColumn<DateTime> get performedAt => $composableBuilder(
    column: $table.performedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeletion => $composableBuilder(
    column: $table.isDeletion,
    builder: (column) => column,
  );

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SetEventsTableAnnotationComposer get supersedes {
    final $$SetEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supersedes,
      referencedTable: $db.setEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SetEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.setEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SetEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SetEventsTable,
          SetEventRow,
          $$SetEventsTableFilterComposer,
          $$SetEventsTableOrderingComposer,
          $$SetEventsTableAnnotationComposer,
          $$SetEventsTableCreateCompanionBuilder,
          $$SetEventsTableUpdateCompanionBuilder,
          (SetEventRow, $$SetEventsTableReferences),
          SetEventRow,
          PrefetchHooks Function({bool sessionId, bool supersedes})
        > {
  $$SetEventsTableTableManager(_$AppDatabase db, $SetEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SetEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SetEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SetEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> exerciseId = const Value.absent(),
                Value<double> loadKg = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<int?> rir = const Value.absent(),
                Value<bool> isWarmup = const Value.absent(),
                Value<DateTime> performedAt = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
                Value<String?> supersedes = const Value.absent(),
                Value<bool> isDeletion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SetEventsCompanion(
                id: id,
                sessionId: sessionId,
                exerciseId: exerciseId,
                loadKg: loadKg,
                reps: reps,
                rir: rir,
                isWarmup: isWarmup,
                performedAt: performedAt,
                recordedAt: recordedAt,
                supersedes: supersedes,
                isDeletion: isDeletion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String exerciseId,
                required double loadKg,
                required int reps,
                Value<int?> rir = const Value.absent(),
                Value<bool> isWarmup = const Value.absent(),
                required DateTime performedAt,
                required DateTime recordedAt,
                Value<String?> supersedes = const Value.absent(),
                Value<bool> isDeletion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SetEventsCompanion.insert(
                id: id,
                sessionId: sessionId,
                exerciseId: exerciseId,
                loadKg: loadKg,
                reps: reps,
                rir: rir,
                isWarmup: isWarmup,
                performedAt: performedAt,
                recordedAt: recordedAt,
                supersedes: supersedes,
                isDeletion: isDeletion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SetEventsTable, SetEventRow>(table),
                  $$SetEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false, supersedes = false}) {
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
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$SetEventsTableReferences
                            ._sessionIdTable(db),
                        referencedColumn: $$SetEventsTableReferences
                            ._sessionIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (supersedes) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.supersedes,
                        referencedTable: $$SetEventsTableReferences
                            ._supersedesTable(db),
                        referencedColumn: $$SetEventsTableReferences
                            ._supersedesTable(db)
                            .id,
                      ) as T;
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

typedef $$SetEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SetEventsTable,
      SetEventRow,
      $$SetEventsTableFilterComposer,
      $$SetEventsTableOrderingComposer,
      $$SetEventsTableAnnotationComposer,
      $$SetEventsTableCreateCompanionBuilder,
      $$SetEventsTableUpdateCompanionBuilder,
      (SetEventRow, $$SetEventsTableReferences),
      SetEventRow,
      PrefetchHooks Function({bool sessionId, bool supersedes})
    >;
typedef $$WeightEntriesTableCreateCompanionBuilder =
    WeightEntriesCompanion Function({
      required String id,
      required DateTime measuredAt,
      required double kg,
      required WeightSource source,
      Value<String?> externalId,
      Value<int> rowid,
    });
typedef $$WeightEntriesTableUpdateCompanionBuilder =
    WeightEntriesCompanion Function({
      Value<String> id,
      Value<DateTime> measuredAt,
      Value<double> kg,
      Value<WeightSource> source,
      Value<String?> externalId,
      Value<int> rowid,
    });

class $$WeightEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $WeightEntriesTable> {
  $$WeightEntriesTableFilterComposer({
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

  ColumnFilters<DateTime> get measuredAt => $composableBuilder(
    column: $table.measuredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get kg => $composableBuilder(
    column: $table.kg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<WeightSource, WeightSource, String>
  get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WeightEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $WeightEntriesTable> {
  $$WeightEntriesTableOrderingComposer({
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

  ColumnOrderings<DateTime> get measuredAt => $composableBuilder(
    column: $table.measuredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get kg => $composableBuilder(
    column: $table.kg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WeightEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $WeightEntriesTable> {
  $$WeightEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get measuredAt => $composableBuilder(
    column: $table.measuredAt,
    builder: (column) => column,
  );

  GeneratedColumn<double> get kg =>
      $composableBuilder(column: $table.kg, builder: (column) => column);

  GeneratedColumnWithTypeConverter<WeightSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );
}

class $$WeightEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WeightEntriesTable,
          WeightRow,
          $$WeightEntriesTableFilterComposer,
          $$WeightEntriesTableOrderingComposer,
          $$WeightEntriesTableAnnotationComposer,
          $$WeightEntriesTableCreateCompanionBuilder,
          $$WeightEntriesTableUpdateCompanionBuilder,
          (
            WeightRow,
            BaseReferences<_$AppDatabase, $WeightEntriesTable, WeightRow>,
          ),
          WeightRow,
          PrefetchHooks Function()
        > {
  $$WeightEntriesTableTableManager(_$AppDatabase db, $WeightEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeightEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WeightEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WeightEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> measuredAt = const Value.absent(),
                Value<double> kg = const Value.absent(),
                Value<WeightSource> source = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WeightEntriesCompanion(
                id: id,
                measuredAt: measuredAt,
                kg: kg,
                source: source,
                externalId: externalId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime measuredAt,
                required double kg,
                required WeightSource source,
                Value<String?> externalId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WeightEntriesCompanion.insert(
                id: id,
                measuredAt: measuredAt,
                kg: kg,
                source: source,
                externalId: externalId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WeightEntriesTable, WeightRow>(table),
                  BaseReferences<_$AppDatabase, $WeightEntriesTable, WeightRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WeightEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WeightEntriesTable,
      WeightRow,
      $$WeightEntriesTableFilterComposer,
      $$WeightEntriesTableOrderingComposer,
      $$WeightEntriesTableAnnotationComposer,
      $$WeightEntriesTableCreateCompanionBuilder,
      $$WeightEntriesTableUpdateCompanionBuilder,
      (
        WeightRow,
        BaseReferences<_$AppDatabase, $WeightEntriesTable, WeightRow>,
      ),
      WeightRow,
      PrefetchHooks Function()
    >;
typedef $$IntakeEntriesTableCreateCompanionBuilder =
    IntakeEntriesCompanion Function({
      required String id,
      required DateTime eatenAt,
      required String label,
      required double kcal,
      required double proteinG,
      Value<int> rowid,
    });
typedef $$IntakeEntriesTableUpdateCompanionBuilder =
    IntakeEntriesCompanion Function({
      Value<String> id,
      Value<DateTime> eatenAt,
      Value<String> label,
      Value<double> kcal,
      Value<double> proteinG,
      Value<int> rowid,
    });

class $$IntakeEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $IntakeEntriesTable> {
  $$IntakeEntriesTableFilterComposer({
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

  ColumnFilters<DateTime> get eatenAt => $composableBuilder(
    column: $table.eatenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get kcal => $composableBuilder(
    column: $table.kcal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IntakeEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $IntakeEntriesTable> {
  $$IntakeEntriesTableOrderingComposer({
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

  ColumnOrderings<DateTime> get eatenAt => $composableBuilder(
    column: $table.eatenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get kcal => $composableBuilder(
    column: $table.kcal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IntakeEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $IntakeEntriesTable> {
  $$IntakeEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get eatenAt =>
      $composableBuilder(column: $table.eatenAt, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<double> get kcal =>
      $composableBuilder(column: $table.kcal, builder: (column) => column);

  GeneratedColumn<double> get proteinG =>
      $composableBuilder(column: $table.proteinG, builder: (column) => column);
}

class $$IntakeEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $IntakeEntriesTable,
          IntakeRow,
          $$IntakeEntriesTableFilterComposer,
          $$IntakeEntriesTableOrderingComposer,
          $$IntakeEntriesTableAnnotationComposer,
          $$IntakeEntriesTableCreateCompanionBuilder,
          $$IntakeEntriesTableUpdateCompanionBuilder,
          (
            IntakeRow,
            BaseReferences<_$AppDatabase, $IntakeEntriesTable, IntakeRow>,
          ),
          IntakeRow,
          PrefetchHooks Function()
        > {
  $$IntakeEntriesTableTableManager(_$AppDatabase db, $IntakeEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IntakeEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IntakeEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IntakeEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> eatenAt = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<double> kcal = const Value.absent(),
                Value<double> proteinG = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IntakeEntriesCompanion(
                id: id,
                eatenAt: eatenAt,
                label: label,
                kcal: kcal,
                proteinG: proteinG,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime eatenAt,
                required String label,
                required double kcal,
                required double proteinG,
                Value<int> rowid = const Value.absent(),
              }) => IntakeEntriesCompanion.insert(
                id: id,
                eatenAt: eatenAt,
                label: label,
                kcal: kcal,
                proteinG: proteinG,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IntakeEntriesTable, IntakeRow>(table),
                  BaseReferences<_$AppDatabase, $IntakeEntriesTable, IntakeRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IntakeEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $IntakeEntriesTable,
      IntakeRow,
      $$IntakeEntriesTableFilterComposer,
      $$IntakeEntriesTableOrderingComposer,
      $$IntakeEntriesTableAnnotationComposer,
      $$IntakeEntriesTableCreateCompanionBuilder,
      $$IntakeEntriesTableUpdateCompanionBuilder,
      (
        IntakeRow,
        BaseReferences<_$AppDatabase, $IntakeEntriesTable, IntakeRow>,
      ),
      IntakeRow,
      PrefetchHooks Function()
    >;
typedef $$UserProfileTableCreateCompanionBuilder =
    UserProfileCompanion Function({
      Value<int> id,
      required String sex,
      required int birthYear,
      required double heightCm,
      required double targetGainPct,
      required String equipment,
      required double handleKg,
      required String platesJson,
      Value<String> gymEquipment,
      Value<String> location,
    });
typedef $$UserProfileTableUpdateCompanionBuilder =
    UserProfileCompanion Function({
      Value<int> id,
      Value<String> sex,
      Value<int> birthYear,
      Value<double> heightCm,
      Value<double> targetGainPct,
      Value<String> equipment,
      Value<double> handleKg,
      Value<String> platesJson,
      Value<String> gymEquipment,
      Value<String> location,
    });

class $$UserProfileTableFilterComposer
    extends Composer<_$AppDatabase, $UserProfileTable> {
  $$UserProfileTableFilterComposer({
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

  ColumnFilters<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get birthYear => $composableBuilder(
    column: $table.birthYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get heightCm => $composableBuilder(
    column: $table.heightCm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get targetGainPct => $composableBuilder(
    column: $table.targetGainPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equipment => $composableBuilder(
    column: $table.equipment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get handleKg => $composableBuilder(
    column: $table.handleKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get platesJson => $composableBuilder(
    column: $table.platesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gymEquipment => $composableBuilder(
    column: $table.gymEquipment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserProfileTableOrderingComposer
    extends Composer<_$AppDatabase, $UserProfileTable> {
  $$UserProfileTableOrderingComposer({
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

  ColumnOrderings<String> get sex => $composableBuilder(
    column: $table.sex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get birthYear => $composableBuilder(
    column: $table.birthYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get heightCm => $composableBuilder(
    column: $table.heightCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get targetGainPct => $composableBuilder(
    column: $table.targetGainPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equipment => $composableBuilder(
    column: $table.equipment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get handleKg => $composableBuilder(
    column: $table.handleKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get platesJson => $composableBuilder(
    column: $table.platesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gymEquipment => $composableBuilder(
    column: $table.gymEquipment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserProfileTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserProfileTable> {
  $$UserProfileTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sex =>
      $composableBuilder(column: $table.sex, builder: (column) => column);

  GeneratedColumn<int> get birthYear =>
      $composableBuilder(column: $table.birthYear, builder: (column) => column);

  GeneratedColumn<double> get heightCm =>
      $composableBuilder(column: $table.heightCm, builder: (column) => column);

  GeneratedColumn<double> get targetGainPct => $composableBuilder(
    column: $table.targetGainPct,
    builder: (column) => column,
  );

  GeneratedColumn<String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => column);

  GeneratedColumn<double> get handleKg =>
      $composableBuilder(column: $table.handleKg, builder: (column) => column);

  GeneratedColumn<String> get platesJson => $composableBuilder(
    column: $table.platesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get gymEquipment => $composableBuilder(
    column: $table.gymEquipment,
    builder: (column) => column,
  );

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);
}

class $$UserProfileTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserProfileTable,
          ProfileRow,
          $$UserProfileTableFilterComposer,
          $$UserProfileTableOrderingComposer,
          $$UserProfileTableAnnotationComposer,
          $$UserProfileTableCreateCompanionBuilder,
          $$UserProfileTableUpdateCompanionBuilder,
          (
            ProfileRow,
            BaseReferences<_$AppDatabase, $UserProfileTable, ProfileRow>,
          ),
          ProfileRow,
          PrefetchHooks Function()
        > {
  $$UserProfileTableTableManager(_$AppDatabase db, $UserProfileTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserProfileTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserProfileTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserProfileTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sex = const Value.absent(),
                Value<int> birthYear = const Value.absent(),
                Value<double> heightCm = const Value.absent(),
                Value<double> targetGainPct = const Value.absent(),
                Value<String> equipment = const Value.absent(),
                Value<double> handleKg = const Value.absent(),
                Value<String> platesJson = const Value.absent(),
                Value<String> gymEquipment = const Value.absent(),
                Value<String> location = const Value.absent(),
              }) => UserProfileCompanion(
                id: id,
                sex: sex,
                birthYear: birthYear,
                heightCm: heightCm,
                targetGainPct: targetGainPct,
                equipment: equipment,
                handleKg: handleKg,
                platesJson: platesJson,
                gymEquipment: gymEquipment,
                location: location,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sex,
                required int birthYear,
                required double heightCm,
                required double targetGainPct,
                required String equipment,
                required double handleKg,
                required String platesJson,
                Value<String> gymEquipment = const Value.absent(),
                Value<String> location = const Value.absent(),
              }) => UserProfileCompanion.insert(
                id: id,
                sex: sex,
                birthYear: birthYear,
                heightCm: heightCm,
                targetGainPct: targetGainPct,
                equipment: equipment,
                handleKg: handleKg,
                platesJson: platesJson,
                gymEquipment: gymEquipment,
                location: location,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserProfileTable, ProfileRow>(table),
                  BaseReferences<_$AppDatabase, $UserProfileTable, ProfileRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserProfileTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserProfileTable,
      ProfileRow,
      $$UserProfileTableFilterComposer,
      $$UserProfileTableOrderingComposer,
      $$UserProfileTableAnnotationComposer,
      $$UserProfileTableCreateCompanionBuilder,
      $$UserProfileTableUpdateCompanionBuilder,
      (
        ProfileRow,
        BaseReferences<_$AppDatabase, $UserProfileTable, ProfileRow>,
      ),
      ProfileRow,
      PrefetchHooks Function()
    >;
typedef $$TrainingPlanTableCreateCompanionBuilder =
    TrainingPlanCompanion Function({
      Value<int> id,
      required String splitId,
      required String level,
      required String weekdays,
      required DateTime blockStart,
      Value<String> priorities,
      Value<int?> sessionMinutes,
      Value<String> joints,
      Value<String> favorites,
      Value<String> banned,
      Value<String> recoveryProfile,
    });
typedef $$TrainingPlanTableUpdateCompanionBuilder =
    TrainingPlanCompanion Function({
      Value<int> id,
      Value<String> splitId,
      Value<String> level,
      Value<String> weekdays,
      Value<DateTime> blockStart,
      Value<String> priorities,
      Value<int?> sessionMinutes,
      Value<String> joints,
      Value<String> favorites,
      Value<String> banned,
      Value<String> recoveryProfile,
    });

class $$TrainingPlanTableFilterComposer
    extends Composer<_$AppDatabase, $TrainingPlanTable> {
  $$TrainingPlanTableFilterComposer({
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

  ColumnFilters<String> get splitId => $composableBuilder(
    column: $table.splitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get blockStart => $composableBuilder(
    column: $table.blockStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priorities => $composableBuilder(
    column: $table.priorities,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sessionMinutes => $composableBuilder(
    column: $table.sessionMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get joints => $composableBuilder(
    column: $table.joints,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get favorites => $composableBuilder(
    column: $table.favorites,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get banned => $composableBuilder(
    column: $table.banned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recoveryProfile => $composableBuilder(
    column: $table.recoveryProfile,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrainingPlanTableOrderingComposer
    extends Composer<_$AppDatabase, $TrainingPlanTable> {
  $$TrainingPlanTableOrderingComposer({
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

  ColumnOrderings<String> get splitId => $composableBuilder(
    column: $table.splitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get blockStart => $composableBuilder(
    column: $table.blockStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priorities => $composableBuilder(
    column: $table.priorities,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sessionMinutes => $composableBuilder(
    column: $table.sessionMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get joints => $composableBuilder(
    column: $table.joints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get favorites => $composableBuilder(
    column: $table.favorites,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get banned => $composableBuilder(
    column: $table.banned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recoveryProfile => $composableBuilder(
    column: $table.recoveryProfile,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrainingPlanTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrainingPlanTable> {
  $$TrainingPlanTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get splitId =>
      $composableBuilder(column: $table.splitId, builder: (column) => column);

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<String> get weekdays =>
      $composableBuilder(column: $table.weekdays, builder: (column) => column);

  GeneratedColumn<DateTime> get blockStart => $composableBuilder(
    column: $table.blockStart,
    builder: (column) => column,
  );

  GeneratedColumn<String> get priorities => $composableBuilder(
    column: $table.priorities,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sessionMinutes => $composableBuilder(
    column: $table.sessionMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get joints =>
      $composableBuilder(column: $table.joints, builder: (column) => column);

  GeneratedColumn<String> get favorites =>
      $composableBuilder(column: $table.favorites, builder: (column) => column);

  GeneratedColumn<String> get banned =>
      $composableBuilder(column: $table.banned, builder: (column) => column);

  GeneratedColumn<String> get recoveryProfile => $composableBuilder(
    column: $table.recoveryProfile,
    builder: (column) => column,
  );
}

class $$TrainingPlanTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrainingPlanTable,
          PlanRow,
          $$TrainingPlanTableFilterComposer,
          $$TrainingPlanTableOrderingComposer,
          $$TrainingPlanTableAnnotationComposer,
          $$TrainingPlanTableCreateCompanionBuilder,
          $$TrainingPlanTableUpdateCompanionBuilder,
          (PlanRow, BaseReferences<_$AppDatabase, $TrainingPlanTable, PlanRow>),
          PlanRow,
          PrefetchHooks Function()
        > {
  $$TrainingPlanTableTableManager(_$AppDatabase db, $TrainingPlanTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrainingPlanTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrainingPlanTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrainingPlanTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> splitId = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<String> weekdays = const Value.absent(),
                Value<DateTime> blockStart = const Value.absent(),
                Value<String> priorities = const Value.absent(),
                Value<int?> sessionMinutes = const Value.absent(),
                Value<String> joints = const Value.absent(),
                Value<String> favorites = const Value.absent(),
                Value<String> banned = const Value.absent(),
                Value<String> recoveryProfile = const Value.absent(),
              }) => TrainingPlanCompanion(
                id: id,
                splitId: splitId,
                level: level,
                weekdays: weekdays,
                blockStart: blockStart,
                priorities: priorities,
                sessionMinutes: sessionMinutes,
                joints: joints,
                favorites: favorites,
                banned: banned,
                recoveryProfile: recoveryProfile,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String splitId,
                required String level,
                required String weekdays,
                required DateTime blockStart,
                Value<String> priorities = const Value.absent(),
                Value<int?> sessionMinutes = const Value.absent(),
                Value<String> joints = const Value.absent(),
                Value<String> favorites = const Value.absent(),
                Value<String> banned = const Value.absent(),
                Value<String> recoveryProfile = const Value.absent(),
              }) => TrainingPlanCompanion.insert(
                id: id,
                splitId: splitId,
                level: level,
                weekdays: weekdays,
                blockStart: blockStart,
                priorities: priorities,
                sessionMinutes: sessionMinutes,
                joints: joints,
                favorites: favorites,
                banned: banned,
                recoveryProfile: recoveryProfile,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrainingPlanTable, PlanRow>(table),
                  BaseReferences<_$AppDatabase, $TrainingPlanTable, PlanRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrainingPlanTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrainingPlanTable,
      PlanRow,
      $$TrainingPlanTableFilterComposer,
      $$TrainingPlanTableOrderingComposer,
      $$TrainingPlanTableAnnotationComposer,
      $$TrainingPlanTableCreateCompanionBuilder,
      $$TrainingPlanTableUpdateCompanionBuilder,
      (PlanRow, BaseReferences<_$AppDatabase, $TrainingPlanTable, PlanRow>),
      PlanRow,
      PrefetchHooks Function()
    >;
typedef $$CheckinsTableCreateCompanionBuilder = CheckinsCompanion Function({
  required String day,
  required int sleep,
  required int energy,
  required int soreness,
  required int joints,
  required DateTime recordedAt,
  Value<int> rowid,
});
typedef $$CheckinsTableUpdateCompanionBuilder = CheckinsCompanion Function({
  Value<String> day,
  Value<int> sleep,
  Value<int> energy,
  Value<int> soreness,
  Value<int> joints,
  Value<DateTime> recordedAt,
  Value<int> rowid,
});

class $$CheckinsTableFilterComposer
    extends Composer<_$AppDatabase, $CheckinsTable> {
  $$CheckinsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sleep => $composableBuilder(
    column: $table.sleep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get energy => $composableBuilder(
    column: $table.energy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get soreness => $composableBuilder(
    column: $table.soreness,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get joints => $composableBuilder(
    column: $table.joints,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckinsTableOrderingComposer
    extends Composer<_$AppDatabase, $CheckinsTable> {
  $$CheckinsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sleep => $composableBuilder(
    column: $table.sleep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get energy => $composableBuilder(
    column: $table.energy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get soreness => $composableBuilder(
    column: $table.soreness,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get joints => $composableBuilder(
    column: $table.joints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckinsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CheckinsTable> {
  $$CheckinsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get sleep =>
      $composableBuilder(column: $table.sleep, builder: (column) => column);

  GeneratedColumn<int> get energy =>
      $composableBuilder(column: $table.energy, builder: (column) => column);

  GeneratedColumn<int> get soreness =>
      $composableBuilder(column: $table.soreness, builder: (column) => column);

  GeneratedColumn<int> get joints =>
      $composableBuilder(column: $table.joints, builder: (column) => column);

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );
}

class $$CheckinsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CheckinsTable,
          CheckinRow,
          $$CheckinsTableFilterComposer,
          $$CheckinsTableOrderingComposer,
          $$CheckinsTableAnnotationComposer,
          $$CheckinsTableCreateCompanionBuilder,
          $$CheckinsTableUpdateCompanionBuilder,
          (
            CheckinRow,
            BaseReferences<_$AppDatabase, $CheckinsTable, CheckinRow>,
          ),
          CheckinRow,
          PrefetchHooks Function()
        > {
  $$CheckinsTableTableManager(_$AppDatabase db, $CheckinsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckinsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckinsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckinsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<int> sleep = const Value.absent(),
                Value<int> energy = const Value.absent(),
                Value<int> soreness = const Value.absent(),
                Value<int> joints = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckinsCompanion(
                day: day,
                sleep: sleep,
                energy: energy,
                soreness: soreness,
                joints: joints,
                recordedAt: recordedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String day,
                required int sleep,
                required int energy,
                required int soreness,
                required int joints,
                required DateTime recordedAt,
                Value<int> rowid = const Value.absent(),
              }) => CheckinsCompanion.insert(
                day: day,
                sleep: sleep,
                energy: energy,
                soreness: soreness,
                joints: joints,
                recordedAt: recordedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CheckinsTable, CheckinRow>(table),
                  BaseReferences<_$AppDatabase, $CheckinsTable, CheckinRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CheckinsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CheckinsTable,
      CheckinRow,
      $$CheckinsTableFilterComposer,
      $$CheckinsTableOrderingComposer,
      $$CheckinsTableAnnotationComposer,
      $$CheckinsTableCreateCompanionBuilder,
      $$CheckinsTableUpdateCompanionBuilder,
      (CheckinRow, BaseReferences<_$AppDatabase, $CheckinsTable, CheckinRow>),
      CheckinRow,
      PrefetchHooks Function()
    >;
typedef $$BodyMeasurementsTableCreateCompanionBuilder =
    BodyMeasurementsCompanion Function({
      required String id,
      required DateTime measuredAt,
      Value<double?> waistCm,
      Value<double?> armCm,
      Value<double?> chestCm,
      Value<double?> thighCm,
      Value<int> rowid,
    });
typedef $$BodyMeasurementsTableUpdateCompanionBuilder =
    BodyMeasurementsCompanion Function({
      Value<String> id,
      Value<DateTime> measuredAt,
      Value<double?> waistCm,
      Value<double?> armCm,
      Value<double?> chestCm,
      Value<double?> thighCm,
      Value<int> rowid,
    });

class $$BodyMeasurementsTableFilterComposer
    extends Composer<_$AppDatabase, $BodyMeasurementsTable> {
  $$BodyMeasurementsTableFilterComposer({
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

  ColumnFilters<DateTime> get measuredAt => $composableBuilder(
    column: $table.measuredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get waistCm => $composableBuilder(
    column: $table.waistCm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get armCm => $composableBuilder(
    column: $table.armCm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get chestCm => $composableBuilder(
    column: $table.chestCm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get thighCm => $composableBuilder(
    column: $table.thighCm,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BodyMeasurementsTableOrderingComposer
    extends Composer<_$AppDatabase, $BodyMeasurementsTable> {
  $$BodyMeasurementsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get measuredAt => $composableBuilder(
    column: $table.measuredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get waistCm => $composableBuilder(
    column: $table.waistCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get armCm => $composableBuilder(
    column: $table.armCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get chestCm => $composableBuilder(
    column: $table.chestCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get thighCm => $composableBuilder(
    column: $table.thighCm,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BodyMeasurementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BodyMeasurementsTable> {
  $$BodyMeasurementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get measuredAt => $composableBuilder(
    column: $table.measuredAt,
    builder: (column) => column,
  );

  GeneratedColumn<double> get waistCm =>
      $composableBuilder(column: $table.waistCm, builder: (column) => column);

  GeneratedColumn<double> get armCm =>
      $composableBuilder(column: $table.armCm, builder: (column) => column);

  GeneratedColumn<double> get chestCm =>
      $composableBuilder(column: $table.chestCm, builder: (column) => column);

  GeneratedColumn<double> get thighCm =>
      $composableBuilder(column: $table.thighCm, builder: (column) => column);
}

class $$BodyMeasurementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BodyMeasurementsTable,
          MeasurementRow,
          $$BodyMeasurementsTableFilterComposer,
          $$BodyMeasurementsTableOrderingComposer,
          $$BodyMeasurementsTableAnnotationComposer,
          $$BodyMeasurementsTableCreateCompanionBuilder,
          $$BodyMeasurementsTableUpdateCompanionBuilder,
          (
            MeasurementRow,
            BaseReferences<
              _$AppDatabase,
              $BodyMeasurementsTable,
              MeasurementRow
            >,
          ),
          MeasurementRow,
          PrefetchHooks Function()
        > {
  $$BodyMeasurementsTableTableManager(
    _$AppDatabase db,
    $BodyMeasurementsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BodyMeasurementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BodyMeasurementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BodyMeasurementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> measuredAt = const Value.absent(),
                Value<double?> waistCm = const Value.absent(),
                Value<double?> armCm = const Value.absent(),
                Value<double?> chestCm = const Value.absent(),
                Value<double?> thighCm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BodyMeasurementsCompanion(
                id: id,
                measuredAt: measuredAt,
                waistCm: waistCm,
                armCm: armCm,
                chestCm: chestCm,
                thighCm: thighCm,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime measuredAt,
                Value<double?> waistCm = const Value.absent(),
                Value<double?> armCm = const Value.absent(),
                Value<double?> chestCm = const Value.absent(),
                Value<double?> thighCm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BodyMeasurementsCompanion.insert(
                id: id,
                measuredAt: measuredAt,
                waistCm: waistCm,
                armCm: armCm,
                chestCm: chestCm,
                thighCm: thighCm,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BodyMeasurementsTable, MeasurementRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BodyMeasurementsTable,
                    MeasurementRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BodyMeasurementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BodyMeasurementsTable,
      MeasurementRow,
      $$BodyMeasurementsTableFilterComposer,
      $$BodyMeasurementsTableOrderingComposer,
      $$BodyMeasurementsTableAnnotationComposer,
      $$BodyMeasurementsTableCreateCompanionBuilder,
      $$BodyMeasurementsTableUpdateCompanionBuilder,
      (
        MeasurementRow,
        BaseReferences<_$AppDatabase, $BodyMeasurementsTable, MeasurementRow>,
      ),
      MeasurementRow,
      PrefetchHooks Function()
    >;
typedef $$ProgressPhotosTableCreateCompanionBuilder =
    ProgressPhotosCompanion Function({
      required String id,
      required DateTime takenAt,
      required String pose,
      required Uint8List png,
      Value<int> rowid,
    });
typedef $$ProgressPhotosTableUpdateCompanionBuilder =
    ProgressPhotosCompanion Function({
      Value<String> id,
      Value<DateTime> takenAt,
      Value<String> pose,
      Value<Uint8List> png,
      Value<int> rowid,
    });

class $$ProgressPhotosTableFilterComposer
    extends Composer<_$AppDatabase, $ProgressPhotosTable> {
  $$ProgressPhotosTableFilterComposer({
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

  ColumnFilters<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pose => $composableBuilder(
    column: $table.pose,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get png => $composableBuilder(
    column: $table.png,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProgressPhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $ProgressPhotosTable> {
  $$ProgressPhotosTableOrderingComposer({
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

  ColumnOrderings<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pose => $composableBuilder(
    column: $table.pose,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get png => $composableBuilder(
    column: $table.png,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProgressPhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProgressPhotosTable> {
  $$ProgressPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  GeneratedColumn<String> get pose =>
      $composableBuilder(column: $table.pose, builder: (column) => column);

  GeneratedColumn<Uint8List> get png =>
      $composableBuilder(column: $table.png, builder: (column) => column);
}

class $$ProgressPhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProgressPhotosTable,
          PhotoRow,
          $$ProgressPhotosTableFilterComposer,
          $$ProgressPhotosTableOrderingComposer,
          $$ProgressPhotosTableAnnotationComposer,
          $$ProgressPhotosTableCreateCompanionBuilder,
          $$ProgressPhotosTableUpdateCompanionBuilder,
          (
            PhotoRow,
            BaseReferences<_$AppDatabase, $ProgressPhotosTable, PhotoRow>,
          ),
          PhotoRow,
          PrefetchHooks Function()
        > {
  $$ProgressPhotosTableTableManager(
    _$AppDatabase db,
    $ProgressPhotosTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProgressPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProgressPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProgressPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> takenAt = const Value.absent(),
                Value<String> pose = const Value.absent(),
                Value<Uint8List> png = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProgressPhotosCompanion(
                id: id,
                takenAt: takenAt,
                pose: pose,
                png: png,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime takenAt,
                required String pose,
                required Uint8List png,
                Value<int> rowid = const Value.absent(),
              }) => ProgressPhotosCompanion.insert(
                id: id,
                takenAt: takenAt,
                pose: pose,
                png: png,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProgressPhotosTable, PhotoRow>(table),
                  BaseReferences<_$AppDatabase, $ProgressPhotosTable, PhotoRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProgressPhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProgressPhotosTable,
      PhotoRow,
      $$ProgressPhotosTableFilterComposer,
      $$ProgressPhotosTableOrderingComposer,
      $$ProgressPhotosTableAnnotationComposer,
      $$ProgressPhotosTableCreateCompanionBuilder,
      $$ProgressPhotosTableUpdateCompanionBuilder,
      (PhotoRow, BaseReferences<_$AppDatabase, $ProgressPhotosTable, PhotoRow>),
      PhotoRow,
      PrefetchHooks Function()
    >;
typedef $$MuscleFeedbackEntriesTableCreateCompanionBuilder =
    MuscleFeedbackEntriesCompanion Function({
      required String sessionId,
      required String muscle,
      required int pump,
      required int recovery,
      required int performance,
      required DateTime recordedAt,
      Value<int> rowid,
    });
typedef $$MuscleFeedbackEntriesTableUpdateCompanionBuilder =
    MuscleFeedbackEntriesCompanion Function({
      Value<String> sessionId,
      Value<String> muscle,
      Value<int> pump,
      Value<int> recovery,
      Value<int> performance,
      Value<DateTime> recordedAt,
      Value<int> rowid,
    });

final class $$MuscleFeedbackEntriesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $MuscleFeedbackEntriesTable,
          FeedbackRow
        > {
  $$MuscleFeedbackEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionsTable _sessionIdTable(_$AppDatabase db) => db.sessions
      .createAlias('muscle_feedback_entries__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MuscleFeedbackEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $MuscleFeedbackEntriesTable> {
  $$MuscleFeedbackEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get muscle => $composableBuilder(
    column: $table.muscle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pump => $composableBuilder(
    column: $table.pump,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recovery => $composableBuilder(
    column: $table.recovery,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get performance => $composableBuilder(
    column: $table.performance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MuscleFeedbackEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $MuscleFeedbackEntriesTable> {
  $$MuscleFeedbackEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get muscle => $composableBuilder(
    column: $table.muscle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pump => $composableBuilder(
    column: $table.pump,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recovery => $composableBuilder(
    column: $table.recovery,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get performance => $composableBuilder(
    column: $table.performance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MuscleFeedbackEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MuscleFeedbackEntriesTable> {
  $$MuscleFeedbackEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => column);

  GeneratedColumn<int> get pump =>
      $composableBuilder(column: $table.pump, builder: (column) => column);

  GeneratedColumn<int> get recovery =>
      $composableBuilder(column: $table.recovery, builder: (column) => column);

  GeneratedColumn<int> get performance => $composableBuilder(
    column: $table.performance,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MuscleFeedbackEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MuscleFeedbackEntriesTable,
          FeedbackRow,
          $$MuscleFeedbackEntriesTableFilterComposer,
          $$MuscleFeedbackEntriesTableOrderingComposer,
          $$MuscleFeedbackEntriesTableAnnotationComposer,
          $$MuscleFeedbackEntriesTableCreateCompanionBuilder,
          $$MuscleFeedbackEntriesTableUpdateCompanionBuilder,
          (FeedbackRow, $$MuscleFeedbackEntriesTableReferences),
          FeedbackRow,
          PrefetchHooks Function({bool sessionId})
        > {
  $$MuscleFeedbackEntriesTableTableManager(
    _$AppDatabase db,
    $MuscleFeedbackEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MuscleFeedbackEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$MuscleFeedbackEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MuscleFeedbackEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String> muscle = const Value.absent(),
                Value<int> pump = const Value.absent(),
                Value<int> recovery = const Value.absent(),
                Value<int> performance = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MuscleFeedbackEntriesCompanion(
                sessionId: sessionId,
                muscle: muscle,
                pump: pump,
                recovery: recovery,
                performance: performance,
                recordedAt: recordedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required String muscle,
                required int pump,
                required int recovery,
                required int performance,
                required DateTime recordedAt,
                Value<int> rowid = const Value.absent(),
              }) => MuscleFeedbackEntriesCompanion.insert(
                sessionId: sessionId,
                muscle: muscle,
                pump: pump,
                recovery: recovery,
                performance: performance,
                recordedAt: recordedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MuscleFeedbackEntriesTable, FeedbackRow>(table),
                  $$MuscleFeedbackEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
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
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$MuscleFeedbackEntriesTableReferences
                            ._sessionIdTable(db),
                        referencedColumn: $$MuscleFeedbackEntriesTableReferences
                            ._sessionIdTable(db)
                            .id,
                      ) as T;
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

typedef $$MuscleFeedbackEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MuscleFeedbackEntriesTable,
      FeedbackRow,
      $$MuscleFeedbackEntriesTableFilterComposer,
      $$MuscleFeedbackEntriesTableOrderingComposer,
      $$MuscleFeedbackEntriesTableAnnotationComposer,
      $$MuscleFeedbackEntriesTableCreateCompanionBuilder,
      $$MuscleFeedbackEntriesTableUpdateCompanionBuilder,
      (FeedbackRow, $$MuscleFeedbackEntriesTableReferences),
      FeedbackRow,
      PrefetchHooks Function({bool sessionId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$SetEventsTableTableManager get setEvents =>
      $$SetEventsTableTableManager(_db, _db.setEvents);
  $$WeightEntriesTableTableManager get weightEntries =>
      $$WeightEntriesTableTableManager(_db, _db.weightEntries);
  $$IntakeEntriesTableTableManager get intakeEntries =>
      $$IntakeEntriesTableTableManager(_db, _db.intakeEntries);
  $$UserProfileTableTableManager get userProfile =>
      $$UserProfileTableTableManager(_db, _db.userProfile);
  $$TrainingPlanTableTableManager get trainingPlan =>
      $$TrainingPlanTableTableManager(_db, _db.trainingPlan);
  $$CheckinsTableTableManager get checkins =>
      $$CheckinsTableTableManager(_db, _db.checkins);
  $$BodyMeasurementsTableTableManager get bodyMeasurements =>
      $$BodyMeasurementsTableTableManager(_db, _db.bodyMeasurements);
  $$ProgressPhotosTableTableManager get progressPhotos =>
      $$ProgressPhotosTableTableManager(_db, _db.progressPhotos);
  $$MuscleFeedbackEntriesTableTableManager get muscleFeedbackEntries =>
      $$MuscleFeedbackEntriesTableTableManager(_db, _db.muscleFeedbackEntries);
}
