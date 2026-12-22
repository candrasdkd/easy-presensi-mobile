import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/db/sesi_db.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  final sabtu = DateTime(2026, 12, 19, 19, 30);
  final minggu = DateTime(2026, 12, 20, 8, 0);

  test('satu sesi per hari: buka dua kali = sesi yang sama', () async {
    final a = await db.bukaSesi(waktu: sabtu);
    final b = await db.bukaSesi(waktu: sabtu.add(const Duration(hours: 1)));
    expect(b.id, a.id);
    expect(a.tanggal, '2026-12-19');
    expect(a.status, 'buka');
  });

  test('sesi yang sudah ditutup dibuka lagi, bukan dibuat baru', () async {
    final a = await db.bukaSesi(waktu: sabtu);
    await db.tutupSesi(a.id, waktu: sabtu.add(const Duration(hours: 2)));
    expect((await db.ambilSesi(a.id))!.status, 'tutup');

    final b = await db.bukaSesi(waktu: sabtu.add(const Duration(hours: 3)));
    expect(b.id, a.id);
    expect(b.status, 'buka');
    expect(b.jamTutup, isNull);
    expect(await db.select(db.sesi).get(), hasLength(1));
  });

  test('sesi kemarin yang lupa ditutup ditutup otomatis', () async {
    final kemarin = await db.bukaSesi(waktu: sabtu);
    final hariIni = await db.bukaSesi(waktu: minggu);
    expect(hariIni.id, isNot(kemarin.id));

    final k = (await db.ambilSesi(kemarin.id))!;
    expect(k.status, 'tutup');
    expect(k.ditutupOtomatis, isTrue);
    expect(k.jamTutup!.day, 19);
    expect(await db.pantauSesiTerbuka().first, isNotNull);
    expect((await db.pantauSesiTerbuka().first)!.id, hariIni.id);
  });

  test(
    'absen: tercatat sekali, scan kedua = SudahAbsen dengan jam pertama',
    () async {
      final s = await db.bukaSesi(waktu: sabtu);
      final id = await db.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);

      final h1 = await db.absen(s, id, cara: 'wajah', skor: 0.88, waktu: sabtu);
      expect(h1, isA<AbsenTercatat>());

      final h2 = await db.absen(
        s,
        id,
        cara: 'manual',
        waktu: sabtu.add(const Duration(minutes: 30)),
      );
      expect(h2, isA<SudahAbsen>());
      final lama = (h2 as SudahAbsen).absen;
      expect(lama.cara, 'wajah', reason: 'catatan pertama tidak ditimpa');
      expect(lama.jamMasuk, sabtu);
      expect(lama.skor, closeTo(0.88, 1e-6));
    },
  );

  test('kehadiran, rekap, dan pembatalan absen', () async {
    final s = await db.bukaSesi(waktu: sabtu);
    final a = await db.simpanJamaah(nama: 'budi', setujuBiometrik: true);
    final b = await db.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
    final c = await db.simpanJamaah(nama: 'Citra', setujuBiometrik: false);

    await db.absen(s, a, cara: 'wajah', skor: 0.9);
    await db.absen(s, c, cara: 'manual');

    final daftar = await db.pantauKehadiran(s.tanggal).first;
    expect(daftar.map((k) => k.jamaah.nama), ['Ahmad', 'budi', 'Citra']);
    expect(daftar.map((k) => k.hadir), [false, true, true]);

    var r = await db.rekapSesi(s.tanggal);
    expect((r.hadir, r.lewatWajah, r.manual, r.tidakHadir), (2, 1, 1, 1));

    // Jamaah yang dihapus setelah hadir tetap ada di rekap hari itu.
    await db.hapusJamaah(a);
    r = await db.rekapSesi(s.tanggal);
    expect((r.hadir, r.totalJamaah), (2, 2));

    expect(await db.batalkanAbsen(c, s.tanggal), isTrue);
    // Yang sudah terupload tidak boleh dibatalkan dari HP.
    await (db.update(db.absensi)..where((t) => t.idJamaah.equals(a))).write(
      const AbsensiCompanion(statusUpload: Value(1)),
    );
    expect(await db.batalkanAbsen(a, s.tanggal), isFalse);

    expect(b, isNotEmpty);
    expect((await db.rekapSesi(s.tanggal)).hadir, 1);
  });
}
