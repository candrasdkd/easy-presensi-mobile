import 'dart:typed_data';

import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/db/sesi_db.dart';
import 'package:absensi_pengajian/core/face/face_matcher.dart';
import 'package:absensi_pengajian/core/sinkron/server_sinkron.dart';
import 'package:absensi_pengajian/core/sinkron/sinkron.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Server tiruan yang meniru Supabase: `updated_at` diisi jam server
/// (trigger), upsert per kunci, `ignoreDuplicates` = ON CONFLICT DO NOTHING,
/// dan kolom unik jamaah (kode, id_sensus): satu kiriman ditolak seluruhnya.
class ServerTiruan implements ServerSinkron {
  final tabel = <String, Map<String, Map<String, dynamic>>>{};
  var _jam = DateTime.utc(2026, 12, 1);
  int jumlahKirim = 0;
  bool putus = false;

  static const _unik = {
    'jamaah': ['kode', 'id_sensus'],
  };

  String _kunciBaris(String kunci, Map<String, dynamic> b) =>
      kunci.split(',').map((k) => b[k.trim()]).join('|');

  @override
  Future<void> kirim(
    String t,
    List<Map<String, dynamic>> baris, {
    required String kunci,
    bool abaikanDuplikat = false,
  }) async {
    if (putus) throw Exception('tidak ada internet');
    jumlahKirim++;
    final isi = tabel.putIfAbsent(t, () => {});
    for (final kolom in _unik[t] ?? const <String>[]) {
      final pemilik = {
        for (final e in isi.entries)
          if (e.value[kolom] != null) e.value[kolom]: e.key,
      };
      for (final b in baris) {
        final k = _kunciBaris(kunci, b);
        final v = b[kolom];
        if (v == null) continue;
        if (pemilik[v] != null && pemilik[v] != k) {
          throw BentrokUnik('duplicate key value violates "${t}_$kolom"');
        }
        pemilik[v] = k;
      }
    }
    for (final b in baris) {
      final k = _kunciBaris(kunci, b);
      if (abaikanDuplikat && isi.containsKey(k)) continue;
      _jam = _jam.add(const Duration(seconds: 1));
      isi[k] = {...?isi[k], ...b, 'updated_at': _jam.toIso8601String()};
    }
  }

  @override
  Future<List<Map<String, dynamic>>> ambil(
    String t, {
    String? sejak,
    required int dari,
    required int jumlah,
  }) async {
    if (putus) throw Exception('tidak ada internet');
    final semua =
        (tabel[t]?.values.toList() ?? [])
            .where(
              (b) =>
                  sejak == null ||
                  DateTime.parse(
                    b['updated_at'],
                  ).isAfter(DateTime.parse(sejak)),
            )
            .toList()
          ..sort((a, b) => a['updated_at'].compareTo(b['updated_at']));
    return semua.skip(dari).take(jumlah).map((b) => {...b}).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> cari(
    String t,
    String kolom,
    String nilai,
  ) async {
    if (putus) throw Exception('tidak ada internet');
    return [
      for (final b in tabel[t]?.values ?? const <Map<String, dynamic>>[])
        if (b[kolom] == nilai) {...b},
    ];
  }
}

/// Seperti hasil impor data sensus: jamaah punya ID sensus.
Future<void> aturSensus(AppDatabase db, String id, String idSensus) =>
    (db.update(db.jamaah)..where((t) => t.id.equals(id))).write(
      JamaahCompanion(
        idSensus: Value(idSensus),
        updatedAt: Value(DateTime.now()),
        statusUpload: const Value(0),
      ),
    );

Float32List sidik(double a) => normalisasiL2(
  List.generate(192, (i) => i == 0 ? a : (i == 1 ? 1 - a : 0.01 * i)),
);

void main() {
  late ServerTiruan server;
  late AppDatabase hp1, hp2;
  const versi = 'mobilefacenet-v1';

  setUp(() {
    server = ServerTiruan();
    hp1 = AppDatabase(NativeDatabase.memory());
    hp2 = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await hp1.close();
    await hp2.close();
  });

  Future<HasilSinkron> sinkron(AppDatabase db) =>
      MesinSinkron(db, server, ukuranHalaman: 2).jalankan();

  test(
    'data HP 1 sampai ke HP 2, termasuk wajah yang bisa dicocokkan',
    () async {
      final a = await hp1.simpanJamaah(
        nama: 'Ahmad',
        jenjang: 'Dewasa',
        setujuBiometrik: true,
      );
      await hp1.simpanJamaah(nama: 'Budi', setujuBiometrik: false);
      await hp1.simpanJamaah(nama: 'Citra', setujuBiometrik: false);
      await hp1.gantiWajah(a, [
        sidik(1),
        sidik(0.9),
        sidik(0.8),
      ], versiModel: versi);
      final s = await hp1.bukaSesi(waktu: DateTime(2026, 12, 20, 19));
      await hp1.absen(s, a, cara: 'wajah', skor: 0.91);

      expect(
        (await hp1.hitungBelumTerkirim()).wajah,
        1,
        reason: 'wajah dihitung per orang, bukan per sampel',
      );
      expect(await hp1.bacaPengaturan(KunciPengaturan.lastKirimAt), isNull);
      final h1 = await sinkron(hp1);
      expect(h1.terkirim, {'jamaah': 3, 'wajah': 3, 'sesi': 1, 'absensi': 1});
      expect(await hp1.jumlahBelumUpload(), 0);
      expect(await hp1.bacaPengaturan(KunciPengaturan.lastKirimAt), isNotNull);

      final h2 = await sinkron(hp2);
      expect(h2.totalDiterima, 8);
      expect(h2.totalTerkirim, 0);

      final j = (await hp2.ambilJamaah(a))!;
      expect((j.nama, j.jenjang, j.statusUpload), ('Ahmad', 'Dewasa', 1));
      final sampel = await hp2.semuaSampelWajah(versiModel: versi);
      expect(sampel, hasLength(3));
      final cocok = FaceMatcher().cocokkan(sidik(1), sampel);
      expect(cocok.status, StatusCocok.hadir);
      expect(cocok.terbaik!.idJamaah, a);

      final hadir = await hp2.ambilAbsensi(a, '2026-12-20');
      expect(hadir!.skor, closeTo(0.91, 1e-6));
      expect(await hp2.jumlahBelumUpload(), 0);

      // Sesi HP 1 tidak dianggap "sesi terbuka" di HP 2.
      expect(await hp2.pantauSesiTerbuka().first, isNull);
    },
  );

  test(
    'absen orang yang sama di dua HP: catatan pertama di server menang',
    () async {
      final a = await hp1.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
      await sinkron(hp1);
      await sinkron(hp2);

      final s1 = await hp1.bukaSesi(waktu: DateTime(2026, 12, 20, 19));
      final s2 = await hp2.bukaSesi(waktu: DateTime(2026, 12, 20, 19, 5));
      await hp1.absen(
        s1,
        a,
        cara: 'wajah',
        waktu: DateTime(2026, 12, 20, 19, 10),
      );
      await hp2.absen(
        s2,
        a,
        cara: 'manual',
        waktu: DateTime(2026, 12, 20, 19, 2),
      );

      await sinkron(hp1);
      await sinkron(hp2);
      await sinkron(hp1);

      expect(server.tabel['absensi'], hasLength(1));
      for (final db in [hp1, hp2]) {
        final x = (await db.ambilAbsensi(a, '2026-12-20'))!;
        expect(x.cara, 'wajah', reason: 'HP 1 lebih dulu sampai di server');
        expect(x.statusUpload, 1);
      }
      expect(
        server.tabel['sesi'],
        hasLength(2),
        reason: 'tiap HP punya sesinya sendiri',
      );
    },
  );

  test('hapus jamaah & cabut wajah ikut ke HP lain', () async {
    final a = await hp1.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
    final b = await hp1.simpanJamaah(nama: 'Budi', setujuBiometrik: true);
    await hp1.gantiWajah(a, [sidik(1)], versiModel: versi);
    await hp1.gantiWajah(b, [sidik(0.5)], versiModel: versi);
    await sinkron(hp1);
    await sinkron(hp2);
    expect(await hp2.semuaSampelWajah(versiModel: versi), hasLength(2));

    await hp1.hapusJamaah(a);
    await hp1.hapusWajah(b);
    await sinkron(hp1);
    final h = await sinkron(hp2);
    expect(h.diterima['jamaah'], greaterThanOrEqualTo(1));

    expect(await hp2.ambilJamaah(a), isNull);
    expect(await hp2.ambilJamaah(b), isNotNull);
    expect(await hp2.semuaSampelWajah(versiModel: versi), isEmpty);
    final sisa = await hp2.select(hp2.wajah).get();
    expect(
      sisa.every((w) => w.deleted && w.embedding.isEmpty),
      isTrue,
      reason: 'sidik yang dihapus tidak tersisa di HP lain',
    );
  });

  test('perubahan lokal yang belum terkirim tidak ditimpa server', () async {
    final a = await hp1.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
    await sinkron(hp1);
    await sinkron(hp2);

    await hp1.simpanJamaah(id: a, nama: 'Ahmad Fauzi', setujuBiometrik: true);
    await hp2.simpanJamaah(id: a, nama: 'Ahmad F', setujuBiometrik: true);
    await sinkron(hp1);
    await sinkron(hp2); // unduh dulu: versi HP 2 tetap, lalu dikirim
    await sinkron(hp1);

    expect(
      (await hp1.ambilJamaah(a))!.nama,
      'Ahmad F',
      reason: 'perubahan terakhir yang dikirim menang',
    );
    expect((await hp2.ambilJamaah(a))!.nama, 'Ahmad F');
  });

  test(
    'sinyal putus: tidak ada yang ditandai terkirim, sinkron ulang aman',
    () async {
      await hp1.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
      server.putus = true;
      await expectLater(sinkron(hp1), throwsException);
      expect(await hp1.jumlahBelumUpload(), 1);

      server.putus = false;
      await sinkron(hp1);
      await sinkron(hp1);
      expect(await hp1.jumlahBelumUpload(), 0);
      expect(server.tabel['jamaah'], hasLength(1));
    },
  );

  group('kode / ID sensus bentrok dengan jamaah di server', () {
    test(
      'orang yang sama diimpor di dua HP: digabung, wajah & absensi ikut',
      () async {
        final a = await hp1.simpanJamaah(
          nama: 'Ahmad',
          kode: 'K1',
          setujuBiometrik: true,
        );
        await aturSensus(hp1, a, 'S1');
        await hp1.gantiWajah(a, [sidik(1)], versiModel: versi);
        await sinkron(hp1);

        // HP 2 belum pernah sinkron dan mengimpor orang yang sama.
        final b = await hp2.simpanJamaah(
          nama: 'Ahmad',
          kode: 'K1',
          setujuBiometrik: true,
        );
        await aturSensus(hp2, b, 'S1');
        await hp2.gantiWajah(b, [sidik(0.9)], versiModel: versi);
        final s = await hp2.bukaSesi(waktu: DateTime(2026, 12, 20, 19));
        await hp2.absen(s, b, cara: 'wajah', skor: 0.88);

        final h = await sinkron(hp2);
        expect(h.catatan, hasLength(1));
        expect(h.catatan.single, contains('digabung'));
        expect(await hp2.jumlahBelumUpload(), 0);

        expect(server.tabel['jamaah']!.keys, [a]);
        expect(server.tabel['absensi']!.values.single['id_jamaah'], a);
        expect(
          server.tabel['wajah']!.values.where((w) => w['id_jamaah'] == a),
          hasLength(2),
        );

        expect(await hp2.ambilJamaah(b), isNull);
        final j = (await hp2.ambilJamaah(a))!;
        expect((j.kode, j.idSensus), ('K1', 'S1'));
        expect(await hp2.semuaSampelWajah(versiModel: versi), hasLength(2));
        expect(await hp2.ambilAbsensi(a, '2026-12-20'), isNotNull);

        await sinkron(hp1);
        expect((await hp1.ambilAbsensi(a, '2026-12-20'))!.skor, 0.88);
      },
    );

    test(
      'kode sama untuk orang lain: kode dikosongkan, data lain tetap terkirim',
      () async {
        final a = await hp1.simpanJamaah(
          nama: 'Ahmad',
          kode: 'K1',
          setujuBiometrik: true,
        );
        await sinkron(hp1);

        final b = await hp2.simpanJamaah(
          nama: 'Budi',
          kode: 'K1',
          setujuBiometrik: true,
        );
        final c = await hp2.simpanJamaah(
          nama: 'Citra',
          kode: 'K2',
          setujuBiometrik: true,
        );
        final s = await hp2.bukaSesi(waktu: DateTime(2026, 12, 20, 19));
        await hp2.absen(s, b, cara: 'manual');
        await hp2.absen(s, c, cara: 'manual');

        final h = await sinkron(hp2);
        expect(h.catatan.single, contains('"K1"'));
        expect(await hp2.jumlahBelumUpload(), 0);
        expect(server.tabel['jamaah'], hasLength(3));
        expect(server.tabel['jamaah']![a]!['kode'], 'K1');
        expect(server.tabel['jamaah']![b]!['kode'], isNull);
        expect(server.tabel['jamaah']![c]!['kode'], 'K2');
        expect(server.tabel['absensi'], hasLength(2));

        expect((await hp2.ambilJamaah(b))!.kode, isNull);
        expect(
          (await hp2.ambilJamaah(a))!.kode,
          'K1',
          reason: 'kode jamaah server yang sempat dikosongkan dilengkapi lagi',
        );
      },
    );

    test(
      'jamaah yang sudah dihapus lalu diimpor lagi: aktif kembali',
      () async {
        final a = await hp1.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
        await aturSensus(hp1, a, 'S1');
        await sinkron(hp1);
        await hp1.hapusJamaah(a);
        await sinkron(hp1);

        final b = await hp2.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
        await aturSensus(hp2, b, 'S1');
        await sinkron(hp2);

        expect(server.tabel['jamaah']!.keys, [a]);
        expect(server.tabel['jamaah']![a]!['deleted'], isFalse);
        expect(await hp2.ambilJamaah(a), isNotNull);
        await sinkron(hp1);
        expect(await hp1.ambilJamaah(a), isNotNull);
      },
    );
  });

  test('diterima hanya menghitung data yang benar-benar berubah', () async {
    final a = await hp1.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
    await hp1.gantiWajah(a, [sidik(1)], versiModel: versi);
    final s = await hp1.bukaSesi(waktu: DateTime(2026, 12, 20, 19));
    await hp1.absen(s, a, cara: 'wajah', skor: 0.9);
    await sinkron(hp1);

    // Data sendiri kembali dengan jam server: bukan data baru.
    expect((await sinkron(hp1)).totalDiterima, 0);

    final h = await sinkron(hp2);
    expect(h.diterima, {'jamaah': 1, 'wajah': 1, 'sesi': 1, 'absensi': 1});
    // Unduhan mengulang beberapa menit terakhir: tidak dihitung lagi.
    expect((await sinkron(hp2)).totalDiterima, 0);

    await hp1.simpanJamaah(id: a, nama: 'Ahmad Fauzi', setujuBiometrik: true);
    await sinkron(hp1);
    final ubah = await sinkron(hp2);
    expect(ubah.diterima, {'jamaah': 1, 'wajah': 0, 'sesi': 0, 'absensi': 0});
    expect((await hp2.ambilJamaah(a))!.nama, 'Ahmad Fauzi');
  });

  group('unduh saja (sinkron otomatis)', () {
    Future<HasilSinkron> unduh(AppDatabase db) =>
        MesinSinkron(db, server, ukuranHalaman: 2).jalankan(kirim: false);

    test('data server masuk, data HP ini tidak terkirim', () async {
      final a = await hp1.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
      await sinkron(hp1);
      final sebelum = server.jumlahKirim;

      await hp2.simpanJamaah(nama: 'Budi', setujuBiometrik: true);
      final h = await unduh(hp2);
      expect(h.kirim, isFalse);
      expect(h.diterima['jamaah'], 1);
      expect(h.totalTerkirim, 0);
      expect(server.jumlahKirim, sebelum);
      expect(await hp2.ambilJamaah(a), isNotNull);
      expect(await hp2.jumlahBelumUpload(), 1);
      expect(await hp2.bacaPengaturan(KunciPengaturan.lastSyncAt), isNotNull);

      await sinkron(hp2);
      expect(await hp2.jumlahBelumUpload(), 0);
      expect(server.tabel['jamaah'], hasLength(2));
    });

    test(
      'kode dipakai jamaah HP ini yang belum terkirim: dilengkapi saat kirim',
      () async {
        final a = await hp1.simpanJamaah(
          nama: 'Ahmad',
          kode: 'K1',
          setujuBiometrik: true,
        );
        final c = await hp1.simpanJamaah(nama: 'Citra', setujuBiometrik: true);
        await sinkron(hp1);
        // Citra diubah jauh setelah Ahmad (lewat jendela tumpang unduhan).
        server.tabel['jamaah']![c]!['updated_at'] = '2026-12-01T01:00:00Z';

        await hp2.simpanJamaah(nama: 'Budi', kode: 'K1', setujuBiometrik: true);
        await unduh(hp2);
        expect((await hp2.ambilJamaah(a))!.kode, isNull);

        final h = await sinkron(hp2);
        expect(h.catatan.single, contains('"K1"'));
        expect((await hp2.ambilJamaah(a))!.kode, 'K1');
      },
    );
  });

  test('sinkron kedua tanpa perubahan tidak mengirim apa-apa', () async {
    await hp1.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
    await sinkron(hp1);
    final sebelum = server.jumlahKirim;
    final h = await sinkron(hp1);
    expect(h.totalTerkirim, 0);
    expect(server.jumlahKirim, sebelum);
    expect(await hp1.bacaPengaturan(KunciPengaturan.lastSyncAt), isNotNull);
  });
}
