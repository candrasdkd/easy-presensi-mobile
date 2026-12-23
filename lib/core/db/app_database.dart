import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// Kunci di tabel `pengaturan`.
abstract final class KunciPengaturan {
  static const idHp = 'id_hp';
  static const pinSalt = 'pin_salt';
  static const pinHash = 'pin_hash';

  /// Jumlah PIN salah berturut-turut, dan sampai kapan PIN dikunci (ms epoch).
  static const pinSalah = 'pin_salah';
  static const pinKunciSampai = 'pin_kunci_sampai';
  static const lastSyncAt = 'last_sync_at';

  /// Terakhir kali data HP ini berhasil dikirim (lastSyncAt = diambil).
  static const lastKirimAt = 'last_kirim_at';
  static const ambangSkor = 'ambang_skor';
  static const selisihSkor = 'selisih_skor';

  /// '1' = jamaah harus berkedip saat scan (anti foto). Default mati.
  static const wajibKedip = 'wajib_kedip';

  /// '0' = scan tanpa nada. Default bersuara.
  static const suaraAbsen = 'suara_absen';

  /// Detik tanpa wajah sebelum kamera scan istirahat; '0' = tidak pernah.
  static const batasIdle = 'batas_idle';
}

/// Nilai bawaan pengaturan.
abstract final class BawaanPengaturan {
  static const ambangSkor = 0.75;
  static const selisihSkor = 0.10;
  static const batasIdleDetik = 30;
}

/// Tanggal lokal dalam format YYYY-MM-DD.
String formatTanggal(DateTime waktu) {
  final w = waktu.toLocal();
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${w.year}-${dua(w.month)}-${dua(w.day)}';
}

const _indeksIdSensus =
    'CREATE UNIQUE INDEX IF NOT EXISTS jamaah_id_sensus '
    'ON jamaah (id_sensus)';

@DriftDatabase(tables: [Jamaah, Wajah, Sesi, Absensi, Pengaturan])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _buka());

  static QueryExecutor _buka() => driftDatabase(name: 'absensi_pengajian');

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(_indeksIdSensus);
    },
    onUpgrade: (m, dari, ke) async {
      if (dari < 2) {
        await m.addColumn(jamaah, jamaah.kelompok);
        await m.addColumn(jamaah, jamaah.jenjang);
      }
      if (dari < 3) {
        await m.addColumn(jamaah, jamaah.idSensus);
        await customStatement(_indeksIdSensus);
      }
      if (dari < 4) {
        await m.addColumn(jamaah, jamaah.namaPanggilan);
      }
      if (dari < 5) {
        await m.addColumn(wajah, wajah.sumber);
      }
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Berdetak sekali di awal, lalu setiap kali salah satu [tabel] berubah.
  ///
  /// Nama tabel ikut ditulis di SQL: drift memakai satu stream untuk semua
  /// query yang teksnya sama tanpa melihat `readsFrom`, jadi dua `SELECT 1`
  /// untuk tabel berbeda hanya mengikuti tabel milik yang pertama.
  Stream<void> pantauTabel(Set<TableInfo> tabel) {
    final nama = [for (final t in tabel) t.actualTableName]..sort();
    return customSelect(
      'SELECT 1 /* ${nama.join(', ')} */',
      readsFrom: tabel,
    ).watch();
  }

  // ---------- Pengaturan ----------

  Future<String?> bacaPengaturan(String kunci) async {
    final row = await (select(
      pengaturan,
    )..where((t) => t.kunci.equals(kunci))).getSingleOrNull();
    return row?.nilai;
  }

  Future<void> simpanPengaturan(String kunci, String nilai) =>
      into(pengaturan).insertOnConflictUpdate(
        PengaturanCompanion.insert(kunci: kunci, nilai: nilai),
      );

  Stream<String?> pantauPengaturan(String kunci) =>
      (select(pengaturan)..where((t) => t.kunci.equals(kunci)))
          .watchSingleOrNull()
          .map((r) => r?.nilai);

  Future<bool> wajibKedip() async =>
      await bacaPengaturan(KunciPengaturan.wajibKedip) == '1';

  Future<void> aturWajibKedip(bool wajib) =>
      simpanPengaturan(KunciPengaturan.wajibKedip, wajib ? '1' : '0');

  Future<bool> suaraAbsen() async =>
      await bacaPengaturan(KunciPengaturan.suaraAbsen) != '0';

  Future<void> aturSuaraAbsen(bool nyala) =>
      simpanPengaturan(KunciPengaturan.suaraAbsen, nyala ? '1' : '0');

  Future<double> ambangSkor() async =>
      double.tryParse(await bacaPengaturan(KunciPengaturan.ambangSkor) ?? '') ??
      BawaanPengaturan.ambangSkor;

  Future<double> selisihSkor() async =>
      double.tryParse(
        await bacaPengaturan(KunciPengaturan.selisihSkor) ?? '',
      ) ??
      BawaanPengaturan.selisihSkor;

  /// 0 = kamera tidak pernah istirahat.
  Future<int> batasIdleDetik() async =>
      int.tryParse(await bacaPengaturan(KunciPengaturan.batasIdle) ?? '') ??
      BawaanPengaturan.batasIdleDetik;

  /// ID unik HP ini, dibuat sekali saat pertama dipakai.
  Future<String> idHp() async {
    final ada = await bacaPengaturan(KunciPengaturan.idHp);
    if (ada != null) return ada;
    final baru = const Uuid().v4();
    await simpanPengaturan(KunciPengaturan.idHp, baru);
    return baru;
  }

  // ---------- Sesi & absensi ----------

  /// Sesi terbuka milik HP ini (sesi HP lain hasil sinkron tidak dihitung).
  Stream<SesiRow?> pantauSesiTerbuka() async* {
    final hp = await idHp();
    yield* (select(sesi)
          ..where((t) => t.status.equals('buka') & t.idHp.equals(hp))
          ..orderBy([(t) => OrderingTerm.desc(t.jamBuka)])
          ..limit(1))
        .watchSingleOrNull();
  }

  /// (jamaah aktif, jamaah aktif yang sudah punya wajah).
  Future<(int, int)> jumlahJamaahDanWajah() async {
    final r = await customSelect(
      'SELECT COUNT(*) AS total, '
      'SUM(EXISTS (SELECT 1 FROM wajah w WHERE w.id_jamaah = j.id '
      'AND w.deleted = 0)) AS berwajah '
      'FROM jamaah j WHERE j.deleted = 0',
      readsFrom: {jamaah, wajah},
    ).getSingle();
    return (r.read<int>('total'), r.read<int?>('berwajah') ?? 0);
  }

  /// Jumlah hadir per tanggal untuk [n] pertemuan terakhir, urut lama → baru.
  Future<List<(String, int)>> riwayatHadir(int n) async {
    final rows = await customSelect(
      'SELECT t.tanggal AS tanggal, '
      '(SELECT COUNT(*) FROM absensi a WHERE a.tanggal = t.tanggal) AS hadir '
      'FROM (SELECT tanggal FROM sesi UNION SELECT tanggal FROM absensi) t '
      'ORDER BY t.tanggal DESC LIMIT ?',
      variables: [Variable.withInt(n)],
      readsFrom: {sesi, absensi},
    ).get();
    return [
      for (final r in rows.reversed)
        (r.read<String>('tanggal'), r.read<int>('hadir')),
    ];
  }

  Future<int> jumlahHadir(String tanggal) async {
    final n = absensi.idJamaah.count();
    final q = selectOnly(absensi)
      ..addColumns([n])
      ..where(absensi.tanggal.equals(tanggal));
    return (await q.getSingle()).read(n) ?? 0;
  }

  /// Menyimpan absensi. Mengembalikan false kalau jamaah sudah tercatat
  /// pada tanggal itu (kunci `(id_jamaah, tanggal)`), tanpa menimpa data lama.
  Future<bool> catatAbsensi(AbsensiCompanion data) => transaction(() async {
    final ada =
        await (select(absensi)..where(
              (t) =>
                  t.idJamaah.equals(data.idJamaah.value) &
                  t.tanggal.equals(data.tanggal.value),
            ))
            .getSingleOrNull();
    if (ada != null) return false;
    await into(absensi).insert(data);
    return true;
  });

  /// Data HP ini yang belum terkirim ke server, dirinci per jenis.
  Future<BelumTerkirim> hitungBelumTerkirim() =>
      _belumTerkirim().getSingle().then(BelumTerkirim._dariBaris);

  Future<int> jumlahBelumUpload() => hitungBelumTerkirim().then((b) => b.total);

  /// Seperti [jumlahBelumUpload], diperbarui setiap kali datanya berubah.
  Stream<int> pantauBelumUpload() => _belumTerkirim()
      .watchSingle()
      .map((r) => BelumTerkirim._dariBaris(r).total)
      .distinct();

  Selectable<QueryRow> _belumTerkirim() => customSelect(
    'SELECT '
    '(SELECT COUNT(*) FROM jamaah WHERE status_upload = 0) AS jamaah, '
    '(SELECT COUNT(DISTINCT id_jamaah) FROM wajah '
    'WHERE status_upload = 0) AS wajah, '
    '(SELECT COUNT(*) FROM sesi WHERE status_upload = 0) AS sesi, '
    '(SELECT COUNT(*) FROM absensi WHERE status_upload = 0) AS absensi',
    readsFrom: {jamaah, wajah, sesi, absensi},
  );
}

/// Jumlah data yang belum terkirim, dalam satuan yang dipahami pengurus:
/// wajah dihitung per **orang**, bukan per sampel (satu orang 5 sampel).
class BelumTerkirim {
  const BelumTerkirim({
    this.jamaah = 0,
    this.wajah = 0,
    this.sesi = 0,
    this.absensi = 0,
  });

  BelumTerkirim._dariBaris(QueryRow r)
    : this(
        jamaah: r.read<int>('jamaah'),
        wajah: r.read<int>('wajah'),
        sesi: r.read<int>('sesi'),
        absensi: r.read<int>('absensi'),
      );

  final int jamaah;
  final int wajah;
  final int sesi;
  final int absensi;

  int get total => jamaah + wajah + sesi + absensi;

  /// Mis. "8 absen · 2 wajah · 1 sesi". Kosong kalau tidak ada.
  String get teks => [
    if (absensi > 0) '$absensi absen',
    if (wajah > 0) '$wajah wajah',
    if (jamaah > 0) '$jamaah data jamaah',
    if (sesi > 0) '$sesi sesi',
  ].join(' · ');
}
