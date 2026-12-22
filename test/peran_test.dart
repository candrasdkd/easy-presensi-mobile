import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/peran.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LayananPeran peran;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    peran = LayananPeran(db);
  });
  tearDown(() => db.close());

  test('belum pernah dicek dianggap admin (perilaku lama)', () async {
    expect(await peran.pantauModeCoba('u1').first, isFalse);
  });

  test('tanpa login bukan mode coba', () async {
    expect(await peran.pantauModeCoba(null).first, isFalse);
  });

  test('akun penguji masuk mode coba, per akun', () async {
    await db.simpanPengaturan('peran_u1', LayananPeran.penguji);
    await db.simpanPengaturan('peran_u2', LayananPeran.admin);
    expect(await peran.pantauModeCoba('u1').first, isTrue);
    expect(await peran.pantauModeCoba('u2').first, isFalse);
  });
}
