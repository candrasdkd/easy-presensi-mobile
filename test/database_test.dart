import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/security/pin.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> isiJamaahDanSesi() async {
    final sekarang = DateTime(2026, 12, 21, 19, 30);
    await db
        .into(db.jamaah)
        .insert(
          JamaahCompanion.insert(id: 'j1', nama: 'Ahmad', updatedAt: sekarang),
        );
    await db
        .into(db.sesi)
        .insert(
          SesiCompanion.insert(
            id: 's1',
            tanggal: '2026-12-21',
            jamBuka: sekarang,
            idHp: 'hp-a',
          ),
        );
    await db
        .into(db.sesi)
        .insert(
          SesiCompanion.insert(
            id: 's2',
            tanggal: '2026-12-21',
            jamBuka: sekarang,
            idHp: 'hp-b',
          ),
        );
  }

  AbsensiCompanion absen(String idSesi, String idHp, DateTime jam) =>
      AbsensiCompanion.insert(
        idJamaah: 'j1',
        tanggal: '2026-12-21',
        idSesi: idSesi,
        jamMasuk: jam,
        cara: 'wajah',
        idHp: idHp,
        skor: const Value(0.83),
      );

  test('id HP dibuat sekali dan tetap sama', () async {
    final a = await db.idHp();
    final b = await db.idHp();
    expect(a, isNotEmpty);
    expect(b, a);
  });

  test(
    'absensi jamaah yang sama di tanggal yang sama hanya tercatat sekali',
    () async {
      await isiJamaahDanSesi();
      final pertama = await db.catatAbsensi(
        absen('s1', 'hp-a', DateTime(2026, 12, 21, 19, 42)),
      );
      final kedua = await db.catatAbsensi(
        absen('s2', 'hp-b', DateTime(2026, 12, 21, 19, 50)),
      );

      expect(pertama, isTrue);
      expect(kedua, isFalse);
      expect(await db.jumlahHadir('2026-12-21'), 1);

      final tersimpan = await db.select(db.absensi).getSingle();
      expect(tersimpan.idSesi, 's1', reason: 'data pertama tidak tertimpa');
    },
  );

  test('cara absen selain wajah/manual ditolak', () async {
    await isiJamaahDanSesi();
    final salah = absen(
      's1',
      'hp-a',
      DateTime(2026, 12, 21, 19, 42),
    ).copyWith(cara: const Value('titip'));
    expect(() => db.into(db.absensi).insert(salah), throwsA(anything));
  });

  test('jumlah belum upload menghitung semua tabel', () async {
    await isiJamaahDanSesi();
    await db.catatAbsensi(absen('s1', 'hp-a', DateTime(2026, 12, 21, 19, 42)));
    // 1 jamaah + 2 sesi + 1 absensi
    expect(await db.jumlahBelumUpload(), 4);
  });

  test('formatTanggal memakai YYYY-MM-DD', () {
    expect(formatTanggal(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
  });

  group('PIN', () {
    test('disimpan sebagai hash dan bisa dicocokkan', () async {
      final pin = PinService(db);
      expect(await pin.sudahDiatur(), isFalse);

      await pin.atur('123456');

      expect(await pin.sudahDiatur(), isTrue);
      expect(await pin.cocok('123456'), isTrue);
      expect(await pin.cocok('654321'), isFalse);
      expect(
        await db.bacaPengaturan(KunciPengaturan.pinHash),
        isNot(contains('123456')),
      );
    });

    test('format PIN harus 6 digit angka', () {
      expect(formatPinValid('123456'), isTrue);
      expect(formatPinValid('12345'), isFalse);
      expect(formatPinValid('12a456'), isFalse);
    });
  });
}
