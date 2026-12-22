import 'dart:io';

import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/db/laporan_db.dart';
import 'package:absensi_pengajian/core/db/sesi_db.dart';
import 'package:absensi_pengajian/core/ekspor/tulis_xlsx.dart';
import 'package:absensi_pengajian/core/impor/baca_tabel.dart';
import 'package:absensi_pengajian/features/laporan/ekspor_laporan.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('huruf kolom', () {
    expect([0, 25, 26, 27, 701, 702].map(kolomHuruf), [
      'A',
      'Z',
      'AA',
      'AB',
      'ZZ',
      'AAA',
    ]);
  });

  test('xlsx laporan bisa dibaca ulang', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final a = await db.simpanJamaah(
      nama: 'Ahmad & <Putra>',
      namaPanggilan: 'Mad',
      setujuBiometrik: true,
    );
    await db.simpanJamaah(nama: 'Budi', setujuBiometrik: true);
    final s = await db.bukaSesi(waktu: DateTime(2026, 12, 5, 19));
    await db.absen(s, a, cara: 'wajah', skor: 0.912345);

    final r = await db.rekapBulan(2026, 12);
    final isi = buatXlsxLaporan(r);
    expect(namaFileLaporan(r), 'Laporan_Absensi_2026-12.xlsx');

    final t = bacaTabel('x.xlsx', isi);
    expect(t.first.take(7), [
      'No',
      'Nama Panggilan',
      'Nama Asli',
      'Kelompok',
      'Jenjang',
      'Gender',
      '05/12',
    ]);
    final mad = t.firstWhere((b) => b[1] == 'Mad');
    expect(mad[2], 'Ahmad & <Putra>');
    expect(mad[6], 'H');
    expect(mad.sublist(7, 10), ['1', '1', '100']);
    final budi = t.firstWhere((b) => b[1] == 'Budi');
    expect(budi[6], '-');

    final keluar = Platform.environment['SIMPAN_XLSX'];
    if (keluar != null) File(keluar).writeAsBytesSync(isi);
  });
}
