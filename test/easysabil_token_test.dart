import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/easysabil/layanan_easysabil.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late TokenMemori token;
  late LayananEasySabil layanan;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    token = TokenMemori();
    layanan = LayananEasySabil(db, token: token);
  });
  tearDown(() => db.close());

  test('token dari versi lama dipindah ke penyimpanan aman', () async {
    await db.simpanPengaturan('easysabil_uid', 'u1');
    await db.simpanPengaturan('easysabil_email', 'pengurus@contoh.id');
    await db.simpanPengaturan('easysabil_refresh', 'token-lama');

    final a = (await layanan.akun())!;
    expect(
      (a.uid, a.email, a.refreshToken),
      ('u1', 'pengurus@contoh.id', 'token-lama'),
    );
    expect(token.isi, 'token-lama');
    expect(
      await db.bacaPengaturan('easysabil_refresh'),
      isNull,
      reason: 'token tidak tersisa di database biasa',
    );
  });

  test('keluar menghapus token dan akun', () async {
    await db.simpanPengaturan('easysabil_uid', 'u1');
    await db.simpanPengaturan('easysabil_email', 'pengurus@contoh.id');
    await token.simpan('token');
    expect(await layanan.akun(), isNotNull);

    await layanan.keluar();

    expect(token.isi, isNull);
    expect(await layanan.akun(), isNull);
    expect(await db.bacaPengaturan('easysabil_email'), isNull);
  });

  test('tanpa token: belum login', () async {
    await db.simpanPengaturan('easysabil_uid', 'u1');
    await db.simpanPengaturan('easysabil_email', 'pengurus@contoh.id');
    expect(await layanan.akun(), isNull);
  });
}
