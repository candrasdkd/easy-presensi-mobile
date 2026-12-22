import 'dart:typed_data';

import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/face/face_matcher.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

Float32List sidik(double a) =>
    normalisasiL2(List.generate(192, (i) => i == 0 ? a : (i == 1 ? 1 - a : 0)));

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  const versi = 'mobilefacenet-v1';

  test('tambah lalu ubah jamaah memakai id yang sama', () async {
    final id = await db.simpanJamaah(
      nama: '  Ahmad Fauzi ',
      kode: '',
      setujuBiometrik: true,
    );
    var j = (await db.ambilJamaah(id))!;
    expect(j.nama, 'Ahmad Fauzi');
    expect(j.kode, isNull, reason: 'kode kosong disimpan null');

    await db.simpanJamaah(
      id: id,
      nama: 'Ahmad F.',
      jenisKelamin: 'L',
      setujuBiometrik: true,
    );
    j = (await db.ambilJamaah(id))!;
    expect(j.nama, 'Ahmad F.');
    expect(j.jenisKelamin, 'L');
    expect(j.statusUpload, 0);
  });

  test('kode jamaah tidak boleh dipakai dua orang', () async {
    final a = await db.simpanJamaah(
      nama: 'A',
      kode: 'JMH-001',
      setujuBiometrik: true,
    );
    await expectLater(
      db.simpanJamaah(nama: 'B', kode: 'JMH-001', setujuBiometrik: true),
      throwsA(isA<KodeSudahDipakai>()),
    );
    // Menyimpan ulang orang yang sama dengan kodenya sendiri boleh.
    await db.simpanJamaah(
      id: a,
      nama: 'A2',
      kode: 'JMH-001',
      setujuBiometrik: true,
    );
  });

  test(
    'gantiWajah mengganti sampel lama dan mengosongkan sidik lama',
    () async {
      final id = await db.simpanJamaah(nama: 'A', setujuBiometrik: true);
      await db.gantiWajah(id, [
        sidik(1),
        sidik(0.9),
        sidik(0.8),
      ], versiModel: versi);
      expect((await db.wajahAktif(id)).length, 3);

      await db.gantiWajah(id, [sidik(0.7), sidik(0.6)], versiModel: versi);
      expect((await db.wajahAktif(id)).length, 2);

      final semua = await db.select(db.wajah).get();
      final lama = semua.where((w) => w.deleted).toList();
      expect(lama.length, 3);
      expect(
        lama.every((w) => w.embedding.isEmpty),
        isTrue,
        reason: 'sidik yang dihapus tidak boleh tersisa',
      );
      expect(lama.every((w) => w.statusUpload == 0), isTrue);
    },
  );

  test(
    'daftar jamaah menghitung wajah aktif dan menyembunyikan yang dihapus',
    () async {
      final a = await db.simpanJamaah(nama: 'budi', setujuBiometrik: true);
      final b = await db.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
      final c = await db.simpanJamaah(nama: 'Candra', setujuBiometrik: false);
      await db.gantiWajah(a, [sidik(1), sidik(0.9)], versiModel: versi);
      await db.hapusJamaah(c);

      final daftar = await db.pantauJamaah().first;
      expect(
        daftar.map((d) => d.jamaah.nama),
        ['Ahmad', 'budi'],
        reason: 'urut nama tanpa peduli huruf besar',
      );
      expect(daftar.firstWhere((d) => d.jamaah.id == a).jumlahWajah, 2);
      expect(daftar.firstWhere((d) => d.jamaah.id == b).jumlahWajah, 0);
      expect(await db.ambilJamaah(c), isNull);
    },
  );

  test('hapusWajah menyisakan data jamaah', () async {
    final id = await db.simpanJamaah(nama: 'A', setujuBiometrik: true);
    await db.gantiWajah(id, [sidik(1)], versiModel: versi);
    await db.hapusWajah(id);
    expect(await db.wajahAktif(id), isEmpty);
    expect(await db.ambilJamaah(id), isNotNull);
  });

  test('semuaSampelWajah: hanya aktif, versi sama, bisa kecualikan', () async {
    final a = await db.simpanJamaah(nama: 'A', setujuBiometrik: true);
    final b = await db.simpanJamaah(nama: 'B', setujuBiometrik: true);
    final c = await db.simpanJamaah(nama: 'C', setujuBiometrik: true);
    await db.gantiWajah(a, [sidik(1), sidik(0.9)], versiModel: versi);
    await db.gantiWajah(b, [sidik(0.2)], versiModel: 'model-lain');
    await db.gantiWajah(c, [sidik(0.5)], versiModel: versi);
    await db.hapusJamaah(c);

    final s = await db.semuaSampelWajah(versiModel: versi);
    expect(s.map((x) => x.idJamaah).toSet(), {a});
    expect(s.first.embedding.length, 192);

    expect(
      await db.semuaSampelWajah(versiModel: versi, kecualiJamaah: a),
      isEmpty,
    );
  });
}
