import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/db/laporan_db.dart';
import 'package:absensi_pengajian/core/db/sesi_db.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('rekap bulanan: pertemuan per tanggal, persentase per jamaah', () async {
    final a = await db.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
    final b = await db.simpanJamaah(nama: 'Budi', setujuBiometrik: true);
    final c = await db.simpanJamaah(nama: 'Citra', setujuBiometrik: true);

    final s1 = await db.bukaSesi(waktu: DateTime(2026, 12, 5, 19));
    await db.absen(s1, a, cara: 'wajah', skor: 0.9);
    await db.absen(s1, b, cara: 'manual');
    await db.tutupSesi(s1.id, waktu: DateTime(2026, 12, 5, 21));

    final s2 = await db.bukaSesi(waktu: DateTime(2026, 12, 12, 19));
    await db.absen(s2, a, cara: 'wajah', skor: 0.88);

    // Tanggal yang sama dibuka juga di HP lain (masuk lewat sinkron).
    await db
        .into(db.sesi)
        .insert(
          SesiCompanion.insert(
            id: 'sesi-hp2',
            tanggal: '2026-12-12',
            jamBuka: DateTime(2026, 12, 12, 19),
            idHp: 'hp-2',
          ),
        );
    await db
        .into(db.absensi)
        .insert(
          AbsensiCompanion.insert(
            idJamaah: c,
            tanggal: '2026-12-12',
            idSesi: 'sesi-hp2',
            jamMasuk: DateTime(2026, 12, 12, 19, 5),
            cara: 'manual',
            idHp: 'hp-2',
          ),
        );

    // Bulan lain tidak ikut.
    final s3 = await db.bukaSesi(waktu: DateTime(2027, 1, 2, 19));
    await db.absen(s3, c, cara: 'manual');

    expect(await db.bulanTersedia(), [(2027, 1), (2026, 12)]);

    final r = await db.rekapBulan(2026, 12);
    expect(r.tanggal, ['2026-12-05', '2026-12-12']);
    expect(r.pertemuan.map((p) => (p.hadir, p.wajah, p.manual)), [
      (2, 1, 1),
      (2, 1, 1),
    ]);
    expect(r.totalHadir, 4);
    expect(r.rataHadir, 2);
    expect(r.persenKehadiran, closeTo(4 / 6, 1e-9));
    final per = {for (final x in r.jamaah) x.jamaah.nama: r.persen(x)};
    expect(per, {'Ahmad': 1.0, 'Budi': 0.5, 'Citra': 0.5});
  });

  test(
    'jamaah terhapus tetap muncul kalau pernah hadir di bulan itu',
    () async {
      final a = await db.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
      await db.simpanJamaah(nama: 'Budi', setujuBiometrik: true);
      final s = await db.bukaSesi(waktu: DateTime(2026, 12, 5, 19));
      await db.absen(s, a, cara: 'manual');
      await db.hapusJamaah(a);

      final r = await db.rekapBulan(2026, 12);
      expect(r.jamaah.map((x) => x.jamaah.nama).toSet(), {'Ahmad', 'Budi'});
      expect((await db.rekapBulan(2026, 11)).pertemuan, isEmpty);
    },
  );
}
