import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('nilai bawaan pengaturan scan', () async {
    expect(await db.ambangSkor(), 0.75);
    expect(await db.selisihSkor(), 0.10);
    expect(await db.batasIdleDetik(), 30);
    expect(await db.wajibKedip(), isFalse);
  });

  test('pengaturan tersimpan dan nilai rusak kembali ke bawaan', () async {
    await db.simpanPengaturan(KunciPengaturan.ambangSkor, '0.82');
    await db.simpanPengaturan(KunciPengaturan.batasIdle, '0');
    expect(await db.ambangSkor(), 0.82);
    expect(await db.batasIdleDetik(), 0);

    await db.simpanPengaturan(KunciPengaturan.ambangSkor, 'abc');
    expect(await db.ambangSkor(), 0.75);
  });
}
