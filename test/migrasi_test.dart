import 'dart:io';
import 'dart:typed_data';

import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/impor/impor_jamaah.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test(
    'database versi 1 di HP naik ke versi terbaru tanpa kehilangan data',
    () async {
      final dir = await Directory.systemTemp.createTemp('migrasi');
      final file = File('${dir.path}/db.sqlite');

      // Buat database versi 1 persis seperti yang dibuat aplikasi lama.
      final lama = AppDatabase(NativeDatabase(file));
      final idA = await lama.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
      await lama.gantiWajah(idA, [
        Float32List.fromList(List.filled(192, 0.1)),
      ], versiModel: 'v1');
      await lama.close();
      final raw = sqlite3.open(file.path);
      raw.execute('ALTER TABLE wajah DROP COLUMN sumber');
      raw.execute('DROP INDEX jamaah_id_sensus');
      raw.execute('ALTER TABLE jamaah DROP COLUMN nama_panggilan');
      raw.execute('ALTER TABLE jamaah DROP COLUMN id_sensus');
      raw.execute('ALTER TABLE jamaah DROP COLUMN kelompok');
      raw.execute('ALTER TABLE jamaah DROP COLUMN jenjang');
      raw.execute('PRAGMA user_version = 1');
      raw.close();

      final baru = AppDatabase(NativeDatabase(file));
      final daftar = await baru.pantauJamaah().first;
      expect(daftar.single.jamaah.nama, 'Ahmad');
      await baru.simpanJamaah(
        id: daftar.single.jamaah.id,
        nama: 'Ahmad',
        kelompok: 'Kelompok 1',
        jenjang: 'Dewasa',
        setujuBiometrik: true,
      );
      final a = (await baru.ambilJamaah(daftar.single.jamaah.id))!;
      expect((a.kelompok, a.jenjang), ('Kelompok 1', 'Dewasa'));

      // Versi 3: kolom id_sensus + indeks unik.
      final r = await baru.imporJamaah(const [
        BarisJamaah(
          nomorBaris: 2,
          nama: 'Ahmad',
          namaPanggilan: 'Mad',
          idSensus: 'u-1',
        ),
      ]);
      expect(r.diperbarui, 1);
      final a3 = (await baru.ambilJamaah(a.id))!;
      expect((a3.idSensus, a3.namaTampil), ('u-1', 'Mad'));
      final indeks = await baru
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND name = 'jamaah_id_sensus'",
          )
          .get();
      expect(indeks, hasLength(1));

      // Versi 5: wajah lama dianggap sampel pendaftaran.
      final w = await baru.select(baru.wajah).get();
      expect(w.single.sumber, 'daftar');
      await baru.close();
      await dir.delete(recursive: true);
    },
  );
}
