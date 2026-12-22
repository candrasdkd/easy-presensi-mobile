// Pola `kolom.check(kolom...)` adalah cara drift menulis CHECK constraint.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

// Skema lokal = skema server (supabase/migrations) + kolom khusus HP:
// `status_upload` (0 = belum terkirim, 1 = sudah) dan `sesi.status`.
// Semua ID berupa UUID yang dibuat di HP supaya tidak bentrok antar-HP.

@DataClassName('JamaahRow')
class Jamaah extends Table {
  TextColumn get id => text()();
  TextColumn get kode => text().nullable().unique()();

  /// ID jamaah di aplikasi sensus (EasySabil). Tetap walau nama diganti,
  /// jadi dipakai untuk mencocokkan saat impor ulang. Unik lewat indeks
  /// `jamaah_id_sensus` (dibuat di migrasi).
  TextColumn get idSensus => text().nullable()();
  TextColumn get nama => text()();

  /// Nama panggilan (dari sensus). Kosong = sama dengan [nama].
  TextColumn get namaPanggilan => text().nullable()();
  TextColumn get jenisKelamin => text().nullable()();
  TextColumn get noHp => text().nullable()();
  TextColumn get kelompok => text().nullable()();
  TextColumn get jenjang => text().nullable()();
  BoolColumn get setujuBiometrik =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get statusUpload => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('WajahRow')
class Wajah extends Table {
  TextColumn get id => text()();
  TextColumn get idJamaah => text().references(Jamaah, #id)();

  /// 192 angka float32 (768 byte). Bukan foto.
  BlobColumn get embedding => blob()();
  TextColumn get versiModel => text()();

  /// 'daftar' = diambil saat pendaftaran (tidak pernah diganti otomatis);
  /// 'otomatis' = dipelajari dari scan absensi yang sangat yakin.
  TextColumn get sumber => text()
      .withDefault(const Constant('daftar'))
      .check(sumber.isIn(const ['daftar', 'otomatis']))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get statusUpload => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SesiRow')
class Sesi extends Table {
  TextColumn get id => text()();

  /// Format YYYY-MM-DD, zona Asia/Jakarta.
  TextColumn get tanggal => text()();
  DateTimeColumn get jamBuka => dateTime()();
  DateTimeColumn get jamTutup => dateTime().nullable()();
  TextColumn get dibukaOleh => text().nullable()();
  TextColumn get idHp => text()();
  TextColumn get status => text()
      .withDefault(const Constant('buka'))
      .check(status.isIn(const ['buka', 'tutup']))();
  BoolColumn get ditutupOtomatis =>
      boolean().withDefault(const Constant(false))();
  IntColumn get statusUpload => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AbsensiRow')
class Absensi extends Table {
  TextColumn get idJamaah => text().references(Jamaah, #id)();
  TextColumn get tanggal => text()();
  TextColumn get idSesi => text().references(Sesi, #id)();
  DateTimeColumn get jamMasuk => dateTime()();
  TextColumn get cara => text().check(cara.isIn(const ['wajah', 'manual']))();

  /// Skor kemiripan saat scan; null kalau absen manual.
  RealColumn get skor => real().nullable()();
  TextColumn get idHp => text()();
  IntColumn get statusUpload => integer().withDefault(const Constant(0))();

  /// Kunci anti-duplikat: satu jamaah satu kali per tanggal.
  @override
  Set<Column> get primaryKey => {idJamaah, tanggal};
}

@DataClassName('PengaturanRow')
class Pengaturan extends Table {
  TextColumn get kunci => text()();
  TextColumn get nilai => text()();

  @override
  Set<Column> get primaryKey => {kunci};
}
