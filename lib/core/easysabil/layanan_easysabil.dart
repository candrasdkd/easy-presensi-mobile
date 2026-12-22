import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../format.dart';
import 'easysabil.dart';

abstract final class _Kunci {
  static const uid = 'easysabil_uid';
  static const email = 'easysabil_email';
  static const refresh = 'easysabil_refresh';
  static String terkirim(String tanggal) => 'easysabil_terkirim_$tanggal';
}

class RingkasanKirim {
  const RingkasanKirim({
    required this.perKelompok,
    required this.tanpaIdSensus,
    required this.tanpaKelompok,
  });
  final List<HasilKelompok> perKelompok;

  /// Hadir tapi tidak punya ID sensus: tidak bisa dicocokkan di EasySabil.
  final int tanpaIdSensus;
  final int tanpaKelompok;

  int get diisi => perKelompok.fold(0, (a, h) => a + h.diisi);
  int get dilewati => perKelompok.fold(0, (a, h) => a + h.dilewati);
  bool get adaGalat => perKelompok.any((h) => h.galat != null);
}

/// Login pengurus EasySabil dan kirim kehadiran per tanggal.
class LayananEasySabil {
  LayananEasySabil(this.db, {AlamatFirebase? alamat, KlienEasySabil? klien})
    : _klien = klien ?? KlienEasySabil(alamat ?? AlamatFirebase.dariEnv),
      _alamat = alamat ?? AlamatFirebase.dariEnv;

  final AppDatabase db;
  final KlienEasySabil _klien;
  final AlamatFirebase _alamat;

  bool get terkonfigurasi => _alamat.terisi;

  Future<AkunEasySabil?> akun() async {
    final uid = await db.bacaPengaturan(_Kunci.uid);
    final email = await db.bacaPengaturan(_Kunci.email);
    final r = await db.bacaPengaturan(_Kunci.refresh);
    if (uid == null || email == null || r == null || r.isEmpty) return null;
    return AkunEasySabil(uid: uid, email: email, refreshToken: r);
  }

  Stream<String?> pantauEmail() => db.pantauPengaturan(_Kunci.email);

  Future<DateTime?> terakhirTerkirim(String tanggal) async => DateTime.tryParse(
    await db.bacaPengaturan(_Kunci.terkirim(tanggal)) ?? '',
  );

  /// Login; ditolak kalau akun belum aktif di EasySabil.
  Future<ProfilPengurus> masuk(String email, String password) async {
    final a = await _klien.masuk(email.trim(), password);
    final p = await _klien.profil(a.uid);
    if (!p.aktif) {
      throw const GagalEasySabil(
        'Akun EasySabil ini belum disetujui atau tidak aktif',
      );
    }
    await db.simpanPengaturan(_Kunci.uid, a.uid);
    await db.simpanPengaturan(_Kunci.email, a.email);
    await db.simpanPengaturan(_Kunci.refresh, a.refreshToken);
    return p;
  }

  Future<void> keluar() async {
    await db.simpanPengaturan(_Kunci.refresh, '');
    await (db.delete(db.pengaturan)..where(
          (t) => t.kunci.isIn([_Kunci.uid, _Kunci.email, _Kunci.refresh]),
        ))
        .go();
  }

  /// Daftar hadir [tanggal] dari database HP (sinkron dulu supaya absen
  /// dari HP lain ikut).
  Future<(List<HadirKirim>, int, int)> _hadir(String tanggal) async {
    final rows = await (db.select(db.absensi).join([
      innerJoin(db.jamaah, db.jamaah.id.equalsExp(db.absensi.idJamaah)),
    ])..where(db.absensi.tanggal.equals(tanggal))).get();
    final hadir = <HadirKirim>[];
    var tanpaId = 0, tanpaKelompok = 0;
    for (final r in rows) {
      final j = r.readTable(db.jamaah);
      final a = r.readTable(db.absensi);
      if (j.idSensus == null || j.idSensus!.isEmpty) {
        tanpaId++;
      } else if (j.kelompok == null || j.kelompok!.trim().isEmpty) {
        tanpaKelompok++;
      } else {
        hadir.add(
          HadirKirim(
            idSensus: j.idSensus!,
            kelompok: j.kelompok!.trim(),
            jam: formatJam(a.jamMasuk).replaceAll('.', ':'),
          ),
        );
      }
    }
    return (hadir, tanpaId, tanpaKelompok);
  }

  Future<RingkasanKirim> kirim(String tanggal) async {
    final a = await akun();
    if (a == null) throw const GagalEasySabil('Belum login EasySabil');
    final refreshBaru = await _klien.pulihkan(a.refreshToken);
    if (refreshBaru != a.refreshToken) {
      await db.simpanPengaturan(_Kunci.refresh, refreshBaru);
    }
    final profil = await _klien.profil(a.uid);
    if (!profil.aktif) {
      throw const GagalEasySabil('Akun EasySabil ini tidak aktif lagi');
    }
    final (hadir, tanpaId, tanpaKelompok) = await _hadir(tanggal);
    final hasil = hadir.isEmpty
        ? const <HasilKelompok>[]
        : await _klien.kirim(
            akun: a,
            profil: profil,
            tanggal: tanggal,
            hadir: hadir,
          );
    final r = RingkasanKirim(
      perKelompok: hasil,
      tanpaIdSensus: tanpaId,
      tanpaKelompok: tanpaKelompok,
    );
    if (!r.adaGalat && hasil.isNotEmpty) {
      await db.simpanPengaturan(
        _Kunci.terkirim(tanggal),
        DateTime.now().toIso8601String(),
      );
    }
    return r;
  }
}
