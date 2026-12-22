import 'package:drift/drift.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../db/app_database.dart';
import '../format.dart';
import 'easysabil.dart';

abstract final class _Kunci {
  static const uid = 'easysabil_uid';
  static const email = 'easysabil_email';

  /// Dulu refresh token disimpan di tabel pengaturan dengan kunci ini.
  /// Sekarang di [TokenAman]; sisa lama dipindahkan lalu dihapus.
  static const refreshLama = 'easysabil_refresh';
  static String terkirim(String tanggal) => 'easysabil_terkirim_$tanggal';
}

/// Tempat refresh token EasySabil. Token ini cukup untuk masuk ke EasySabil
/// atas nama pengurus, jadi tidak disimpan di database biasa.
abstract interface class TempatToken {
  Future<String?> baca();
  Future<void> simpan(String token);
  Future<void> hapus();
}

/// Disimpan terenkripsi dengan kunci dari Android Keystore.
class TokenAman implements TempatToken {
  const TokenAman([this._s = const FlutterSecureStorage()]);
  final FlutterSecureStorage _s;
  static const _kunci = 'easysabil_refresh';

  @override
  Future<String?> baca() => _s.read(key: _kunci);

  @override
  Future<void> simpan(String token) => _s.write(key: _kunci, value: token);

  @override
  Future<void> hapus() => _s.delete(key: _kunci);
}

/// Untuk test.
class TokenMemori implements TempatToken {
  String? isi;

  @override
  Future<String?> baca() async => isi;

  @override
  Future<void> simpan(String token) async => isi = token;

  @override
  Future<void> hapus() async => isi = null;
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
  LayananEasySabil(
    this.db, {
    AlamatFirebase? alamat,
    KlienEasySabil? klien,
    TempatToken? token,
  }) : _klien = klien ?? KlienEasySabil(alamat ?? AlamatFirebase.dariEnv),
       _alamat = alamat ?? AlamatFirebase.dariEnv,
       _token = token ?? const TokenAman();

  final AppDatabase db;
  final KlienEasySabil _klien;
  final AlamatFirebase _alamat;
  final TempatToken _token;

  bool get terkonfigurasi => _alamat.terisi;

  Future<AkunEasySabil?> akun() async {
    await _pindahkanTokenLama();
    final uid = await db.bacaPengaturan(_Kunci.uid);
    final email = await db.bacaPengaturan(_Kunci.email);
    final r = await _token.baca();
    if (uid == null || email == null || r == null || r.isEmpty) return null;
    return AkunEasySabil(uid: uid, email: email, refreshToken: r);
  }

  /// Versi lama menyimpan refresh token di tabel pengaturan.
  Future<void> _pindahkanTokenLama() async {
    final lama = await db.bacaPengaturan(_Kunci.refreshLama);
    if (lama == null) return;
    if (lama.isNotEmpty) await _token.simpan(lama);
    await _hapusPengaturan([_Kunci.refreshLama]);
  }

  Future<void> _hapusPengaturan(List<String> kunci) =>
      (db.delete(db.pengaturan)..where((t) => t.kunci.isIn(kunci))).go();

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
    await _token.simpan(a.refreshToken);
    await _hapusPengaturan([_Kunci.refreshLama]);
    await db.simpanPengaturan(_Kunci.uid, a.uid);
    await db.simpanPengaturan(_Kunci.email, a.email);
    return p;
  }

  Future<void> keluar() async {
    await _token.hapus();
    await _hapusPengaturan([_Kunci.uid, _Kunci.email, _Kunci.refreshLama]);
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
    if (refreshBaru != a.refreshToken) await _token.simpan(refreshBaru);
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
