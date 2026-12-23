import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../face/face_matcher.dart';
import 'server_sinkron.dart';

class HasilSinkron {
  const HasilSinkron({
    required this.diterima,
    required this.terkirim,
    this.catatan = const [],
    this.kirim = true,
  });

  /// Baris dari server yang disimpan/diperbarui di HP ini, per tabel.
  final Map<String, int> diterima;

  /// Baris dari HP ini yang terkirim ke server, per tabel.
  final Map<String, int> terkirim;

  /// Hal yang perlu diketahui pengurus, mis. jamaah kembar yang digabung
  /// atau kode yang dikosongkan karena sudah dipakai jamaah lain.
  final List<String> catatan;

  /// False kalau hanya mengunduh (sinkron otomatis): tidak ada yang dikirim.
  final bool kirim;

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
///    Jamaah yang kode / ID sensusnya sudah dipakai jamaah lain di server
///    dibereskan sendiri (lihat [MesinSinkron._bereskanBentrok]) supaya
///    tidak menahan data lain.
///
/// Aman diulang: kalau terputus di tengah, yang belum selesai dikirim lagi
/// di sinkron berikutnya.
///
/// `jalankan(kirim: false)` hanya melakukan langkah 1 (sinkron otomatis):
/// data dari HP ini baru terkirim lewat tombol Sinkron.
class MesinSinkron {
  MesinSinkron(this.db, this.server, {this.ukuranHalaman = 500});

  final AppDatabase db;
  final ServerSinkron server;
  final int ukuranHalaman;

  /// Unduhan mengulang sedikit ke belakang supaya baris yang di-commit
  /// bersamaan dengan unduhan sebelumnya tidak terlewat.
  static const _tumpang = Duration(minutes: 2);

  static const _tabel = ['jamaah', 'wajah', 'sesi', 'absensi'];

  /// Jamaah server yang terpaksa disimpan tanpa kode / ID sensus saat unduh.
  final _jamaahTertunda = <JamaahCompanion>[];

  Future<HasilSinkron> jalankan({
    bool kirim = true,
    void Function(String)? kabar,
  }) async {
    _jamaahTertunda.clear();
    final diterima = <String, int>{};
    for (final t in _tabel) {
      kabar?.call('Mengambil data $t…');
      diterima[t] = await _unduh(t);
    }
    await _pulihkanJamaahTertunda();
    if (!kirim) {
      await _unduhUlangJamaahTertunda();
      await _simpanWaktuSinkron();
      return HasilSinkron(diterima: diterima, terkirim: const {}, kirim: false);
    }
    final terkirim = <String, int>{};
    final catatan = <String>[];
    final idHp = await db.idHp();
    kabar?.call('Mengirim jamaah…');
    terkirim['jamaah'] = await _kirimJamaah(catatan);
    await _pulihkanJamaahTertunda();
    _jamaahTertunda.clear();
    kabar?.call('Mengirim wajah…');
    terkirim['wajah'] = await _kirimWajah();
    kabar?.call('Mengirim sesi…');
    terkirim['sesi'] = await _kirimSesi(idHp);
    kabar?.call('Mengirim absensi…');
    terkirim['absensi'] = await _kirimAbsensi();
    await _simpanWaktuSinkron(kirim: true);
    return HasilSinkron(
      diterima: diterima,
      terkirim: terkirim,
      catatan: catatan,
    );
  }

  Future<void> _simpanWaktuSinkron({bool kirim = false}) async {
    final kini = DateTime.now().toUtc().toIso8601String();
    // lastSyncAt terakhir: beranda dihitung ulang saat nilai itu berubah.
    if (kirim) await db.simpanPengaturan(KunciPengaturan.lastKirimAt, kini);
    await db.simpanPengaturan(KunciPengaturan.lastSyncAt, kini);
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

  /// True kalau isi baris di HP berubah (baris baru atau isinya beda).
  ///
  /// Baris yang sama persis tidak ditulis ulang: unduhan selalu mengulang
  /// [_tumpang] terakhir. Baris yang hanya beda `updated_at` (mis. data HP
  /// ini yang baru terkirim lalu kembali dengan jam server) disimpan tapi
  /// tidak dihitung diterima.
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
        final baru = lokal?.copyWithCompanion(data);
        if (lokal != null && _sama(lokal, baru!)) return false;
        try {
          await db.into(db.jamaah).insertOnConflictUpdate(data);
        } on Exception {
          // Kode / ID sensus bentrok dengan jamaah lokal: simpan tanpa
          // keduanya dulu. Dicoba lagi setelah unduhan selesai; kalau yang
          // bentrok jamaah lokal yang belum terkirim, dibereskan saat kirim.
          _jamaahTertunda.add(data);
          await db
              .into(db.jamaah)
              .insertOnConflictUpdate(
                data.copyWith(
                  kode: const Value(null),
                  idSensus: const Value(null),
                ),
              );
        }
        return _berubah(lokal, baru);

      case 'wajah':
        final id = b['id'] as String;
        final lokal = await (db.select(
          db.wajah,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (lokal != null && lokal.statusUpload == 0) return false;
        final deleted = b['deleted'] as bool? ?? false;
        final angka = (b['embedding'] as List?) ?? const [];
        final data = WajahCompanion.insert(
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
          sumber: Value(b['sumber'] == 'otomatis' ? 'otomatis' : 'daftar'),
          deleted: Value(deleted),
          updatedAt: _waktu(b['updated_at'])!,
          statusUpload: const Value(1),
        );
        final baru = lokal?.copyWithCompanion(data);
        if (lokal != null && _sama(lokal, baru!)) return false;
        await db.into(db.wajah).insertOnConflictUpdate(data);
        return _berubah(lokal, baru);

      case 'sesi':
        final id = b['id'] as String;
        final lokal = await (db.select(
          db.sesi,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (lokal != null && lokal.statusUpload == 0) return false;
        final tutup = _waktu(b['jam_tutup']);
        final data = SesiCompanion.insert(
          id: id,
          tanggal: b['tanggal'] as String,
          jamBuka: _waktu(b['jam_buka'])!,
          jamTutup: Value(tutup),
          dibukaOleh: Value(b['dibuka_oleh'] as String?),
          idHp: b['id_hp'] as String,
          status: Value(tutup == null ? 'buka' : 'tutup'),
          ditutupOtomatis: Value(b['ditutup_otomatis'] as bool? ?? false),
          statusUpload: const Value(1),
        );
        final baru = lokal?.copyWithCompanion(data);
        if (lokal != null && _sama(lokal, baru!)) return false;
        await db.into(db.sesi).insertOnConflictUpdate(data);
        return _berubah(lokal, baru);

      case 'absensi':
        // Catatan di server selalu menang: dialah yang pertama tercatat.
        final idJamaah = b['id_jamaah'] as String;
        final tanggal = b['tanggal'] as String;
        final lokal =
            await (db.select(db.absensi)..where(
                  (t) =>
                      t.idJamaah.equals(idJamaah) & t.tanggal.equals(tanggal),
                ))
                .getSingleOrNull();
        final data = AbsensiCompanion.insert(
          idJamaah: idJamaah,
          tanggal: tanggal,
          idSesi: b['id_sesi'] as String,
          jamMasuk: _waktu(b['jam_masuk'])!,
          cara: b['cara'] as String,
          skor: Value((b['skor'] as num?)?.toDouble()),
          idHp: b['id_hp'] as String,
          statusUpload: const Value(1),
        );
        final baru = lokal?.copyWithCompanion(data);
        if (lokal != null && _sama(lokal, baru!)) return false;
        await db.into(db.absensi).insertOnConflictUpdate(data);
        return _berubah(lokal, baru);
    }
    return false;
  }

  // ---------------------------------------------------------------- kirim

  Iterable<List<T>> _potong<T>(List<T> semua) sync* {
    for (var i = 0; i < semua.length; i += ukuranHalaman) {
      yield semua.sublist(i, (i + ukuranHalaman).clamp(0, semua.length));
    }
  }

  Future<int> _kirimJamaah(List<String> catatan) async {
    final semua = await (db.select(
      db.jamaah,
    )..where((t) => t.statusUpload.equals(0))).get();
    for (final bagian in _potong(semua)) {
      try {
        await server.kirim('jamaah', [
          for (final j in bagian) _barisJamaah(j),
        ], kunci: 'id');
        await _tandaiJamaahTerkirim(bagian);
      } on BentrokUnik {
        // Ada kode / ID sensus yang sudah dipakai jamaah lain di server.
        // Kirim satu per satu supaya yang bentrok dibereskan tanpa menahan
        // yang lain (wajah & absensi baru bisa terkirim setelah jamaahnya).
        for (final lama in bagian) {
          // Baca ulang: baris bisa sudah digabung / terkirim di langkah tadi.
          final j =
              await (db.select(db.jamaah)..where(
                    (t) => t.id.equals(lama.id) & t.statusUpload.equals(0),
                  ))
                  .getSingleOrNull();
          if (j != null) await _kirimSatuJamaah(j, catatan);
        }
      }
    }
    return semua.length;
  }

  Map<String, dynamic> _barisJamaah(JamaahRow j) => {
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
  };

  /// Tandai terkirim hanya kalau tidak berubah selama dikirim.
  Future<void> _tandaiJamaahTerkirim(Iterable<JamaahRow> daftar) async {
    for (final j in daftar) {
      await (db.update(db.jamaah)..where(
            (t) =>
                t.id.equals(j.id) &
                t.updatedAt.equals(j.updatedAt) &
                t.statusUpload.equals(0),
          ))
          .write(const JamaahCompanion(statusUpload: Value(1)));
    }
  }

  Future<void> _kirimSatuJamaah(JamaahRow j, List<String> catatan) async {
    try {
      await server.kirim('jamaah', [_barisJamaah(j)], kunci: 'id');
      await _tandaiJamaahTerkirim([j]);
    } on BentrokUnik catch (galat) {
      final ulang = await _bereskanBentrok(j, galat, catatan);
      // Kalau masih ditolak, sinkron berhenti dengan pesan galat.
      await server.kirim('jamaah', [_barisJamaah(ulang)], kunci: 'id');
      await _tandaiJamaahTerkirim([ulang]);
    }
  }

  /// Jamaah [j] ditolak server karena kode / ID sensusnya sudah dipakai
  /// jamaah lain. Mengembalikan baris yang dikirim ulang.
  ///
  /// * **Orang yang sama** sudah didaftarkan dari HP lain (ID sensus sama,
  ///   atau kode dan nama sama) dan [j] belum pernah sampai ke server — mis.
  ///   data sensus diimpor di dua HP sebelum sinkron: [j] digabung ke jamaah
  ///   server itu. Wajah & absensinya ikut pindah; isian [j] dipakai karena
  ///   itu perubahan terbaru (sama dengan aturan sinkron lainnya).
  /// * **Orang lain**: nilai yang bentrok dikembalikan ke nilai [j] di server
  ///   (atau dikosongkan kalau [j] belum ada di server), lalu dicatat supaya
  ///   pengurus bisa memperbaikinya.
  Future<JamaahRow> _bereskanBentrok(
    JamaahRow j,
    BentrokUnik galat,
    List<String> catatan,
  ) async {
    Future<Map<String, dynamic>?> milikLain(String kolom, String? nilai) async {
      if (nilai == null) return null;
      for (final b in await server.cari('jamaah', kolom, nilai)) {
        if (b['id'] != j.id) return b;
      }
      return null;
    }

    final lainSensus = await milikLain('id_sensus', j.idSensus);
    final lainKode = await milikLain('kode', j.kode);
    // Bentroknya tidak kelihatan (mis. baru saja diubah HP lain): biarkan
    // gagal, coba lagi di sinkron berikutnya.
    if (lainSensus == null && lainKode == null) throw galat;

    final diServer = (await server.cari('jamaah', 'id', j.id)).firstOrNull;
    final sama =
        lainSensus ??
        (lainKode != null && _orangSama(j, lainKode) ? lainKode : null);
    if (diServer == null && sama != null) {
      return _gabungkan(j, sama, lainKode: lainKode, catatan: catatan);
    }

    var kode = j.kode, idSensus = j.idSensus;
    if (lainKode != null) {
      kode = diServer?['kode'] as String?;
      catatan.add(
        'Kode "${j.kode}" sudah dipakai ${lainKode['nama']}, jadi kode '
        '${j.nama} ${kode == null ? 'dikosongkan' : 'kembali ke "$kode"'}. '
        'Isi kode lain di menu Jamaah.',
      );
    }
    if (lainSensus != null) {
      idSensus = diServer?['id_sensus'] as String?;
      catatan.add(
        'ID sensus ${j.nama} sudah dipakai ${lainSensus['nama']}, jadi '
        '${idSensus == null ? 'dikosongkan' : 'dikembalikan ke yang lama'}. '
        'Periksa apakah keduanya orang yang sama.',
      );
    }
    final sekarang = DateTime.now();
    await (db.update(db.jamaah)..where((t) => t.id.equals(j.id))).write(
      JamaahCompanion(
        kode: Value(kode),
        idSensus: Value(idSensus),
        updatedAt: Value(sekarang),
        statusUpload: const Value(0),
      ),
    );
    return j.copyWith(
      kode: Value(kode),
      idSensus: Value(idSensus),
      updatedAt: sekarang,
      statusUpload: 0,
    );
  }

  /// Nama sama (abaikan besar-kecil & spasi) dan ID sensus tidak bertentangan.
  bool _orangSama(JamaahRow j, Map<String, dynamic> b) {
    String rapi(Object? s) => (s as String? ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
    final sensus = b['id_sensus'] as String?;
    return rapi(j.nama) == rapi(b['nama']) &&
        (j.idSensus == null || sensus == null || j.idSensus == sensus);
  }

  /// Memindahkan [j] (belum pernah sampai ke server) ke jamaah server
  /// [tujuan]: wajah & absensi ikut pindah, [j] sendiri dihapus dari HP.
  Future<JamaahRow> _gabungkan(
    JamaahRow j,
    Map<String, dynamic> tujuan, {
    required Map<String, dynamic>? lainKode,
    required List<String> catatan,
  }) async {
    final idTujuan = tujuan['id'] as String;
    // Kode [j] milik jamaah ketiga: pakai kode jamaah tujuan saja.
    final kode = lainKode == null || lainKode['id'] == idTujuan
        ? j.kode
        : tujuan['kode'] as String?;
    final sekarang = DateTime.now();
    final gabungan = j.copyWith(
      id: idTujuan,
      kode: Value(kode),
      updatedAt: sekarang,
      statusUpload: 0,
    );
    await db.transaction(() async {
      // Lepas dulu nilai unik [j] supaya bisa dipakai baris gabungan.
      await (db.update(db.jamaah)..where((t) => t.id.equals(j.id))).write(
        const JamaahCompanion(kode: Value(null), idSensus: Value(null)),
      );
      await db.into(db.jamaah).insertOnConflictUpdate(gabungan);
      await (db.update(db.wajah)..where((t) => t.idJamaah.equals(j.id))).write(
        WajahCompanion(
          idJamaah: Value(idTujuan),
          updatedAt: Value(sekarang),
          statusUpload: const Value(0),
        ),
      );
      final absen = await (db.select(
        db.absensi,
      )..where((t) => t.idJamaah.equals(j.id))).get();
      for (final a in absen) {
        final ada =
            await (db.select(db.absensi)..where(
                  (t) =>
                      t.idJamaah.equals(idTujuan) & t.tanggal.equals(a.tanggal),
                ))
                .getSingleOrNull();
        final baris =
            db.absensi.idJamaah.equals(j.id) &
            db.absensi.tanggal.equals(a.tanggal);
        if (ada != null) {
          // Sudah tercatat hadir di tanggal itu: yang lama dipertahankan.
          await (db.delete(db.absensi)..where((_) => baris)).go();
        } else {
          await (db.update(db.absensi)..where((_) => baris)).write(
            AbsensiCompanion(
              idJamaah: Value(idTujuan),
              statusUpload: const Value(0),
            ),
          );
        }
      }
      await (db.delete(db.jamaah)..where((t) => t.id.equals(j.id))).go();
    });
    catatan.add(
      '${j.nama} sudah terdaftar dari HP lain, jadi data di HP ini '
      'digabung ke sana (wajah & absensi ikut).',
    );
    return gabungan;
  }

  /// Jamaah server yang tadi disimpan tanpa kode / ID sensus: coba lengkapi
  /// lagi setelah semua unduhan selesai (bentroknya bisa sudah hilang), lalu
  /// sekali lagi setelah kirim jamaah (bentrok dengan jamaah lokal yang belum
  /// terkirim sudah dibereskan di sana).
  Future<void> _pulihkanJamaahTertunda() async {
    final sisa = <JamaahCompanion>[];
    for (final data in _jamaahTertunda) {
      try {
        await (db.update(db.jamaah)..where(
              (t) => t.id.equals(data.id.value) & t.statusUpload.equals(1),
            ))
            .write(JamaahCompanion(kode: data.kode, idSensus: data.idSensus));
      } on Exception {
        sisa.add(data); // Masih bentrok; dicoba lagi setelah kirim jamaah.
      }
    }
    _jamaahTertunda
      ..clear()
      ..addAll(sisa);
  }

  /// Tanpa kirim, jamaah lokal yang memegang kode / ID sensus jamaah server
  /// belum dibereskan, jadi jamaah server itu masih tersimpan tanpa keduanya.
  /// Mundurkan kursor supaya ia diunduh lagi (dan dilengkapi) di sinkron
  /// berikutnya, setelah bentroknya dibereskan saat kirim.
  Future<void> _unduhUlangJamaahTertunda() async {
    if (_jamaahTertunda.isEmpty) return;
    final paling = _jamaahTertunda
        .map((d) => d.updatedAt.value)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    _jamaahTertunda.clear();
    const kunci = 'kursor_jamaah';
    final kursor = await db.bacaPengaturan(kunci);
    if (kursor == null || paling.isBefore(DateTime.parse(kursor))) {
      await db.simpanPengaturan(kunci, paling.toUtc().toIso8601String());
    }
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

/// Isi dua baris sama, tidak termasuk kolom [abaikan]. Lewat `toJson`
/// supaya waktu dibandingkan per milidetik, apa pun zona waktunya.
bool _sama(DataClass a, DataClass b, {Set<String> abaikan = const {}}) {
  final x = a.toJson();
  final y = b.toJson();
  if (x.length != y.length) return false;
  for (final e in x.entries) {
    if (abaikan.contains(e.key)) continue;
    final v = e.value;
    final w = y[e.key];
    if (v is List && w is List) {
      if (v.length != w.length) return false;
      for (var i = 0; i < v.length; i++) {
        if (v[i] != w[i]) return false;
      }
    } else if (v != w) {
      return false;
    }
  }
  return true;
}

/// Baris baru, atau isinya berubah. Beda jam server (`updatedAt`) atau
/// tanda terkirim saja tidak dihitung.
bool _berubah(DataClass? lokal, DataClass? baru) =>
    lokal == null ||
    !_sama(lokal, baru!, abaikan: const {'updatedAt', 'statusUpload'});

DateTime? _waktu(Object? v) =>
    v == null ? null : DateTime.parse(v as String).toUtc();
