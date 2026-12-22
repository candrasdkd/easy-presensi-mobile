// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $JamaahTable extends Jamaah with TableInfo<$JamaahTable, JamaahRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JamaahTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kodeMeta = const VerificationMeta('kode');
  @override
  late final GeneratedColumn<String> kode = GeneratedColumn<String>(
    'kode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _idSensusMeta = const VerificationMeta(
    'idSensus',
  );
  @override
  late final GeneratedColumn<String> idSensus = GeneratedColumn<String>(
    'id_sensus',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _namaMeta = const VerificationMeta('nama');
  @override
  late final GeneratedColumn<String> nama = GeneratedColumn<String>(
    'nama',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _namaPanggilanMeta = const VerificationMeta(
    'namaPanggilan',
  );
  @override
  late final GeneratedColumn<String> namaPanggilan = GeneratedColumn<String>(
    'nama_panggilan',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jenisKelaminMeta = const VerificationMeta(
    'jenisKelamin',
  );
  @override
  late final GeneratedColumn<String> jenisKelamin = GeneratedColumn<String>(
    'jenis_kelamin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noHpMeta = const VerificationMeta('noHp');
  @override
  late final GeneratedColumn<String> noHp = GeneratedColumn<String>(
    'no_hp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kelompokMeta = const VerificationMeta(
    'kelompok',
  );
  @override
  late final GeneratedColumn<String> kelompok = GeneratedColumn<String>(
    'kelompok',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jenjangMeta = const VerificationMeta(
    'jenjang',
  );
  @override
  late final GeneratedColumn<String> jenjang = GeneratedColumn<String>(
    'jenjang',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _setujuBiometrikMeta = const VerificationMeta(
    'setujuBiometrik',
  );
  @override
  late final GeneratedColumn<bool> setujuBiometrik = GeneratedColumn<bool>(
    'setuju_biometrik',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("setuju_biometrik" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusUploadMeta = const VerificationMeta(
    'statusUpload',
  );
  @override
  late final GeneratedColumn<int> statusUpload = GeneratedColumn<int>(
    'status_upload',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kode,
    idSensus,
    nama,
    namaPanggilan,
    jenisKelamin,
    noHp,
    kelompok,
    jenjang,
    setujuBiometrik,
    deleted,
    updatedAt,
    statusUpload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'jamaah';
  @override
  VerificationContext validateIntegrity(
    Insertable<JamaahRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kode')) {
      context.handle(
        _kodeMeta,
        kode.isAcceptableOrUnknown(data['kode']!, _kodeMeta),
      );
    }
    if (data.containsKey('id_sensus')) {
      context.handle(
        _idSensusMeta,
        idSensus.isAcceptableOrUnknown(data['id_sensus']!, _idSensusMeta),
      );
    }
    if (data.containsKey('nama')) {
      context.handle(
        _namaMeta,
        nama.isAcceptableOrUnknown(data['nama']!, _namaMeta),
      );
    } else if (isInserting) {
      context.missing(_namaMeta);
    }
    if (data.containsKey('nama_panggilan')) {
      context.handle(
        _namaPanggilanMeta,
        namaPanggilan.isAcceptableOrUnknown(
          data['nama_panggilan']!,
          _namaPanggilanMeta,
        ),
      );
    }
    if (data.containsKey('jenis_kelamin')) {
      context.handle(
        _jenisKelaminMeta,
        jenisKelamin.isAcceptableOrUnknown(
          data['jenis_kelamin']!,
          _jenisKelaminMeta,
        ),
      );
    }
    if (data.containsKey('no_hp')) {
      context.handle(
        _noHpMeta,
        noHp.isAcceptableOrUnknown(data['no_hp']!, _noHpMeta),
      );
    }
    if (data.containsKey('kelompok')) {
      context.handle(
        _kelompokMeta,
        kelompok.isAcceptableOrUnknown(data['kelompok']!, _kelompokMeta),
      );
    }
    if (data.containsKey('jenjang')) {
      context.handle(
        _jenjangMeta,
        jenjang.isAcceptableOrUnknown(data['jenjang']!, _jenjangMeta),
      );
    }
    if (data.containsKey('setuju_biometrik')) {
      context.handle(
        _setujuBiometrikMeta,
        setujuBiometrik.isAcceptableOrUnknown(
          data['setuju_biometrik']!,
          _setujuBiometrikMeta,
        ),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('status_upload')) {
      context.handle(
        _statusUploadMeta,
        statusUpload.isAcceptableOrUnknown(
          data['status_upload']!,
          _statusUploadMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JamaahRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JamaahRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kode'],
      ),
      idSensus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_sensus'],
      ),
      nama: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nama'],
      )!,
      namaPanggilan: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nama_panggilan'],
      ),
      jenisKelamin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jenis_kelamin'],
      ),
      noHp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}no_hp'],
      ),
      kelompok: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kelompok'],
      ),
      jenjang: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jenjang'],
      ),
      setujuBiometrik: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}setuju_biometrik'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      statusUpload: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status_upload'],
      )!,
    );
  }

  @override
  $JamaahTable createAlias(String alias) {
    return $JamaahTable(attachedDatabase, alias);
  }
}

class JamaahRow extends DataClass implements Insertable<JamaahRow> {
  final String id;
  final String? kode;

  /// ID jamaah di aplikasi sensus (EasySabil). Tetap walau nama diganti,
  /// jadi dipakai untuk mencocokkan saat impor ulang. Unik lewat indeks
  /// `jamaah_id_sensus` (dibuat di migrasi).
  final String? idSensus;
  final String nama;

  /// Nama panggilan (dari sensus). Kosong = sama dengan [nama].
  final String? namaPanggilan;
  final String? jenisKelamin;
  final String? noHp;
  final String? kelompok;
  final String? jenjang;
  final bool setujuBiometrik;
  final bool deleted;
  final DateTime updatedAt;
  final int statusUpload;
  const JamaahRow({
    required this.id,
    this.kode,
    this.idSensus,
    required this.nama,
    this.namaPanggilan,
    this.jenisKelamin,
    this.noHp,
    this.kelompok,
    this.jenjang,
    required this.setujuBiometrik,
    required this.deleted,
    required this.updatedAt,
    required this.statusUpload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || kode != null) {
      map['kode'] = Variable<String>(kode);
    }
    if (!nullToAbsent || idSensus != null) {
      map['id_sensus'] = Variable<String>(idSensus);
    }
    map['nama'] = Variable<String>(nama);
    if (!nullToAbsent || namaPanggilan != null) {
      map['nama_panggilan'] = Variable<String>(namaPanggilan);
    }
    if (!nullToAbsent || jenisKelamin != null) {
      map['jenis_kelamin'] = Variable<String>(jenisKelamin);
    }
    if (!nullToAbsent || noHp != null) {
      map['no_hp'] = Variable<String>(noHp);
    }
    if (!nullToAbsent || kelompok != null) {
      map['kelompok'] = Variable<String>(kelompok);
    }
    if (!nullToAbsent || jenjang != null) {
      map['jenjang'] = Variable<String>(jenjang);
    }
    map['setuju_biometrik'] = Variable<bool>(setujuBiometrik);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['status_upload'] = Variable<int>(statusUpload);
    return map;
  }

  JamaahCompanion toCompanion(bool nullToAbsent) {
    return JamaahCompanion(
      id: Value(id),
      kode: kode == null && nullToAbsent ? const Value.absent() : Value(kode),
      idSensus: idSensus == null && nullToAbsent
          ? const Value.absent()
          : Value(idSensus),
      nama: Value(nama),
      namaPanggilan: namaPanggilan == null && nullToAbsent
          ? const Value.absent()
          : Value(namaPanggilan),
      jenisKelamin: jenisKelamin == null && nullToAbsent
          ? const Value.absent()
          : Value(jenisKelamin),
      noHp: noHp == null && nullToAbsent ? const Value.absent() : Value(noHp),
      kelompok: kelompok == null && nullToAbsent
          ? const Value.absent()
          : Value(kelompok),
      jenjang: jenjang == null && nullToAbsent
          ? const Value.absent()
          : Value(jenjang),
      setujuBiometrik: Value(setujuBiometrik),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      statusUpload: Value(statusUpload),
    );
  }

  factory JamaahRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JamaahRow(
      id: serializer.fromJson<String>(json['id']),
      kode: serializer.fromJson<String?>(json['kode']),
      idSensus: serializer.fromJson<String?>(json['idSensus']),
      nama: serializer.fromJson<String>(json['nama']),
      namaPanggilan: serializer.fromJson<String?>(json['namaPanggilan']),
      jenisKelamin: serializer.fromJson<String?>(json['jenisKelamin']),
      noHp: serializer.fromJson<String?>(json['noHp']),
      kelompok: serializer.fromJson<String?>(json['kelompok']),
      jenjang: serializer.fromJson<String?>(json['jenjang']),
      setujuBiometrik: serializer.fromJson<bool>(json['setujuBiometrik']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      statusUpload: serializer.fromJson<int>(json['statusUpload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kode': serializer.toJson<String?>(kode),
      'idSensus': serializer.toJson<String?>(idSensus),
      'nama': serializer.toJson<String>(nama),
      'namaPanggilan': serializer.toJson<String?>(namaPanggilan),
      'jenisKelamin': serializer.toJson<String?>(jenisKelamin),
      'noHp': serializer.toJson<String?>(noHp),
      'kelompok': serializer.toJson<String?>(kelompok),
      'jenjang': serializer.toJson<String?>(jenjang),
      'setujuBiometrik': serializer.toJson<bool>(setujuBiometrik),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'statusUpload': serializer.toJson<int>(statusUpload),
    };
  }

  JamaahRow copyWith({
    String? id,
    Value<String?> kode = const Value.absent(),
    Value<String?> idSensus = const Value.absent(),
    String? nama,
    Value<String?> namaPanggilan = const Value.absent(),
    Value<String?> jenisKelamin = const Value.absent(),
    Value<String?> noHp = const Value.absent(),
    Value<String?> kelompok = const Value.absent(),
    Value<String?> jenjang = const Value.absent(),
    bool? setujuBiometrik,
    bool? deleted,
    DateTime? updatedAt,
    int? statusUpload,
  }) => JamaahRow(
    id: id ?? this.id,
    kode: kode.present ? kode.value : this.kode,
    idSensus: idSensus.present ? idSensus.value : this.idSensus,
    nama: nama ?? this.nama,
    namaPanggilan: namaPanggilan.present
        ? namaPanggilan.value
        : this.namaPanggilan,
    jenisKelamin: jenisKelamin.present ? jenisKelamin.value : this.jenisKelamin,
    noHp: noHp.present ? noHp.value : this.noHp,
    kelompok: kelompok.present ? kelompok.value : this.kelompok,
    jenjang: jenjang.present ? jenjang.value : this.jenjang,
    setujuBiometrik: setujuBiometrik ?? this.setujuBiometrik,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    statusUpload: statusUpload ?? this.statusUpload,
  );
  JamaahRow copyWithCompanion(JamaahCompanion data) {
    return JamaahRow(
      id: data.id.present ? data.id.value : this.id,
      kode: data.kode.present ? data.kode.value : this.kode,
      idSensus: data.idSensus.present ? data.idSensus.value : this.idSensus,
      nama: data.nama.present ? data.nama.value : this.nama,
      namaPanggilan: data.namaPanggilan.present
          ? data.namaPanggilan.value
          : this.namaPanggilan,
      jenisKelamin: data.jenisKelamin.present
          ? data.jenisKelamin.value
          : this.jenisKelamin,
      noHp: data.noHp.present ? data.noHp.value : this.noHp,
      kelompok: data.kelompok.present ? data.kelompok.value : this.kelompok,
      jenjang: data.jenjang.present ? data.jenjang.value : this.jenjang,
      setujuBiometrik: data.setujuBiometrik.present
          ? data.setujuBiometrik.value
          : this.setujuBiometrik,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      statusUpload: data.statusUpload.present
          ? data.statusUpload.value
          : this.statusUpload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JamaahRow(')
          ..write('id: $id, ')
          ..write('kode: $kode, ')
          ..write('idSensus: $idSensus, ')
          ..write('nama: $nama, ')
          ..write('namaPanggilan: $namaPanggilan, ')
          ..write('jenisKelamin: $jenisKelamin, ')
          ..write('noHp: $noHp, ')
          ..write('kelompok: $kelompok, ')
          ..write('jenjang: $jenjang, ')
          ..write('setujuBiometrik: $setujuBiometrik, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('statusUpload: $statusUpload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kode,
    idSensus,
    nama,
    namaPanggilan,
    jenisKelamin,
    noHp,
    kelompok,
    jenjang,
    setujuBiometrik,
    deleted,
    updatedAt,
    statusUpload,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JamaahRow &&
          other.id == this.id &&
          other.kode == this.kode &&
          other.idSensus == this.idSensus &&
          other.nama == this.nama &&
          other.namaPanggilan == this.namaPanggilan &&
          other.jenisKelamin == this.jenisKelamin &&
          other.noHp == this.noHp &&
          other.kelompok == this.kelompok &&
          other.jenjang == this.jenjang &&
          other.setujuBiometrik == this.setujuBiometrik &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.statusUpload == this.statusUpload);
}

class JamaahCompanion extends UpdateCompanion<JamaahRow> {
  final Value<String> id;
  final Value<String?> kode;
  final Value<String?> idSensus;
  final Value<String> nama;
  final Value<String?> namaPanggilan;
  final Value<String?> jenisKelamin;
  final Value<String?> noHp;
  final Value<String?> kelompok;
  final Value<String?> jenjang;
  final Value<bool> setujuBiometrik;
  final Value<bool> deleted;
  final Value<DateTime> updatedAt;
  final Value<int> statusUpload;
  final Value<int> rowid;
  const JamaahCompanion({
    this.id = const Value.absent(),
    this.kode = const Value.absent(),
    this.idSensus = const Value.absent(),
    this.nama = const Value.absent(),
    this.namaPanggilan = const Value.absent(),
    this.jenisKelamin = const Value.absent(),
    this.noHp = const Value.absent(),
    this.kelompok = const Value.absent(),
    this.jenjang = const Value.absent(),
    this.setujuBiometrik = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.statusUpload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JamaahCompanion.insert({
    required String id,
    this.kode = const Value.absent(),
    this.idSensus = const Value.absent(),
    required String nama,
    this.namaPanggilan = const Value.absent(),
    this.jenisKelamin = const Value.absent(),
    this.noHp = const Value.absent(),
    this.kelompok = const Value.absent(),
    this.jenjang = const Value.absent(),
    this.setujuBiometrik = const Value.absent(),
    this.deleted = const Value.absent(),
    required DateTime updatedAt,
    this.statusUpload = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nama = Value(nama),
       updatedAt = Value(updatedAt);
  static Insertable<JamaahRow> custom({
    Expression<String>? id,
    Expression<String>? kode,
    Expression<String>? idSensus,
    Expression<String>? nama,
    Expression<String>? namaPanggilan,
    Expression<String>? jenisKelamin,
    Expression<String>? noHp,
    Expression<String>? kelompok,
    Expression<String>? jenjang,
    Expression<bool>? setujuBiometrik,
    Expression<bool>? deleted,
    Expression<DateTime>? updatedAt,
    Expression<int>? statusUpload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kode != null) 'kode': kode,
      if (idSensus != null) 'id_sensus': idSensus,
      if (nama != null) 'nama': nama,
      if (namaPanggilan != null) 'nama_panggilan': namaPanggilan,
      if (jenisKelamin != null) 'jenis_kelamin': jenisKelamin,
      if (noHp != null) 'no_hp': noHp,
      if (kelompok != null) 'kelompok': kelompok,
      if (jenjang != null) 'jenjang': jenjang,
      if (setujuBiometrik != null) 'setuju_biometrik': setujuBiometrik,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (statusUpload != null) 'status_upload': statusUpload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JamaahCompanion copyWith({
    Value<String>? id,
    Value<String?>? kode,
    Value<String?>? idSensus,
    Value<String>? nama,
    Value<String?>? namaPanggilan,
    Value<String?>? jenisKelamin,
    Value<String?>? noHp,
    Value<String?>? kelompok,
    Value<String?>? jenjang,
    Value<bool>? setujuBiometrik,
    Value<bool>? deleted,
    Value<DateTime>? updatedAt,
    Value<int>? statusUpload,
    Value<int>? rowid,
  }) {
    return JamaahCompanion(
      id: id ?? this.id,
      kode: kode ?? this.kode,
      idSensus: idSensus ?? this.idSensus,
      nama: nama ?? this.nama,
      namaPanggilan: namaPanggilan ?? this.namaPanggilan,
      jenisKelamin: jenisKelamin ?? this.jenisKelamin,
      noHp: noHp ?? this.noHp,
      kelompok: kelompok ?? this.kelompok,
      jenjang: jenjang ?? this.jenjang,
      setujuBiometrik: setujuBiometrik ?? this.setujuBiometrik,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      statusUpload: statusUpload ?? this.statusUpload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kode.present) {
      map['kode'] = Variable<String>(kode.value);
    }
    if (idSensus.present) {
      map['id_sensus'] = Variable<String>(idSensus.value);
    }
    if (nama.present) {
      map['nama'] = Variable<String>(nama.value);
    }
    if (namaPanggilan.present) {
      map['nama_panggilan'] = Variable<String>(namaPanggilan.value);
    }
    if (jenisKelamin.present) {
      map['jenis_kelamin'] = Variable<String>(jenisKelamin.value);
    }
    if (noHp.present) {
      map['no_hp'] = Variable<String>(noHp.value);
    }
    if (kelompok.present) {
      map['kelompok'] = Variable<String>(kelompok.value);
    }
    if (jenjang.present) {
      map['jenjang'] = Variable<String>(jenjang.value);
    }
    if (setujuBiometrik.present) {
      map['setuju_biometrik'] = Variable<bool>(setujuBiometrik.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (statusUpload.present) {
      map['status_upload'] = Variable<int>(statusUpload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JamaahCompanion(')
          ..write('id: $id, ')
          ..write('kode: $kode, ')
          ..write('idSensus: $idSensus, ')
          ..write('nama: $nama, ')
          ..write('namaPanggilan: $namaPanggilan, ')
          ..write('jenisKelamin: $jenisKelamin, ')
          ..write('noHp: $noHp, ')
          ..write('kelompok: $kelompok, ')
          ..write('jenjang: $jenjang, ')
          ..write('setujuBiometrik: $setujuBiometrik, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('statusUpload: $statusUpload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WajahTable extends Wajah with TableInfo<$WajahTable, WajahRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WajahTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idJamaahMeta = const VerificationMeta(
    'idJamaah',
  );
  @override
  late final GeneratedColumn<String> idJamaah = GeneratedColumn<String>(
    'id_jamaah',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES jamaah (id)',
    ),
  );
  static const VerificationMeta _embeddingMeta = const VerificationMeta(
    'embedding',
  );
  @override
  late final GeneratedColumn<Uint8List> embedding = GeneratedColumn<Uint8List>(
    'embedding',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versiModelMeta = const VerificationMeta(
    'versiModel',
  );
  @override
  late final GeneratedColumn<String> versiModel = GeneratedColumn<String>(
    'versi_model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sumberMeta = const VerificationMeta('sumber');
  @override
  late final GeneratedColumn<String> sumber = GeneratedColumn<String>(
    'sumber',
    aliasedName,
    false,
    check: () => sumber.isIn(const ['daftar', 'otomatis']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('daftar'),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusUploadMeta = const VerificationMeta(
    'statusUpload',
  );
  @override
  late final GeneratedColumn<int> statusUpload = GeneratedColumn<int>(
    'status_upload',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    idJamaah,
    embedding,
    versiModel,
    sumber,
    deleted,
    updatedAt,
    statusUpload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wajah';
  @override
  VerificationContext validateIntegrity(
    Insertable<WajahRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('id_jamaah')) {
      context.handle(
        _idJamaahMeta,
        idJamaah.isAcceptableOrUnknown(data['id_jamaah']!, _idJamaahMeta),
      );
    } else if (isInserting) {
      context.missing(_idJamaahMeta);
    }
    if (data.containsKey('embedding')) {
      context.handle(
        _embeddingMeta,
        embedding.isAcceptableOrUnknown(data['embedding']!, _embeddingMeta),
      );
    } else if (isInserting) {
      context.missing(_embeddingMeta);
    }
    if (data.containsKey('versi_model')) {
      context.handle(
        _versiModelMeta,
        versiModel.isAcceptableOrUnknown(data['versi_model']!, _versiModelMeta),
      );
    } else if (isInserting) {
      context.missing(_versiModelMeta);
    }
    if (data.containsKey('sumber')) {
      context.handle(
        _sumberMeta,
        sumber.isAcceptableOrUnknown(data['sumber']!, _sumberMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('status_upload')) {
      context.handle(
        _statusUploadMeta,
        statusUpload.isAcceptableOrUnknown(
          data['status_upload']!,
          _statusUploadMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WajahRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WajahRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      idJamaah: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_jamaah'],
      )!,
      embedding: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}embedding'],
      )!,
      versiModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}versi_model'],
      )!,
      sumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sumber'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      statusUpload: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status_upload'],
      )!,
    );
  }

  @override
  $WajahTable createAlias(String alias) {
    return $WajahTable(attachedDatabase, alias);
  }
}

class WajahRow extends DataClass implements Insertable<WajahRow> {
  final String id;
  final String idJamaah;

  /// 192 angka float32 (768 byte). Bukan foto.
  final Uint8List embedding;
  final String versiModel;

  /// 'daftar' = diambil saat pendaftaran (tidak pernah diganti otomatis);
  /// 'otomatis' = dipelajari dari scan absensi yang sangat yakin.
  final String sumber;
  final bool deleted;
  final DateTime updatedAt;
  final int statusUpload;
  const WajahRow({
    required this.id,
    required this.idJamaah,
    required this.embedding,
    required this.versiModel,
    required this.sumber,
    required this.deleted,
    required this.updatedAt,
    required this.statusUpload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['id_jamaah'] = Variable<String>(idJamaah);
    map['embedding'] = Variable<Uint8List>(embedding);
    map['versi_model'] = Variable<String>(versiModel);
    map['sumber'] = Variable<String>(sumber);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['status_upload'] = Variable<int>(statusUpload);
    return map;
  }

  WajahCompanion toCompanion(bool nullToAbsent) {
    return WajahCompanion(
      id: Value(id),
      idJamaah: Value(idJamaah),
      embedding: Value(embedding),
      versiModel: Value(versiModel),
      sumber: Value(sumber),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      statusUpload: Value(statusUpload),
    );
  }

  factory WajahRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WajahRow(
      id: serializer.fromJson<String>(json['id']),
      idJamaah: serializer.fromJson<String>(json['idJamaah']),
      embedding: serializer.fromJson<Uint8List>(json['embedding']),
      versiModel: serializer.fromJson<String>(json['versiModel']),
      sumber: serializer.fromJson<String>(json['sumber']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      statusUpload: serializer.fromJson<int>(json['statusUpload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'idJamaah': serializer.toJson<String>(idJamaah),
      'embedding': serializer.toJson<Uint8List>(embedding),
      'versiModel': serializer.toJson<String>(versiModel),
      'sumber': serializer.toJson<String>(sumber),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'statusUpload': serializer.toJson<int>(statusUpload),
    };
  }

  WajahRow copyWith({
    String? id,
    String? idJamaah,
    Uint8List? embedding,
    String? versiModel,
    String? sumber,
    bool? deleted,
    DateTime? updatedAt,
    int? statusUpload,
  }) => WajahRow(
    id: id ?? this.id,
    idJamaah: idJamaah ?? this.idJamaah,
    embedding: embedding ?? this.embedding,
    versiModel: versiModel ?? this.versiModel,
    sumber: sumber ?? this.sumber,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    statusUpload: statusUpload ?? this.statusUpload,
  );
  WajahRow copyWithCompanion(WajahCompanion data) {
    return WajahRow(
      id: data.id.present ? data.id.value : this.id,
      idJamaah: data.idJamaah.present ? data.idJamaah.value : this.idJamaah,
      embedding: data.embedding.present ? data.embedding.value : this.embedding,
      versiModel: data.versiModel.present
          ? data.versiModel.value
          : this.versiModel,
      sumber: data.sumber.present ? data.sumber.value : this.sumber,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      statusUpload: data.statusUpload.present
          ? data.statusUpload.value
          : this.statusUpload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WajahRow(')
          ..write('id: $id, ')
          ..write('idJamaah: $idJamaah, ')
          ..write('embedding: $embedding, ')
          ..write('versiModel: $versiModel, ')
          ..write('sumber: $sumber, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('statusUpload: $statusUpload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    idJamaah,
    $driftBlobEquality.hash(embedding),
    versiModel,
    sumber,
    deleted,
    updatedAt,
    statusUpload,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WajahRow &&
          other.id == this.id &&
          other.idJamaah == this.idJamaah &&
          $driftBlobEquality.equals(other.embedding, this.embedding) &&
          other.versiModel == this.versiModel &&
          other.sumber == this.sumber &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.statusUpload == this.statusUpload);
}

class WajahCompanion extends UpdateCompanion<WajahRow> {
  final Value<String> id;
  final Value<String> idJamaah;
  final Value<Uint8List> embedding;
  final Value<String> versiModel;
  final Value<String> sumber;
  final Value<bool> deleted;
  final Value<DateTime> updatedAt;
  final Value<int> statusUpload;
  final Value<int> rowid;
  const WajahCompanion({
    this.id = const Value.absent(),
    this.idJamaah = const Value.absent(),
    this.embedding = const Value.absent(),
    this.versiModel = const Value.absent(),
    this.sumber = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.statusUpload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WajahCompanion.insert({
    required String id,
    required String idJamaah,
    required Uint8List embedding,
    required String versiModel,
    this.sumber = const Value.absent(),
    this.deleted = const Value.absent(),
    required DateTime updatedAt,
    this.statusUpload = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       idJamaah = Value(idJamaah),
       embedding = Value(embedding),
       versiModel = Value(versiModel),
       updatedAt = Value(updatedAt);
  static Insertable<WajahRow> custom({
    Expression<String>? id,
    Expression<String>? idJamaah,
    Expression<Uint8List>? embedding,
    Expression<String>? versiModel,
    Expression<String>? sumber,
    Expression<bool>? deleted,
    Expression<DateTime>? updatedAt,
    Expression<int>? statusUpload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (idJamaah != null) 'id_jamaah': idJamaah,
      if (embedding != null) 'embedding': embedding,
      if (versiModel != null) 'versi_model': versiModel,
      if (sumber != null) 'sumber': sumber,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (statusUpload != null) 'status_upload': statusUpload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WajahCompanion copyWith({
    Value<String>? id,
    Value<String>? idJamaah,
    Value<Uint8List>? embedding,
    Value<String>? versiModel,
    Value<String>? sumber,
    Value<bool>? deleted,
    Value<DateTime>? updatedAt,
    Value<int>? statusUpload,
    Value<int>? rowid,
  }) {
    return WajahCompanion(
      id: id ?? this.id,
      idJamaah: idJamaah ?? this.idJamaah,
      embedding: embedding ?? this.embedding,
      versiModel: versiModel ?? this.versiModel,
      sumber: sumber ?? this.sumber,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      statusUpload: statusUpload ?? this.statusUpload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (idJamaah.present) {
      map['id_jamaah'] = Variable<String>(idJamaah.value);
    }
    if (embedding.present) {
      map['embedding'] = Variable<Uint8List>(embedding.value);
    }
    if (versiModel.present) {
      map['versi_model'] = Variable<String>(versiModel.value);
    }
    if (sumber.present) {
      map['sumber'] = Variable<String>(sumber.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (statusUpload.present) {
      map['status_upload'] = Variable<int>(statusUpload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WajahCompanion(')
          ..write('id: $id, ')
          ..write('idJamaah: $idJamaah, ')
          ..write('embedding: $embedding, ')
          ..write('versiModel: $versiModel, ')
          ..write('sumber: $sumber, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('statusUpload: $statusUpload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SesiTable extends Sesi with TableInfo<$SesiTable, SesiRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesiTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tanggalMeta = const VerificationMeta(
    'tanggal',
  );
  @override
  late final GeneratedColumn<String> tanggal = GeneratedColumn<String>(
    'tanggal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jamBukaMeta = const VerificationMeta(
    'jamBuka',
  );
  @override
  late final GeneratedColumn<DateTime> jamBuka = GeneratedColumn<DateTime>(
    'jam_buka',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jamTutupMeta = const VerificationMeta(
    'jamTutup',
  );
  @override
  late final GeneratedColumn<DateTime> jamTutup = GeneratedColumn<DateTime>(
    'jam_tutup',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dibukaOlehMeta = const VerificationMeta(
    'dibukaOleh',
  );
  @override
  late final GeneratedColumn<String> dibukaOleh = GeneratedColumn<String>(
    'dibuka_oleh',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idHpMeta = const VerificationMeta('idHp');
  @override
  late final GeneratedColumn<String> idHp = GeneratedColumn<String>(
    'id_hp',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => status.isIn(const ['buka', 'tutup']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('buka'),
  );
  static const VerificationMeta _ditutupOtomatisMeta = const VerificationMeta(
    'ditutupOtomatis',
  );
  @override
  late final GeneratedColumn<bool> ditutupOtomatis = GeneratedColumn<bool>(
    'ditutup_otomatis',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ditutup_otomatis" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _statusUploadMeta = const VerificationMeta(
    'statusUpload',
  );
  @override
  late final GeneratedColumn<int> statusUpload = GeneratedColumn<int>(
    'status_upload',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tanggal,
    jamBuka,
    jamTutup,
    dibukaOleh,
    idHp,
    status,
    ditutupOtomatis,
    statusUpload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesi';
  @override
  VerificationContext validateIntegrity(
    Insertable<SesiRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tanggal')) {
      context.handle(
        _tanggalMeta,
        tanggal.isAcceptableOrUnknown(data['tanggal']!, _tanggalMeta),
      );
    } else if (isInserting) {
      context.missing(_tanggalMeta);
    }
    if (data.containsKey('jam_buka')) {
      context.handle(
        _jamBukaMeta,
        jamBuka.isAcceptableOrUnknown(data['jam_buka']!, _jamBukaMeta),
      );
    } else if (isInserting) {
      context.missing(_jamBukaMeta);
    }
    if (data.containsKey('jam_tutup')) {
      context.handle(
        _jamTutupMeta,
        jamTutup.isAcceptableOrUnknown(data['jam_tutup']!, _jamTutupMeta),
      );
    }
    if (data.containsKey('dibuka_oleh')) {
      context.handle(
        _dibukaOlehMeta,
        dibukaOleh.isAcceptableOrUnknown(data['dibuka_oleh']!, _dibukaOlehMeta),
      );
    }
    if (data.containsKey('id_hp')) {
      context.handle(
        _idHpMeta,
        idHp.isAcceptableOrUnknown(data['id_hp']!, _idHpMeta),
      );
    } else if (isInserting) {
      context.missing(_idHpMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('ditutup_otomatis')) {
      context.handle(
        _ditutupOtomatisMeta,
        ditutupOtomatis.isAcceptableOrUnknown(
          data['ditutup_otomatis']!,
          _ditutupOtomatisMeta,
        ),
      );
    }
    if (data.containsKey('status_upload')) {
      context.handle(
        _statusUploadMeta,
        statusUpload.isAcceptableOrUnknown(
          data['status_upload']!,
          _statusUploadMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SesiRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SesiRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tanggal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tanggal'],
      )!,
      jamBuka: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}jam_buka'],
      )!,
      jamTutup: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}jam_tutup'],
      ),
      dibukaOleh: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dibuka_oleh'],
      ),
      idHp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_hp'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      ditutupOtomatis: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ditutup_otomatis'],
      )!,
      statusUpload: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status_upload'],
      )!,
    );
  }

  @override
  $SesiTable createAlias(String alias) {
    return $SesiTable(attachedDatabase, alias);
  }
}

class SesiRow extends DataClass implements Insertable<SesiRow> {
  final String id;

  /// Format YYYY-MM-DD, zona Asia/Jakarta.
  final String tanggal;
  final DateTime jamBuka;
  final DateTime? jamTutup;
  final String? dibukaOleh;
  final String idHp;
  final String status;
  final bool ditutupOtomatis;
  final int statusUpload;
  const SesiRow({
    required this.id,
    required this.tanggal,
    required this.jamBuka,
    this.jamTutup,
    this.dibukaOleh,
    required this.idHp,
    required this.status,
    required this.ditutupOtomatis,
    required this.statusUpload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['tanggal'] = Variable<String>(tanggal);
    map['jam_buka'] = Variable<DateTime>(jamBuka);
    if (!nullToAbsent || jamTutup != null) {
      map['jam_tutup'] = Variable<DateTime>(jamTutup);
    }
    if (!nullToAbsent || dibukaOleh != null) {
      map['dibuka_oleh'] = Variable<String>(dibukaOleh);
    }
    map['id_hp'] = Variable<String>(idHp);
    map['status'] = Variable<String>(status);
    map['ditutup_otomatis'] = Variable<bool>(ditutupOtomatis);
    map['status_upload'] = Variable<int>(statusUpload);
    return map;
  }

  SesiCompanion toCompanion(bool nullToAbsent) {
    return SesiCompanion(
      id: Value(id),
      tanggal: Value(tanggal),
      jamBuka: Value(jamBuka),
      jamTutup: jamTutup == null && nullToAbsent
          ? const Value.absent()
          : Value(jamTutup),
      dibukaOleh: dibukaOleh == null && nullToAbsent
          ? const Value.absent()
          : Value(dibukaOleh),
      idHp: Value(idHp),
      status: Value(status),
      ditutupOtomatis: Value(ditutupOtomatis),
      statusUpload: Value(statusUpload),
    );
  }

  factory SesiRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SesiRow(
      id: serializer.fromJson<String>(json['id']),
      tanggal: serializer.fromJson<String>(json['tanggal']),
      jamBuka: serializer.fromJson<DateTime>(json['jamBuka']),
      jamTutup: serializer.fromJson<DateTime?>(json['jamTutup']),
      dibukaOleh: serializer.fromJson<String?>(json['dibukaOleh']),
      idHp: serializer.fromJson<String>(json['idHp']),
      status: serializer.fromJson<String>(json['status']),
      ditutupOtomatis: serializer.fromJson<bool>(json['ditutupOtomatis']),
      statusUpload: serializer.fromJson<int>(json['statusUpload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tanggal': serializer.toJson<String>(tanggal),
      'jamBuka': serializer.toJson<DateTime>(jamBuka),
      'jamTutup': serializer.toJson<DateTime?>(jamTutup),
      'dibukaOleh': serializer.toJson<String?>(dibukaOleh),
      'idHp': serializer.toJson<String>(idHp),
      'status': serializer.toJson<String>(status),
      'ditutupOtomatis': serializer.toJson<bool>(ditutupOtomatis),
      'statusUpload': serializer.toJson<int>(statusUpload),
    };
  }

  SesiRow copyWith({
    String? id,
    String? tanggal,
    DateTime? jamBuka,
    Value<DateTime?> jamTutup = const Value.absent(),
    Value<String?> dibukaOleh = const Value.absent(),
    String? idHp,
    String? status,
    bool? ditutupOtomatis,
    int? statusUpload,
  }) => SesiRow(
    id: id ?? this.id,
    tanggal: tanggal ?? this.tanggal,
    jamBuka: jamBuka ?? this.jamBuka,
    jamTutup: jamTutup.present ? jamTutup.value : this.jamTutup,
    dibukaOleh: dibukaOleh.present ? dibukaOleh.value : this.dibukaOleh,
    idHp: idHp ?? this.idHp,
    status: status ?? this.status,
    ditutupOtomatis: ditutupOtomatis ?? this.ditutupOtomatis,
    statusUpload: statusUpload ?? this.statusUpload,
  );
  SesiRow copyWithCompanion(SesiCompanion data) {
    return SesiRow(
      id: data.id.present ? data.id.value : this.id,
      tanggal: data.tanggal.present ? data.tanggal.value : this.tanggal,
      jamBuka: data.jamBuka.present ? data.jamBuka.value : this.jamBuka,
      jamTutup: data.jamTutup.present ? data.jamTutup.value : this.jamTutup,
      dibukaOleh: data.dibukaOleh.present
          ? data.dibukaOleh.value
          : this.dibukaOleh,
      idHp: data.idHp.present ? data.idHp.value : this.idHp,
      status: data.status.present ? data.status.value : this.status,
      ditutupOtomatis: data.ditutupOtomatis.present
          ? data.ditutupOtomatis.value
          : this.ditutupOtomatis,
      statusUpload: data.statusUpload.present
          ? data.statusUpload.value
          : this.statusUpload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SesiRow(')
          ..write('id: $id, ')
          ..write('tanggal: $tanggal, ')
          ..write('jamBuka: $jamBuka, ')
          ..write('jamTutup: $jamTutup, ')
          ..write('dibukaOleh: $dibukaOleh, ')
          ..write('idHp: $idHp, ')
          ..write('status: $status, ')
          ..write('ditutupOtomatis: $ditutupOtomatis, ')
          ..write('statusUpload: $statusUpload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    tanggal,
    jamBuka,
    jamTutup,
    dibukaOleh,
    idHp,
    status,
    ditutupOtomatis,
    statusUpload,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SesiRow &&
          other.id == this.id &&
          other.tanggal == this.tanggal &&
          other.jamBuka == this.jamBuka &&
          other.jamTutup == this.jamTutup &&
          other.dibukaOleh == this.dibukaOleh &&
          other.idHp == this.idHp &&
          other.status == this.status &&
          other.ditutupOtomatis == this.ditutupOtomatis &&
          other.statusUpload == this.statusUpload);
}

class SesiCompanion extends UpdateCompanion<SesiRow> {
  final Value<String> id;
  final Value<String> tanggal;
  final Value<DateTime> jamBuka;
  final Value<DateTime?> jamTutup;
  final Value<String?> dibukaOleh;
  final Value<String> idHp;
  final Value<String> status;
  final Value<bool> ditutupOtomatis;
  final Value<int> statusUpload;
  final Value<int> rowid;
  const SesiCompanion({
    this.id = const Value.absent(),
    this.tanggal = const Value.absent(),
    this.jamBuka = const Value.absent(),
    this.jamTutup = const Value.absent(),
    this.dibukaOleh = const Value.absent(),
    this.idHp = const Value.absent(),
    this.status = const Value.absent(),
    this.ditutupOtomatis = const Value.absent(),
    this.statusUpload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SesiCompanion.insert({
    required String id,
    required String tanggal,
    required DateTime jamBuka,
    this.jamTutup = const Value.absent(),
    this.dibukaOleh = const Value.absent(),
    required String idHp,
    this.status = const Value.absent(),
    this.ditutupOtomatis = const Value.absent(),
    this.statusUpload = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tanggal = Value(tanggal),
       jamBuka = Value(jamBuka),
       idHp = Value(idHp);
  static Insertable<SesiRow> custom({
    Expression<String>? id,
    Expression<String>? tanggal,
    Expression<DateTime>? jamBuka,
    Expression<DateTime>? jamTutup,
    Expression<String>? dibukaOleh,
    Expression<String>? idHp,
    Expression<String>? status,
    Expression<bool>? ditutupOtomatis,
    Expression<int>? statusUpload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tanggal != null) 'tanggal': tanggal,
      if (jamBuka != null) 'jam_buka': jamBuka,
      if (jamTutup != null) 'jam_tutup': jamTutup,
      if (dibukaOleh != null) 'dibuka_oleh': dibukaOleh,
      if (idHp != null) 'id_hp': idHp,
      if (status != null) 'status': status,
      if (ditutupOtomatis != null) 'ditutup_otomatis': ditutupOtomatis,
      if (statusUpload != null) 'status_upload': statusUpload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SesiCompanion copyWith({
    Value<String>? id,
    Value<String>? tanggal,
    Value<DateTime>? jamBuka,
    Value<DateTime?>? jamTutup,
    Value<String?>? dibukaOleh,
    Value<String>? idHp,
    Value<String>? status,
    Value<bool>? ditutupOtomatis,
    Value<int>? statusUpload,
    Value<int>? rowid,
  }) {
    return SesiCompanion(
      id: id ?? this.id,
      tanggal: tanggal ?? this.tanggal,
      jamBuka: jamBuka ?? this.jamBuka,
      jamTutup: jamTutup ?? this.jamTutup,
      dibukaOleh: dibukaOleh ?? this.dibukaOleh,
      idHp: idHp ?? this.idHp,
      status: status ?? this.status,
      ditutupOtomatis: ditutupOtomatis ?? this.ditutupOtomatis,
      statusUpload: statusUpload ?? this.statusUpload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tanggal.present) {
      map['tanggal'] = Variable<String>(tanggal.value);
    }
    if (jamBuka.present) {
      map['jam_buka'] = Variable<DateTime>(jamBuka.value);
    }
    if (jamTutup.present) {
      map['jam_tutup'] = Variable<DateTime>(jamTutup.value);
    }
    if (dibukaOleh.present) {
      map['dibuka_oleh'] = Variable<String>(dibukaOleh.value);
    }
    if (idHp.present) {
      map['id_hp'] = Variable<String>(idHp.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (ditutupOtomatis.present) {
      map['ditutup_otomatis'] = Variable<bool>(ditutupOtomatis.value);
    }
    if (statusUpload.present) {
      map['status_upload'] = Variable<int>(statusUpload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesiCompanion(')
          ..write('id: $id, ')
          ..write('tanggal: $tanggal, ')
          ..write('jamBuka: $jamBuka, ')
          ..write('jamTutup: $jamTutup, ')
          ..write('dibukaOleh: $dibukaOleh, ')
          ..write('idHp: $idHp, ')
          ..write('status: $status, ')
          ..write('ditutupOtomatis: $ditutupOtomatis, ')
          ..write('statusUpload: $statusUpload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AbsensiTable extends Absensi with TableInfo<$AbsensiTable, AbsensiRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AbsensiTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idJamaahMeta = const VerificationMeta(
    'idJamaah',
  );
  @override
  late final GeneratedColumn<String> idJamaah = GeneratedColumn<String>(
    'id_jamaah',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES jamaah (id)',
    ),
  );
  static const VerificationMeta _tanggalMeta = const VerificationMeta(
    'tanggal',
  );
  @override
  late final GeneratedColumn<String> tanggal = GeneratedColumn<String>(
    'tanggal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idSesiMeta = const VerificationMeta('idSesi');
  @override
  late final GeneratedColumn<String> idSesi = GeneratedColumn<String>(
    'id_sesi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sesi (id)',
    ),
  );
  static const VerificationMeta _jamMasukMeta = const VerificationMeta(
    'jamMasuk',
  );
  @override
  late final GeneratedColumn<DateTime> jamMasuk = GeneratedColumn<DateTime>(
    'jam_masuk',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _caraMeta = const VerificationMeta('cara');
  @override
  late final GeneratedColumn<String> cara = GeneratedColumn<String>(
    'cara',
    aliasedName,
    false,
    check: () => cara.isIn(const ['wajah', 'manual']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _skorMeta = const VerificationMeta('skor');
  @override
  late final GeneratedColumn<double> skor = GeneratedColumn<double>(
    'skor',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idHpMeta = const VerificationMeta('idHp');
  @override
  late final GeneratedColumn<String> idHp = GeneratedColumn<String>(
    'id_hp',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusUploadMeta = const VerificationMeta(
    'statusUpload',
  );
  @override
  late final GeneratedColumn<int> statusUpload = GeneratedColumn<int>(
    'status_upload',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    idJamaah,
    tanggal,
    idSesi,
    jamMasuk,
    cara,
    skor,
    idHp,
    statusUpload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'absensi';
  @override
  VerificationContext validateIntegrity(
    Insertable<AbsensiRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_jamaah')) {
      context.handle(
        _idJamaahMeta,
        idJamaah.isAcceptableOrUnknown(data['id_jamaah']!, _idJamaahMeta),
      );
    } else if (isInserting) {
      context.missing(_idJamaahMeta);
    }
    if (data.containsKey('tanggal')) {
      context.handle(
        _tanggalMeta,
        tanggal.isAcceptableOrUnknown(data['tanggal']!, _tanggalMeta),
      );
    } else if (isInserting) {
      context.missing(_tanggalMeta);
    }
    if (data.containsKey('id_sesi')) {
      context.handle(
        _idSesiMeta,
        idSesi.isAcceptableOrUnknown(data['id_sesi']!, _idSesiMeta),
      );
    } else if (isInserting) {
      context.missing(_idSesiMeta);
    }
    if (data.containsKey('jam_masuk')) {
      context.handle(
        _jamMasukMeta,
        jamMasuk.isAcceptableOrUnknown(data['jam_masuk']!, _jamMasukMeta),
      );
    } else if (isInserting) {
      context.missing(_jamMasukMeta);
    }
    if (data.containsKey('cara')) {
      context.handle(
        _caraMeta,
        cara.isAcceptableOrUnknown(data['cara']!, _caraMeta),
      );
    } else if (isInserting) {
      context.missing(_caraMeta);
    }
    if (data.containsKey('skor')) {
      context.handle(
        _skorMeta,
        skor.isAcceptableOrUnknown(data['skor']!, _skorMeta),
      );
    }
    if (data.containsKey('id_hp')) {
      context.handle(
        _idHpMeta,
        idHp.isAcceptableOrUnknown(data['id_hp']!, _idHpMeta),
      );
    } else if (isInserting) {
      context.missing(_idHpMeta);
    }
    if (data.containsKey('status_upload')) {
      context.handle(
        _statusUploadMeta,
        statusUpload.isAcceptableOrUnknown(
          data['status_upload']!,
          _statusUploadMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idJamaah, tanggal};
  @override
  AbsensiRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AbsensiRow(
      idJamaah: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_jamaah'],
      )!,
      tanggal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tanggal'],
      )!,
      idSesi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_sesi'],
      )!,
      jamMasuk: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}jam_masuk'],
      )!,
      cara: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cara'],
      )!,
      skor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}skor'],
      ),
      idHp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id_hp'],
      )!,
      statusUpload: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status_upload'],
      )!,
    );
  }

  @override
  $AbsensiTable createAlias(String alias) {
    return $AbsensiTable(attachedDatabase, alias);
  }
}

class AbsensiRow extends DataClass implements Insertable<AbsensiRow> {
  final String idJamaah;
  final String tanggal;
  final String idSesi;
  final DateTime jamMasuk;
  final String cara;

  /// Skor kemiripan saat scan; null kalau absen manual.
  final double? skor;
  final String idHp;
  final int statusUpload;
  const AbsensiRow({
    required this.idJamaah,
    required this.tanggal,
    required this.idSesi,
    required this.jamMasuk,
    required this.cara,
    this.skor,
    required this.idHp,
    required this.statusUpload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_jamaah'] = Variable<String>(idJamaah);
    map['tanggal'] = Variable<String>(tanggal);
    map['id_sesi'] = Variable<String>(idSesi);
    map['jam_masuk'] = Variable<DateTime>(jamMasuk);
    map['cara'] = Variable<String>(cara);
    if (!nullToAbsent || skor != null) {
      map['skor'] = Variable<double>(skor);
    }
    map['id_hp'] = Variable<String>(idHp);
    map['status_upload'] = Variable<int>(statusUpload);
    return map;
  }

  AbsensiCompanion toCompanion(bool nullToAbsent) {
    return AbsensiCompanion(
      idJamaah: Value(idJamaah),
      tanggal: Value(tanggal),
      idSesi: Value(idSesi),
      jamMasuk: Value(jamMasuk),
      cara: Value(cara),
      skor: skor == null && nullToAbsent ? const Value.absent() : Value(skor),
      idHp: Value(idHp),
      statusUpload: Value(statusUpload),
    );
  }

  factory AbsensiRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AbsensiRow(
      idJamaah: serializer.fromJson<String>(json['idJamaah']),
      tanggal: serializer.fromJson<String>(json['tanggal']),
      idSesi: serializer.fromJson<String>(json['idSesi']),
      jamMasuk: serializer.fromJson<DateTime>(json['jamMasuk']),
      cara: serializer.fromJson<String>(json['cara']),
      skor: serializer.fromJson<double?>(json['skor']),
      idHp: serializer.fromJson<String>(json['idHp']),
      statusUpload: serializer.fromJson<int>(json['statusUpload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idJamaah': serializer.toJson<String>(idJamaah),
      'tanggal': serializer.toJson<String>(tanggal),
      'idSesi': serializer.toJson<String>(idSesi),
      'jamMasuk': serializer.toJson<DateTime>(jamMasuk),
      'cara': serializer.toJson<String>(cara),
      'skor': serializer.toJson<double?>(skor),
      'idHp': serializer.toJson<String>(idHp),
      'statusUpload': serializer.toJson<int>(statusUpload),
    };
  }

  AbsensiRow copyWith({
    String? idJamaah,
    String? tanggal,
    String? idSesi,
    DateTime? jamMasuk,
    String? cara,
    Value<double?> skor = const Value.absent(),
    String? idHp,
    int? statusUpload,
  }) => AbsensiRow(
    idJamaah: idJamaah ?? this.idJamaah,
    tanggal: tanggal ?? this.tanggal,
    idSesi: idSesi ?? this.idSesi,
    jamMasuk: jamMasuk ?? this.jamMasuk,
    cara: cara ?? this.cara,
    skor: skor.present ? skor.value : this.skor,
    idHp: idHp ?? this.idHp,
    statusUpload: statusUpload ?? this.statusUpload,
  );
  AbsensiRow copyWithCompanion(AbsensiCompanion data) {
    return AbsensiRow(
      idJamaah: data.idJamaah.present ? data.idJamaah.value : this.idJamaah,
      tanggal: data.tanggal.present ? data.tanggal.value : this.tanggal,
      idSesi: data.idSesi.present ? data.idSesi.value : this.idSesi,
      jamMasuk: data.jamMasuk.present ? data.jamMasuk.value : this.jamMasuk,
      cara: data.cara.present ? data.cara.value : this.cara,
      skor: data.skor.present ? data.skor.value : this.skor,
      idHp: data.idHp.present ? data.idHp.value : this.idHp,
      statusUpload: data.statusUpload.present
          ? data.statusUpload.value
          : this.statusUpload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AbsensiRow(')
          ..write('idJamaah: $idJamaah, ')
          ..write('tanggal: $tanggal, ')
          ..write('idSesi: $idSesi, ')
          ..write('jamMasuk: $jamMasuk, ')
          ..write('cara: $cara, ')
          ..write('skor: $skor, ')
          ..write('idHp: $idHp, ')
          ..write('statusUpload: $statusUpload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idJamaah,
    tanggal,
    idSesi,
    jamMasuk,
    cara,
    skor,
    idHp,
    statusUpload,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AbsensiRow &&
          other.idJamaah == this.idJamaah &&
          other.tanggal == this.tanggal &&
          other.idSesi == this.idSesi &&
          other.jamMasuk == this.jamMasuk &&
          other.cara == this.cara &&
          other.skor == this.skor &&
          other.idHp == this.idHp &&
          other.statusUpload == this.statusUpload);
}

class AbsensiCompanion extends UpdateCompanion<AbsensiRow> {
  final Value<String> idJamaah;
  final Value<String> tanggal;
  final Value<String> idSesi;
  final Value<DateTime> jamMasuk;
  final Value<String> cara;
  final Value<double?> skor;
  final Value<String> idHp;
  final Value<int> statusUpload;
  final Value<int> rowid;
  const AbsensiCompanion({
    this.idJamaah = const Value.absent(),
    this.tanggal = const Value.absent(),
    this.idSesi = const Value.absent(),
    this.jamMasuk = const Value.absent(),
    this.cara = const Value.absent(),
    this.skor = const Value.absent(),
    this.idHp = const Value.absent(),
    this.statusUpload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AbsensiCompanion.insert({
    required String idJamaah,
    required String tanggal,
    required String idSesi,
    required DateTime jamMasuk,
    required String cara,
    this.skor = const Value.absent(),
    required String idHp,
    this.statusUpload = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : idJamaah = Value(idJamaah),
       tanggal = Value(tanggal),
       idSesi = Value(idSesi),
       jamMasuk = Value(jamMasuk),
       cara = Value(cara),
       idHp = Value(idHp);
  static Insertable<AbsensiRow> custom({
    Expression<String>? idJamaah,
    Expression<String>? tanggal,
    Expression<String>? idSesi,
    Expression<DateTime>? jamMasuk,
    Expression<String>? cara,
    Expression<double>? skor,
    Expression<String>? idHp,
    Expression<int>? statusUpload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (idJamaah != null) 'id_jamaah': idJamaah,
      if (tanggal != null) 'tanggal': tanggal,
      if (idSesi != null) 'id_sesi': idSesi,
      if (jamMasuk != null) 'jam_masuk': jamMasuk,
      if (cara != null) 'cara': cara,
      if (skor != null) 'skor': skor,
      if (idHp != null) 'id_hp': idHp,
      if (statusUpload != null) 'status_upload': statusUpload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AbsensiCompanion copyWith({
    Value<String>? idJamaah,
    Value<String>? tanggal,
    Value<String>? idSesi,
    Value<DateTime>? jamMasuk,
    Value<String>? cara,
    Value<double?>? skor,
    Value<String>? idHp,
    Value<int>? statusUpload,
    Value<int>? rowid,
  }) {
    return AbsensiCompanion(
      idJamaah: idJamaah ?? this.idJamaah,
      tanggal: tanggal ?? this.tanggal,
      idSesi: idSesi ?? this.idSesi,
      jamMasuk: jamMasuk ?? this.jamMasuk,
      cara: cara ?? this.cara,
      skor: skor ?? this.skor,
      idHp: idHp ?? this.idHp,
      statusUpload: statusUpload ?? this.statusUpload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idJamaah.present) {
      map['id_jamaah'] = Variable<String>(idJamaah.value);
    }
    if (tanggal.present) {
      map['tanggal'] = Variable<String>(tanggal.value);
    }
    if (idSesi.present) {
      map['id_sesi'] = Variable<String>(idSesi.value);
    }
    if (jamMasuk.present) {
      map['jam_masuk'] = Variable<DateTime>(jamMasuk.value);
    }
    if (cara.present) {
      map['cara'] = Variable<String>(cara.value);
    }
    if (skor.present) {
      map['skor'] = Variable<double>(skor.value);
    }
    if (idHp.present) {
      map['id_hp'] = Variable<String>(idHp.value);
    }
    if (statusUpload.present) {
      map['status_upload'] = Variable<int>(statusUpload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AbsensiCompanion(')
          ..write('idJamaah: $idJamaah, ')
          ..write('tanggal: $tanggal, ')
          ..write('idSesi: $idSesi, ')
          ..write('jamMasuk: $jamMasuk, ')
          ..write('cara: $cara, ')
          ..write('skor: $skor, ')
          ..write('idHp: $idHp, ')
          ..write('statusUpload: $statusUpload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PengaturanTable extends Pengaturan
    with TableInfo<$PengaturanTable, PengaturanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PengaturanTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kunciMeta = const VerificationMeta('kunci');
  @override
  late final GeneratedColumn<String> kunci = GeneratedColumn<String>(
    'kunci',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nilaiMeta = const VerificationMeta('nilai');
  @override
  late final GeneratedColumn<String> nilai = GeneratedColumn<String>(
    'nilai',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [kunci, nilai];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pengaturan';
  @override
  VerificationContext validateIntegrity(
    Insertable<PengaturanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kunci')) {
      context.handle(
        _kunciMeta,
        kunci.isAcceptableOrUnknown(data['kunci']!, _kunciMeta),
      );
    } else if (isInserting) {
      context.missing(_kunciMeta);
    }
    if (data.containsKey('nilai')) {
      context.handle(
        _nilaiMeta,
        nilai.isAcceptableOrUnknown(data['nilai']!, _nilaiMeta),
      );
    } else if (isInserting) {
      context.missing(_nilaiMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kunci};
  @override
  PengaturanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PengaturanRow(
      kunci: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kunci'],
      )!,
      nilai: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nilai'],
      )!,
    );
  }

  @override
  $PengaturanTable createAlias(String alias) {
    return $PengaturanTable(attachedDatabase, alias);
  }
}

class PengaturanRow extends DataClass implements Insertable<PengaturanRow> {
  final String kunci;
  final String nilai;
  const PengaturanRow({required this.kunci, required this.nilai});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kunci'] = Variable<String>(kunci);
    map['nilai'] = Variable<String>(nilai);
    return map;
  }

  PengaturanCompanion toCompanion(bool nullToAbsent) {
    return PengaturanCompanion(kunci: Value(kunci), nilai: Value(nilai));
  }

  factory PengaturanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PengaturanRow(
      kunci: serializer.fromJson<String>(json['kunci']),
      nilai: serializer.fromJson<String>(json['nilai']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kunci': serializer.toJson<String>(kunci),
      'nilai': serializer.toJson<String>(nilai),
    };
  }

  PengaturanRow copyWith({String? kunci, String? nilai}) =>
      PengaturanRow(kunci: kunci ?? this.kunci, nilai: nilai ?? this.nilai);
  PengaturanRow copyWithCompanion(PengaturanCompanion data) {
    return PengaturanRow(
      kunci: data.kunci.present ? data.kunci.value : this.kunci,
      nilai: data.nilai.present ? data.nilai.value : this.nilai,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PengaturanRow(')
          ..write('kunci: $kunci, ')
          ..write('nilai: $nilai')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kunci, nilai);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PengaturanRow &&
          other.kunci == this.kunci &&
          other.nilai == this.nilai);
}

class PengaturanCompanion extends UpdateCompanion<PengaturanRow> {
  final Value<String> kunci;
  final Value<String> nilai;
  final Value<int> rowid;
  const PengaturanCompanion({
    this.kunci = const Value.absent(),
    this.nilai = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PengaturanCompanion.insert({
    required String kunci,
    required String nilai,
    this.rowid = const Value.absent(),
  }) : kunci = Value(kunci),
       nilai = Value(nilai);
  static Insertable<PengaturanRow> custom({
    Expression<String>? kunci,
    Expression<String>? nilai,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kunci != null) 'kunci': kunci,
      if (nilai != null) 'nilai': nilai,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PengaturanCompanion copyWith({
    Value<String>? kunci,
    Value<String>? nilai,
    Value<int>? rowid,
  }) {
    return PengaturanCompanion(
      kunci: kunci ?? this.kunci,
      nilai: nilai ?? this.nilai,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kunci.present) {
      map['kunci'] = Variable<String>(kunci.value);
    }
    if (nilai.present) {
      map['nilai'] = Variable<String>(nilai.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PengaturanCompanion(')
          ..write('kunci: $kunci, ')
          ..write('nilai: $nilai, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $JamaahTable jamaah = $JamaahTable(this);
  late final $WajahTable wajah = $WajahTable(this);
  late final $SesiTable sesi = $SesiTable(this);
  late final $AbsensiTable absensi = $AbsensiTable(this);
  late final $PengaturanTable pengaturan = $PengaturanTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    jamaah,
    wajah,
    sesi,
    absensi,
    pengaturan,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$JamaahTableCreateCompanionBuilder =
    JamaahCompanion Function({
      required String id,
      Value<String?> kode,
      Value<String?> idSensus,
      required String nama,
      Value<String?> namaPanggilan,
      Value<String?> jenisKelamin,
      Value<String?> noHp,
      Value<String?> kelompok,
      Value<String?> jenjang,
      Value<bool> setujuBiometrik,
      Value<bool> deleted,
      required DateTime updatedAt,
      Value<int> statusUpload,
      Value<int> rowid,
    });
typedef $$JamaahTableUpdateCompanionBuilder =
    JamaahCompanion Function({
      Value<String> id,
      Value<String?> kode,
      Value<String?> idSensus,
      Value<String> nama,
      Value<String?> namaPanggilan,
      Value<String?> jenisKelamin,
      Value<String?> noHp,
      Value<String?> kelompok,
      Value<String?> jenjang,
      Value<bool> setujuBiometrik,
      Value<bool> deleted,
      Value<DateTime> updatedAt,
      Value<int> statusUpload,
      Value<int> rowid,
    });

final class $$JamaahTableReferences
    extends BaseReferences<_$AppDatabase, $JamaahTable, JamaahRow> {
  $$JamaahTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$WajahTable, List<WajahRow>> _wajahRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.wajah,
    aliasName: 'jamaah__id__wajah__id_jamaah',
  );

  $$WajahTableProcessedTableManager get wajahRefs {
    final manager = $$WajahTableTableManager(
      $_db,
      $_db.wajah,
    ).filter((f) => f.idJamaah.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_wajahRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AbsensiTable, List<AbsensiRow>> _absensiRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.absensi,
    aliasName: 'jamaah__id__absensi__id_jamaah',
  );

  $$AbsensiTableProcessedTableManager get absensiRefs {
    final manager = $$AbsensiTableTableManager(
      $_db,
      $_db.absensi,
    ).filter((f) => f.idJamaah.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_absensiRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$JamaahTableFilterComposer
    extends Composer<_$AppDatabase, $JamaahTable> {
  $$JamaahTableFilterComposer({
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

  ColumnFilters<String> get kode => $composableBuilder(
    column: $table.kode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idSensus => $composableBuilder(
    column: $table.idSensus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nama => $composableBuilder(
    column: $table.nama,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get namaPanggilan => $composableBuilder(
    column: $table.namaPanggilan,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jenisKelamin => $composableBuilder(
    column: $table.jenisKelamin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get noHp => $composableBuilder(
    column: $table.noHp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kelompok => $composableBuilder(
    column: $table.kelompok,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jenjang => $composableBuilder(
    column: $table.jenjang,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get setujuBiometrik => $composableBuilder(
    column: $table.setujuBiometrik,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> wajahRefs(
    Expression<bool> Function($$WajahTableFilterComposer f) f,
  ) {
    final $$WajahTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.wajah,
      getReferencedColumn: (t) => t.idJamaah,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WajahTableFilterComposer(
            $db: $db,
            $table: $db.wajah,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> absensiRefs(
    Expression<bool> Function($$AbsensiTableFilterComposer f) f,
  ) {
    final $$AbsensiTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.absensi,
      getReferencedColumn: (t) => t.idJamaah,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AbsensiTableFilterComposer(
            $db: $db,
            $table: $db.absensi,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$JamaahTableOrderingComposer
    extends Composer<_$AppDatabase, $JamaahTable> {
  $$JamaahTableOrderingComposer({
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

  ColumnOrderings<String> get kode => $composableBuilder(
    column: $table.kode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idSensus => $composableBuilder(
    column: $table.idSensus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nama => $composableBuilder(
    column: $table.nama,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get namaPanggilan => $composableBuilder(
    column: $table.namaPanggilan,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jenisKelamin => $composableBuilder(
    column: $table.jenisKelamin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get noHp => $composableBuilder(
    column: $table.noHp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kelompok => $composableBuilder(
    column: $table.kelompok,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jenjang => $composableBuilder(
    column: $table.jenjang,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get setujuBiometrik => $composableBuilder(
    column: $table.setujuBiometrik,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$JamaahTableAnnotationComposer
    extends Composer<_$AppDatabase, $JamaahTable> {
  $$JamaahTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kode =>
      $composableBuilder(column: $table.kode, builder: (column) => column);

  GeneratedColumn<String> get idSensus =>
      $composableBuilder(column: $table.idSensus, builder: (column) => column);

  GeneratedColumn<String> get nama =>
      $composableBuilder(column: $table.nama, builder: (column) => column);

  GeneratedColumn<String> get namaPanggilan => $composableBuilder(
    column: $table.namaPanggilan,
    builder: (column) => column,
  );

  GeneratedColumn<String> get jenisKelamin => $composableBuilder(
    column: $table.jenisKelamin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get noHp =>
      $composableBuilder(column: $table.noHp, builder: (column) => column);

  GeneratedColumn<String> get kelompok =>
      $composableBuilder(column: $table.kelompok, builder: (column) => column);

  GeneratedColumn<String> get jenjang =>
      $composableBuilder(column: $table.jenjang, builder: (column) => column);

  GeneratedColumn<bool> get setujuBiometrik => $composableBuilder(
    column: $table.setujuBiometrik,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => column,
  );

  Expression<T> wajahRefs<T extends Object>(
    Expression<T> Function($$WajahTableAnnotationComposer a) f,
  ) {
    final $$WajahTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.wajah,
      getReferencedColumn: (t) => t.idJamaah,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WajahTableAnnotationComposer(
            $db: $db,
            $table: $db.wajah,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> absensiRefs<T extends Object>(
    Expression<T> Function($$AbsensiTableAnnotationComposer a) f,
  ) {
    final $$AbsensiTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.absensi,
      getReferencedColumn: (t) => t.idJamaah,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AbsensiTableAnnotationComposer(
            $db: $db,
            $table: $db.absensi,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$JamaahTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JamaahTable,
          JamaahRow,
          $$JamaahTableFilterComposer,
          $$JamaahTableOrderingComposer,
          $$JamaahTableAnnotationComposer,
          $$JamaahTableCreateCompanionBuilder,
          $$JamaahTableUpdateCompanionBuilder,
          (JamaahRow, $$JamaahTableReferences),
          JamaahRow,
          PrefetchHooks Function({bool wajahRefs, bool absensiRefs})
        > {
  $$JamaahTableTableManager(_$AppDatabase db, $JamaahTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JamaahTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JamaahTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JamaahTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> kode = const Value.absent(),
                Value<String?> idSensus = const Value.absent(),
                Value<String> nama = const Value.absent(),
                Value<String?> namaPanggilan = const Value.absent(),
                Value<String?> jenisKelamin = const Value.absent(),
                Value<String?> noHp = const Value.absent(),
                Value<String?> kelompok = const Value.absent(),
                Value<String?> jenjang = const Value.absent(),
                Value<bool> setujuBiometrik = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> statusUpload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JamaahCompanion(
                id: id,
                kode: kode,
                idSensus: idSensus,
                nama: nama,
                namaPanggilan: namaPanggilan,
                jenisKelamin: jenisKelamin,
                noHp: noHp,
                kelompok: kelompok,
                jenjang: jenjang,
                setujuBiometrik: setujuBiometrik,
                deleted: deleted,
                updatedAt: updatedAt,
                statusUpload: statusUpload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> kode = const Value.absent(),
                Value<String?> idSensus = const Value.absent(),
                required String nama,
                Value<String?> namaPanggilan = const Value.absent(),
                Value<String?> jenisKelamin = const Value.absent(),
                Value<String?> noHp = const Value.absent(),
                Value<String?> kelompok = const Value.absent(),
                Value<String?> jenjang = const Value.absent(),
                Value<bool> setujuBiometrik = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                required DateTime updatedAt,
                Value<int> statusUpload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JamaahCompanion.insert(
                id: id,
                kode: kode,
                idSensus: idSensus,
                nama: nama,
                namaPanggilan: namaPanggilan,
                jenisKelamin: jenisKelamin,
                noHp: noHp,
                kelompok: kelompok,
                jenjang: jenjang,
                setujuBiometrik: setujuBiometrik,
                deleted: deleted,
                updatedAt: updatedAt,
                statusUpload: statusUpload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$JamaahTable, JamaahRow>(table),
                  $$JamaahTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({wajahRefs = false, absensiRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (wajahRefs) db.wajah,
                if (absensiRefs) db.absensi,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (wajahRefs)
                    await $_getPrefetchedDataByColumns<
                      JamaahRow,
                      $JamaahTable,
                      WajahRow,
                      $WajahTable
                    >(
                      currentTable: table,
                      referencedTable: $$JamaahTableReferences._wajahRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$JamaahTableReferences(db, table, p0).wajahRefs,
                      currentColumn: 'id',
                      referencedColumn: 'id_jamaah',
                      typedResults: items,
                    ),
                  if (absensiRefs)
                    await $_getPrefetchedDataByColumns<
                      JamaahRow,
                      $JamaahTable,
                      AbsensiRow,
                      $AbsensiTable
                    >(
                      currentTable: table,
                      referencedTable: $$JamaahTableReferences
                          ._absensiRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$JamaahTableReferences(db, table, p0).absensiRefs,
                      currentColumn: 'id',
                      referencedColumn: 'id_jamaah',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$JamaahTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JamaahTable,
      JamaahRow,
      $$JamaahTableFilterComposer,
      $$JamaahTableOrderingComposer,
      $$JamaahTableAnnotationComposer,
      $$JamaahTableCreateCompanionBuilder,
      $$JamaahTableUpdateCompanionBuilder,
      (JamaahRow, $$JamaahTableReferences),
      JamaahRow,
      PrefetchHooks Function({bool wajahRefs, bool absensiRefs})
    >;
typedef $$WajahTableCreateCompanionBuilder =
    WajahCompanion Function({
      required String id,
      required String idJamaah,
      required Uint8List embedding,
      required String versiModel,
      Value<String> sumber,
      Value<bool> deleted,
      required DateTime updatedAt,
      Value<int> statusUpload,
      Value<int> rowid,
    });
typedef $$WajahTableUpdateCompanionBuilder =
    WajahCompanion Function({
      Value<String> id,
      Value<String> idJamaah,
      Value<Uint8List> embedding,
      Value<String> versiModel,
      Value<String> sumber,
      Value<bool> deleted,
      Value<DateTime> updatedAt,
      Value<int> statusUpload,
      Value<int> rowid,
    });

final class $$WajahTableReferences
    extends BaseReferences<_$AppDatabase, $WajahTable, WajahRow> {
  $$WajahTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $JamaahTable _idJamaahTable(_$AppDatabase db) =>
      db.jamaah.createAlias('wajah__id_jamaah__jamaah__id');

  $$JamaahTableProcessedTableManager get idJamaah {
    final $_column = $_itemColumn<String>('id_jamaah')!;

    final manager = $$JamaahTableTableManager(
      $_db,
      $_db.jamaah,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_idJamaahTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$WajahTableFilterComposer extends Composer<_$AppDatabase, $WajahTable> {
  $$WajahTableFilterComposer({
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

  ColumnFilters<Uint8List> get embedding => $composableBuilder(
    column: $table.embedding,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get versiModel => $composableBuilder(
    column: $table.versiModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sumber => $composableBuilder(
    column: $table.sumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => ColumnFilters(column),
  );

  $$JamaahTableFilterComposer get idJamaah {
    final $$JamaahTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idJamaah,
      referencedTable: $db.jamaah,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JamaahTableFilterComposer(
            $db: $db,
            $table: $db.jamaah,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WajahTableOrderingComposer
    extends Composer<_$AppDatabase, $WajahTable> {
  $$WajahTableOrderingComposer({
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

  ColumnOrderings<Uint8List> get embedding => $composableBuilder(
    column: $table.embedding,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get versiModel => $composableBuilder(
    column: $table.versiModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sumber => $composableBuilder(
    column: $table.sumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => ColumnOrderings(column),
  );

  $$JamaahTableOrderingComposer get idJamaah {
    final $$JamaahTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idJamaah,
      referencedTable: $db.jamaah,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JamaahTableOrderingComposer(
            $db: $db,
            $table: $db.jamaah,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WajahTableAnnotationComposer
    extends Composer<_$AppDatabase, $WajahTable> {
  $$WajahTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<Uint8List> get embedding =>
      $composableBuilder(column: $table.embedding, builder: (column) => column);

  GeneratedColumn<String> get versiModel => $composableBuilder(
    column: $table.versiModel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sumber =>
      $composableBuilder(column: $table.sumber, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => column,
  );

  $$JamaahTableAnnotationComposer get idJamaah {
    final $$JamaahTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idJamaah,
      referencedTable: $db.jamaah,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JamaahTableAnnotationComposer(
            $db: $db,
            $table: $db.jamaah,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WajahTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WajahTable,
          WajahRow,
          $$WajahTableFilterComposer,
          $$WajahTableOrderingComposer,
          $$WajahTableAnnotationComposer,
          $$WajahTableCreateCompanionBuilder,
          $$WajahTableUpdateCompanionBuilder,
          (WajahRow, $$WajahTableReferences),
          WajahRow,
          PrefetchHooks Function({bool idJamaah})
        > {
  $$WajahTableTableManager(_$AppDatabase db, $WajahTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WajahTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WajahTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WajahTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> idJamaah = const Value.absent(),
                Value<Uint8List> embedding = const Value.absent(),
                Value<String> versiModel = const Value.absent(),
                Value<String> sumber = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> statusUpload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WajahCompanion(
                id: id,
                idJamaah: idJamaah,
                embedding: embedding,
                versiModel: versiModel,
                sumber: sumber,
                deleted: deleted,
                updatedAt: updatedAt,
                statusUpload: statusUpload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String idJamaah,
                required Uint8List embedding,
                required String versiModel,
                Value<String> sumber = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                required DateTime updatedAt,
                Value<int> statusUpload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WajahCompanion.insert(
                id: id,
                idJamaah: idJamaah,
                embedding: embedding,
                versiModel: versiModel,
                sumber: sumber,
                deleted: deleted,
                updatedAt: updatedAt,
                statusUpload: statusUpload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WajahTable, WajahRow>(table),
                  $$WajahTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({idJamaah = false}) {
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
                    if (idJamaah) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.idJamaah,
                                referencedTable: $$WajahTableReferences
                                    ._idJamaahTable(db),
                                referencedColumn: $$WajahTableReferences
                                    ._idJamaahTable(db)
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

typedef $$WajahTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WajahTable,
      WajahRow,
      $$WajahTableFilterComposer,
      $$WajahTableOrderingComposer,
      $$WajahTableAnnotationComposer,
      $$WajahTableCreateCompanionBuilder,
      $$WajahTableUpdateCompanionBuilder,
      (WajahRow, $$WajahTableReferences),
      WajahRow,
      PrefetchHooks Function({bool idJamaah})
    >;
typedef $$SesiTableCreateCompanionBuilder =
    SesiCompanion Function({
      required String id,
      required String tanggal,
      required DateTime jamBuka,
      Value<DateTime?> jamTutup,
      Value<String?> dibukaOleh,
      required String idHp,
      Value<String> status,
      Value<bool> ditutupOtomatis,
      Value<int> statusUpload,
      Value<int> rowid,
    });
typedef $$SesiTableUpdateCompanionBuilder =
    SesiCompanion Function({
      Value<String> id,
      Value<String> tanggal,
      Value<DateTime> jamBuka,
      Value<DateTime?> jamTutup,
      Value<String?> dibukaOleh,
      Value<String> idHp,
      Value<String> status,
      Value<bool> ditutupOtomatis,
      Value<int> statusUpload,
      Value<int> rowid,
    });

final class $$SesiTableReferences
    extends BaseReferences<_$AppDatabase, $SesiTable, SesiRow> {
  $$SesiTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AbsensiTable, List<AbsensiRow>> _absensiRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.absensi,
    aliasName: 'sesi__id__absensi__id_sesi',
  );

  $$AbsensiTableProcessedTableManager get absensiRefs {
    final manager = $$AbsensiTableTableManager(
      $_db,
      $_db.absensi,
    ).filter((f) => f.idSesi.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_absensiRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SesiTableFilterComposer extends Composer<_$AppDatabase, $SesiTable> {
  $$SesiTableFilterComposer({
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

  ColumnFilters<String> get tanggal => $composableBuilder(
    column: $table.tanggal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get jamBuka => $composableBuilder(
    column: $table.jamBuka,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get jamTutup => $composableBuilder(
    column: $table.jamTutup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dibukaOleh => $composableBuilder(
    column: $table.dibukaOleh,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idHp => $composableBuilder(
    column: $table.idHp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ditutupOtomatis => $composableBuilder(
    column: $table.ditutupOtomatis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> absensiRefs(
    Expression<bool> Function($$AbsensiTableFilterComposer f) f,
  ) {
    final $$AbsensiTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.absensi,
      getReferencedColumn: (t) => t.idSesi,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AbsensiTableFilterComposer(
            $db: $db,
            $table: $db.absensi,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SesiTableOrderingComposer extends Composer<_$AppDatabase, $SesiTable> {
  $$SesiTableOrderingComposer({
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

  ColumnOrderings<String> get tanggal => $composableBuilder(
    column: $table.tanggal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get jamBuka => $composableBuilder(
    column: $table.jamBuka,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get jamTutup => $composableBuilder(
    column: $table.jamTutup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dibukaOleh => $composableBuilder(
    column: $table.dibukaOleh,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idHp => $composableBuilder(
    column: $table.idHp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ditutupOtomatis => $composableBuilder(
    column: $table.ditutupOtomatis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SesiTableAnnotationComposer
    extends Composer<_$AppDatabase, $SesiTable> {
  $$SesiTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tanggal =>
      $composableBuilder(column: $table.tanggal, builder: (column) => column);

  GeneratedColumn<DateTime> get jamBuka =>
      $composableBuilder(column: $table.jamBuka, builder: (column) => column);

  GeneratedColumn<DateTime> get jamTutup =>
      $composableBuilder(column: $table.jamTutup, builder: (column) => column);

  GeneratedColumn<String> get dibukaOleh => $composableBuilder(
    column: $table.dibukaOleh,
    builder: (column) => column,
  );

  GeneratedColumn<String> get idHp =>
      $composableBuilder(column: $table.idHp, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get ditutupOtomatis => $composableBuilder(
    column: $table.ditutupOtomatis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => column,
  );

  Expression<T> absensiRefs<T extends Object>(
    Expression<T> Function($$AbsensiTableAnnotationComposer a) f,
  ) {
    final $$AbsensiTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.absensi,
      getReferencedColumn: (t) => t.idSesi,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AbsensiTableAnnotationComposer(
            $db: $db,
            $table: $db.absensi,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SesiTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SesiTable,
          SesiRow,
          $$SesiTableFilterComposer,
          $$SesiTableOrderingComposer,
          $$SesiTableAnnotationComposer,
          $$SesiTableCreateCompanionBuilder,
          $$SesiTableUpdateCompanionBuilder,
          (SesiRow, $$SesiTableReferences),
          SesiRow,
          PrefetchHooks Function({bool absensiRefs})
        > {
  $$SesiTableTableManager(_$AppDatabase db, $SesiTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SesiTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SesiTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SesiTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> tanggal = const Value.absent(),
                Value<DateTime> jamBuka = const Value.absent(),
                Value<DateTime?> jamTutup = const Value.absent(),
                Value<String?> dibukaOleh = const Value.absent(),
                Value<String> idHp = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> ditutupOtomatis = const Value.absent(),
                Value<int> statusUpload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SesiCompanion(
                id: id,
                tanggal: tanggal,
                jamBuka: jamBuka,
                jamTutup: jamTutup,
                dibukaOleh: dibukaOleh,
                idHp: idHp,
                status: status,
                ditutupOtomatis: ditutupOtomatis,
                statusUpload: statusUpload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String tanggal,
                required DateTime jamBuka,
                Value<DateTime?> jamTutup = const Value.absent(),
                Value<String?> dibukaOleh = const Value.absent(),
                required String idHp,
                Value<String> status = const Value.absent(),
                Value<bool> ditutupOtomatis = const Value.absent(),
                Value<int> statusUpload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SesiCompanion.insert(
                id: id,
                tanggal: tanggal,
                jamBuka: jamBuka,
                jamTutup: jamTutup,
                dibukaOleh: dibukaOleh,
                idHp: idHp,
                status: status,
                ditutupOtomatis: ditutupOtomatis,
                statusUpload: statusUpload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesiTable, SesiRow>(table),
                  $$SesiTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({absensiRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (absensiRefs) db.absensi],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (absensiRefs)
                    await $_getPrefetchedDataByColumns<
                      SesiRow,
                      $SesiTable,
                      AbsensiRow,
                      $AbsensiTable
                    >(
                      currentTable: table,
                      referencedTable: $$SesiTableReferences._absensiRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$SesiTableReferences(db, table, p0).absensiRefs,
                      currentColumn: 'id',
                      referencedColumn: 'id_sesi',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SesiTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SesiTable,
      SesiRow,
      $$SesiTableFilterComposer,
      $$SesiTableOrderingComposer,
      $$SesiTableAnnotationComposer,
      $$SesiTableCreateCompanionBuilder,
      $$SesiTableUpdateCompanionBuilder,
      (SesiRow, $$SesiTableReferences),
      SesiRow,
      PrefetchHooks Function({bool absensiRefs})
    >;
typedef $$AbsensiTableCreateCompanionBuilder =
    AbsensiCompanion Function({
      required String idJamaah,
      required String tanggal,
      required String idSesi,
      required DateTime jamMasuk,
      required String cara,
      Value<double?> skor,
      required String idHp,
      Value<int> statusUpload,
      Value<int> rowid,
    });
typedef $$AbsensiTableUpdateCompanionBuilder =
    AbsensiCompanion Function({
      Value<String> idJamaah,
      Value<String> tanggal,
      Value<String> idSesi,
      Value<DateTime> jamMasuk,
      Value<String> cara,
      Value<double?> skor,
      Value<String> idHp,
      Value<int> statusUpload,
      Value<int> rowid,
    });

final class $$AbsensiTableReferences
    extends BaseReferences<_$AppDatabase, $AbsensiTable, AbsensiRow> {
  $$AbsensiTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $JamaahTable _idJamaahTable(_$AppDatabase db) =>
      db.jamaah.createAlias('absensi__id_jamaah__jamaah__id');

  $$JamaahTableProcessedTableManager get idJamaah {
    final $_column = $_itemColumn<String>('id_jamaah')!;

    final manager = $$JamaahTableTableManager(
      $_db,
      $_db.jamaah,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_idJamaahTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SesiTable _idSesiTable(_$AppDatabase db) =>
      db.sesi.createAlias('absensi__id_sesi__sesi__id');

  $$SesiTableProcessedTableManager get idSesi {
    final $_column = $_itemColumn<String>('id_sesi')!;

    final manager = $$SesiTableTableManager(
      $_db,
      $_db.sesi,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_idSesiTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AbsensiTableFilterComposer
    extends Composer<_$AppDatabase, $AbsensiTable> {
  $$AbsensiTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get tanggal => $composableBuilder(
    column: $table.tanggal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get jamMasuk => $composableBuilder(
    column: $table.jamMasuk,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cara => $composableBuilder(
    column: $table.cara,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get skor => $composableBuilder(
    column: $table.skor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idHp => $composableBuilder(
    column: $table.idHp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => ColumnFilters(column),
  );

  $$JamaahTableFilterComposer get idJamaah {
    final $$JamaahTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idJamaah,
      referencedTable: $db.jamaah,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JamaahTableFilterComposer(
            $db: $db,
            $table: $db.jamaah,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesiTableFilterComposer get idSesi {
    final $$SesiTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idSesi,
      referencedTable: $db.sesi,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesiTableFilterComposer(
            $db: $db,
            $table: $db.sesi,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AbsensiTableOrderingComposer
    extends Composer<_$AppDatabase, $AbsensiTable> {
  $$AbsensiTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get tanggal => $composableBuilder(
    column: $table.tanggal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get jamMasuk => $composableBuilder(
    column: $table.jamMasuk,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cara => $composableBuilder(
    column: $table.cara,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get skor => $composableBuilder(
    column: $table.skor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idHp => $composableBuilder(
    column: $table.idHp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => ColumnOrderings(column),
  );

  $$JamaahTableOrderingComposer get idJamaah {
    final $$JamaahTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idJamaah,
      referencedTable: $db.jamaah,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JamaahTableOrderingComposer(
            $db: $db,
            $table: $db.jamaah,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesiTableOrderingComposer get idSesi {
    final $$SesiTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idSesi,
      referencedTable: $db.sesi,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesiTableOrderingComposer(
            $db: $db,
            $table: $db.sesi,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AbsensiTableAnnotationComposer
    extends Composer<_$AppDatabase, $AbsensiTable> {
  $$AbsensiTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get tanggal =>
      $composableBuilder(column: $table.tanggal, builder: (column) => column);

  GeneratedColumn<DateTime> get jamMasuk =>
      $composableBuilder(column: $table.jamMasuk, builder: (column) => column);

  GeneratedColumn<String> get cara =>
      $composableBuilder(column: $table.cara, builder: (column) => column);

  GeneratedColumn<double> get skor =>
      $composableBuilder(column: $table.skor, builder: (column) => column);

  GeneratedColumn<String> get idHp =>
      $composableBuilder(column: $table.idHp, builder: (column) => column);

  GeneratedColumn<int> get statusUpload => $composableBuilder(
    column: $table.statusUpload,
    builder: (column) => column,
  );

  $$JamaahTableAnnotationComposer get idJamaah {
    final $$JamaahTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idJamaah,
      referencedTable: $db.jamaah,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JamaahTableAnnotationComposer(
            $db: $db,
            $table: $db.jamaah,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesiTableAnnotationComposer get idSesi {
    final $$SesiTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idSesi,
      referencedTable: $db.sesi,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesiTableAnnotationComposer(
            $db: $db,
            $table: $db.sesi,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AbsensiTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AbsensiTable,
          AbsensiRow,
          $$AbsensiTableFilterComposer,
          $$AbsensiTableOrderingComposer,
          $$AbsensiTableAnnotationComposer,
          $$AbsensiTableCreateCompanionBuilder,
          $$AbsensiTableUpdateCompanionBuilder,
          (AbsensiRow, $$AbsensiTableReferences),
          AbsensiRow,
          PrefetchHooks Function({bool idJamaah, bool idSesi})
        > {
  $$AbsensiTableTableManager(_$AppDatabase db, $AbsensiTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AbsensiTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AbsensiTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AbsensiTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> idJamaah = const Value.absent(),
                Value<String> tanggal = const Value.absent(),
                Value<String> idSesi = const Value.absent(),
                Value<DateTime> jamMasuk = const Value.absent(),
                Value<String> cara = const Value.absent(),
                Value<double?> skor = const Value.absent(),
                Value<String> idHp = const Value.absent(),
                Value<int> statusUpload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AbsensiCompanion(
                idJamaah: idJamaah,
                tanggal: tanggal,
                idSesi: idSesi,
                jamMasuk: jamMasuk,
                cara: cara,
                skor: skor,
                idHp: idHp,
                statusUpload: statusUpload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String idJamaah,
                required String tanggal,
                required String idSesi,
                required DateTime jamMasuk,
                required String cara,
                Value<double?> skor = const Value.absent(),
                required String idHp,
                Value<int> statusUpload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AbsensiCompanion.insert(
                idJamaah: idJamaah,
                tanggal: tanggal,
                idSesi: idSesi,
                jamMasuk: jamMasuk,
                cara: cara,
                skor: skor,
                idHp: idHp,
                statusUpload: statusUpload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AbsensiTable, AbsensiRow>(table),
                  $$AbsensiTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({idJamaah = false, idSesi = false}) {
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
                    if (idJamaah) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.idJamaah,
                                referencedTable: $$AbsensiTableReferences
                                    ._idJamaahTable(db),
                                referencedColumn: $$AbsensiTableReferences
                                    ._idJamaahTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (idSesi) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.idSesi,
                                referencedTable: $$AbsensiTableReferences
                                    ._idSesiTable(db),
                                referencedColumn: $$AbsensiTableReferences
                                    ._idSesiTable(db)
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

typedef $$AbsensiTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AbsensiTable,
      AbsensiRow,
      $$AbsensiTableFilterComposer,
      $$AbsensiTableOrderingComposer,
      $$AbsensiTableAnnotationComposer,
      $$AbsensiTableCreateCompanionBuilder,
      $$AbsensiTableUpdateCompanionBuilder,
      (AbsensiRow, $$AbsensiTableReferences),
      AbsensiRow,
      PrefetchHooks Function({bool idJamaah, bool idSesi})
    >;
typedef $$PengaturanTableCreateCompanionBuilder =
    PengaturanCompanion Function({
      required String kunci,
      required String nilai,
      Value<int> rowid,
    });
typedef $$PengaturanTableUpdateCompanionBuilder =
    PengaturanCompanion Function({
      Value<String> kunci,
      Value<String> nilai,
      Value<int> rowid,
    });

class $$PengaturanTableFilterComposer
    extends Composer<_$AppDatabase, $PengaturanTable> {
  $$PengaturanTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get kunci => $composableBuilder(
    column: $table.kunci,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nilai => $composableBuilder(
    column: $table.nilai,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PengaturanTableOrderingComposer
    extends Composer<_$AppDatabase, $PengaturanTable> {
  $$PengaturanTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get kunci => $composableBuilder(
    column: $table.kunci,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nilai => $composableBuilder(
    column: $table.nilai,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PengaturanTableAnnotationComposer
    extends Composer<_$AppDatabase, $PengaturanTable> {
  $$PengaturanTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get kunci =>
      $composableBuilder(column: $table.kunci, builder: (column) => column);

  GeneratedColumn<String> get nilai =>
      $composableBuilder(column: $table.nilai, builder: (column) => column);
}

class $$PengaturanTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PengaturanTable,
          PengaturanRow,
          $$PengaturanTableFilterComposer,
          $$PengaturanTableOrderingComposer,
          $$PengaturanTableAnnotationComposer,
          $$PengaturanTableCreateCompanionBuilder,
          $$PengaturanTableUpdateCompanionBuilder,
          (
            PengaturanRow,
            BaseReferences<_$AppDatabase, $PengaturanTable, PengaturanRow>,
          ),
          PengaturanRow,
          PrefetchHooks Function()
        > {
  $$PengaturanTableTableManager(_$AppDatabase db, $PengaturanTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PengaturanTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PengaturanTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PengaturanTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> kunci = const Value.absent(),
                Value<String> nilai = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) =>
                  PengaturanCompanion(kunci: kunci, nilai: nilai, rowid: rowid),
          createCompanionCallback:
              ({
                required String kunci,
                required String nilai,
                Value<int> rowid = const Value.absent(),
              }) => PengaturanCompanion.insert(
                kunci: kunci,
                nilai: nilai,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PengaturanTable, PengaturanRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PengaturanTable,
                    PengaturanRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PengaturanTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PengaturanTable,
      PengaturanRow,
      $$PengaturanTableFilterComposer,
      $$PengaturanTableOrderingComposer,
      $$PengaturanTableAnnotationComposer,
      $$PengaturanTableCreateCompanionBuilder,
      $$PengaturanTableUpdateCompanionBuilder,
      (
        PengaturanRow,
        BaseReferences<_$AppDatabase, $PengaturanTable, PengaturanRow>,
      ),
      PengaturanRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$JamaahTableTableManager get jamaah =>
      $$JamaahTableTableManager(_db, _db.jamaah);
  $$WajahTableTableManager get wajah =>
      $$WajahTableTableManager(_db, _db.wajah);
  $$SesiTableTableManager get sesi => $$SesiTableTableManager(_db, _db.sesi);
  $$AbsensiTableTableManager get absensi =>
      $$AbsensiTableTableManager(_db, _db.absensi);
  $$PengaturanTableTableManager get pengaturan =>
      $$PengaturanTableTableManager(_db, _db.pengaturan);
}
