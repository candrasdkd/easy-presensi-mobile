import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../face/face_matcher.dart';
import 'server_sinkron.dart';

class HasilSinkron {
  const HasilSinkron({required this.diterima, required this.terkirim});

  /// Baris dari server yang disimpan/diperbarui di HP ini, per tabel.
  final Map<String, int> diterima;

  /// Baris dari HP ini yang terkirim ke server, per tabel.
  final Map<String, int> terkirim;

  int get totalDiterima => diterima.values.fold(0, (a, b) => a + b);
  int get totalTerkirim => terkirim.values.fold(0, (a, b) => a + b);
}

/// Sinkron dua arah HP ↔ server.
///
/// 1. **Unduh** dulu semua yang berubah di server sejak sinkron terakhir
///    (per tabel, memakai `updated_at` dari jam server). Data yang diubah di
///    HP ini tapi belum terkirim tidak ditimpa — kecuali absensi: catatan
///    yang sudah ada di server selalu menang (kunci `(id_jamaah, tanggal)`).
/// 2. **Unggah** semua baris `status_upload = 0`, berurutan jamaah → wajah →
///    sesi → absensi. Absensi yang sudah ada di server tidak ditimpa.
///
/// Aman diulang: kalau terputus di tengah, yang belum selesai dikirim lagi
/// di sinkron berikutnya.
class MesinSinkron {
  MesinSinkron(this.db, this.server, {this.ukuranHalaman = 500});

  final AppDatabase db;
  final ServerSinkron server;
  final int ukuranHalaman;

  /// Unduhan mengulang sedikit ke belakang supaya baris yang di-commit
  /// bersamaan dengan unduhan sebelumnya tidak terlewat.
  static const _tumpang = Duration(minutes: 2);

  static const _tabel = ['jamaah', 'wajah', 'sesi', 'absensi'];

  Future<HasilSinkron> jalankan({void Function(String)? kabar}) async {
    final diterima = <String, int>{};
    for (final t in _tabel) {
      kabar?.call('Mengunduh $t…');
      diterima[t] = await _unduh(t);
    }
    final terkirim = <String, int>{};
    final idHp = await db.idHp();
    kabar?.call('Mengirim jamaah…');
    terkirim['jamaah'] = await _kirimJamaah();
    kabar?.call('Mengirim wajah…');
    terkirim['wajah'] = await _kirimWajah();
    kabar?.call('Mengirim sesi…');
    terkirim['sesi'] = await _kirimSesi(idHp);
    kabar?.call('Mengirim absensi…');
    terkirim['absensi'] = await _kirimAbsensi();
    await db.simpanPengaturan(
      KunciPengaturan.lastSyncAt,
      DateTime.now().toUtc().toIso8601String(),
    );
    return HasilSinkron(diterima: diterima, terkirim: terkirim);
  }

  // ---------------------------------------------------------------- unduh

  Future<int> _unduh(String tabel) async {
    final kunciKursor = 'kursor_$tabel';
    final kursor = await db.bacaPengaturan(kunciKursor);
    final sejak = kursor == null
        ? null
        : DateTime.parse(kursor).subtract(_tumpang).toUtc().toIso8601String();

    var total = 0;
    String? terbaru = kursor;
    for (var dari = 0; ; dari += ukuranHalaman) {
      final baris = await server.ambil(
        tabel,
        sejak: sejak,
        dari: dari,
        jumlah: ukuranHalaman,
      );
      if (baris.isEmpty) break;
      await db.transaction(() async {
        for (final b in baris) {
          if (await _simpanDariServer(tabel, b)) total++;
          final u = b['updated_at'] as String?;
          if (u != null &&
              (terbaru == null ||
                  DateTime.parse(u).isAfter(DateTime.parse(terbaru!)))) {
            terbaru = u;
          }
        }
      });
      if (baris.length < ukuranHalaman) break;
    }
    if (terbaru != null && terbaru != kursor) {
      await db.simpanPengaturan(kunciKursor, terbaru!);
    }
    return total;
  }

  /// True kalau baris disimpan/diubah di HP.
  Future<bool> _simpanDariServer(String tabel, Map<String, dynamic> b) async {
    switch (tabel) {
      case 'jamaah':
        final id = b['id'] as String;
        final lokal = await (db.select(
          db.jamaah,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (lokal != null && lokal.statusUpload == 0) return false;
        final data = JamaahCompanion.insert(
          id: id,
          nama: b['nama'] as String,
          namaPanggilan: Value(b['nama_panggilan'] as String?),
          kode: Value(b['kode'] as String?),
          idSensus: Value(b['id_sensus'] as String?),
          jenisKelamin: Value(b['jenis_kelamin'] as String?),
          noHp: Value(b['no_hp'] as String?),
          kelompok: Value(b['kelompok'] as String?),
          jenjang: Value(b['jenjang'] as String?),
          setujuBiometrik: Value(b['setuju_biometrik'] as bool? ?? false),
          deleted: Value(b['deleted'] as bool? ?? false),
          updatedAt: _waktu(b['updated_at'])!,
          statusUpload: const Value(1),
        );
        try {
          await db.into(db.jamaah).insertOnConflictUpdate(data);
        } on Exception {
          // Kode / ID sensus bentrok dengan jamaah lokal yang belum terkirim:
          // simpan tanpa keduanya dulu, perbaikan menyusul di sinkron
          // berikutnya.
          await db
              .into(db.jamaah)
              .insertOnConflictUpdate(
                data.copyWith(
                  kode: const Value(null),
                  idSensus: const Value(null),
                ),
              );
        }
        return true;

      case 'wajah':
        final id = b['id'] as String;
        final lokal = await (db.select(
          db.wajah,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (lokal != null && lokal.statusUpload == 0) return false;
        final deleted = b['deleted'] as bool? ?? false;
        final angka = (b['embedding'] as List?) ?? const [];
        await db
            .into(db.wajah)
            .insertOnConflictUpdate(
              WajahCompanion.insert(
                id: id,
                idJamaah: b['id_jamaah'] as String,
                embedding: deleted || angka.isEmpty
                    ? Uint8List(0)
                    : embeddingKeBytes(
                        Float32List.fromList([
                          for (final x in angka) (x as num).toDouble(),
                        ]),
                      ),
                versiModel: b['versi_model'] as String,
                sumber: Value(
                  b['sumber'] == 'otomatis' ? 'otomatis' : 'daftar',
                ),
                deleted: Value(deleted),
                updatedAt: _waktu(b['updated_at'])!,
                statusUpload: const Value(1),
              ),
            );
        return true;

      case 'sesi':
        final id = b['id'] as String;
        final lokal = await (db.select(
          db.sesi,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (lokal != null && lokal.statusUpload == 0) return false;
        final tutup = _waktu(b['jam_tutup']);
        await db
            .into(db.sesi)
            .insertOnConflictUpdate(
              SesiCompanion.insert(
                id: id,
                tanggal: b['tanggal'] as String,
                jamBuka: _waktu(b['jam_buka'])!,
                jamTutup: Value(tutup),
                dibukaOleh: Value(b['dibuka_oleh'] as String?),
                idHp: b['id_hp'] as String,
                status: Value(tutup == null ? 'buka' : 'tutup'),
                ditutupOtomatis: Value(b['ditutup_otomatis'] as bool? ?? false),
                statusUpload: const Value(1),
              ),
            );
        return true;

      case 'absensi':
        // Catatan di server selalu menang: dialah yang pertama tercatat.
        await db
            .into(db.absensi)
            .insertOnConflictUpdate(
              AbsensiCompanion.insert(
                idJamaah: b['id_jamaah'] as String,
                tanggal: b['tanggal'] as String,
                idSesi: b['id_sesi'] as String,
                jamMasuk: _waktu(b['jam_masuk'])!,
                cara: b['cara'] as String,
                skor: Value((b['skor'] as num?)?.toDouble()),
                idHp: b['id_hp'] as String,
                statusUpload: const Value(1),
              ),
            );
        return true;
    }
    return false;
  }

  // ---------------------------------------------------------------- kirim

  Iterable<List<T>> _potong<T>(List<T> semua) sync* {
    for (var i = 0; i < semua.length; i += ukuranHalaman) {
      yield semua.sublist(i, (i + ukuranHalaman).clamp(0, semua.length));
    }
  }

  Future<int> _kirimJamaah() async {
    final semua = await (db.select(
      db.jamaah,
    )..where((t) => t.statusUpload.equals(0))).get();
    for (final bagian in _potong(semua)) {
      await server.kirim('jamaah', [
        for (final j in bagian)
          {
            'id': j.id,
            'kode': j.kode,
            'id_sensus': j.idSensus,
            'nama': j.nama,
            'nama_panggilan': j.namaPanggilan,
            'jenis_kelamin': j.jenisKelamin,
            'no_hp': j.noHp,
            'kelompok': j.kelompok,
            'jenjang': j.jenjang,
            'setuju_biometrik': j.setujuBiometrik,
            'deleted': j.deleted,
          },
      ], kunci: 'id');
      // Tandai terkirim hanya kalau tidak berubah selama dikirim.
      for (final j in bagian) {
        await (db.update(db.jamaah)..where(
              (t) =>
                  t.id.equals(j.id) &
                  t.updatedAt.equals(j.updatedAt) &
                  t.statusUpload.equals(0),
            ))
            .write(const JamaahCompanion(statusUpload: Value(1)));
      }
    }
    return semua.length;
  }

  Future<int> _kirimWajah() async {
    final semua = await (db.select(
      db.wajah,
    )..where((t) => t.statusUpload.equals(0))).get();
    for (final bagian in _potong(semua)) {
      List<Map<String, dynamic>> baris({required bool denganSumber}) => [
        for (final w in bagian)
          {
            'id': w.id,
            'id_jamaah': w.idJamaah,
            'embedding': w.deleted || w.embedding.isEmpty
                ? <double>[]
                : bytesKeEmbedding(w.embedding).toList(),
            'versi_model': w.versiModel,
            if (denganSumber) 'sumber': w.sumber,
            'deleted': w.deleted,
          },
      ];
      try {
        await server.kirim('wajah', baris(denganSumber: true), kunci: 'id');
      } catch (e) {
        // Server belum menjalankan migrasi kolom `sumber`: tetap kirim.
        if (!e.toString().contains('sumber')) rethrow;
        await server.kirim('wajah', baris(denganSumber: false), kunci: 'id');
      }
      for (final w in bagian) {
        await (db.update(db.wajah)..where(
              (t) =>
                  t.id.equals(w.id) &
                  t.updatedAt.equals(w.updatedAt) &
                  t.statusUpload.equals(0),
            ))
            .write(const WajahCompanion(statusUpload: Value(1)));
      }
    }
    return semua.length;
  }

  Future<int> _kirimSesi(String idHp) async {
    final semua = await (db.select(
      db.sesi,
    )..where((t) => t.statusUpload.equals(0))).get();
    for (final bagian in _potong(semua)) {
      await server.kirim('sesi', [
        for (final s in bagian)
          {
            'id': s.id,
            'tanggal': s.tanggal,
            'jam_buka': s.jamBuka.toUtc().toIso8601String(),
            'jam_tutup': s.jamTutup?.toUtc().toIso8601String(),
            'dibuka_oleh': s.dibukaOleh,
            'id_hp': s.idHp,
            'ditutup_otomatis': s.ditutupOtomatis,
          },
      ], kunci: 'id');
      for (final s in bagian) {
        await (db.update(db.sesi)..where((t) {
              final sama =
                  t.id.equals(s.id) &
                  t.status.equals(s.status) &
                  t.statusUpload.equals(0);
              return s.jamTutup == null
                  ? sama & t.jamTutup.isNull()
                  : sama & t.jamTutup.equals(s.jamTutup!);
            }))
            .write(const SesiCompanion(statusUpload: Value(1)));
      }
    }
    return semua.length;
  }

  Future<int> _kirimAbsensi() async {
    final semua = await (db.select(
      db.absensi,
    )..where((t) => t.statusUpload.equals(0))).get();
    for (final bagian in _potong(semua)) {
      await server.kirim(
        'absensi',
        [
          for (final a in bagian)
            {
              'id_jamaah': a.idJamaah,
              'tanggal': a.tanggal,
              'id_sesi': a.idSesi,
              'jam_masuk': a.jamMasuk.toUtc().toIso8601String(),
              'cara': a.cara,
              'skor': a.skor,
              'id_hp': a.idHp,
            },
        ],
        kunci: 'id_jamaah,tanggal',
        abaikanDuplikat: true,
      );
      for (final a in bagian) {
        await (db.update(db.absensi)..where(
              (t) =>
                  t.idJamaah.equals(a.idJamaah) & t.tanggal.equals(a.tanggal),
            ))
            .write(const AbsensiCompanion(statusUpload: Value(1)));
      }
    }
    return semua.length;
  }
}

DateTime? _waktu(Object? v) =>
    v == null ? null : DateTime.parse(v as String).toUtc();
