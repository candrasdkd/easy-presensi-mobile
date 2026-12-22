import 'package:absensi_pengajian/app/providers.dart';
import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer c;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  Future<void> tunggu() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('sinkron terakhir di beranda ikut berubah setelah sinkron', () async {
    c.listen(ringkasanBerandaProvider, (_, _) {});
    expect(
      (await c.read(ringkasanBerandaProvider.future)).sinkronTerakhir,
      isNull,
    );

    // Disimpan paling akhir oleh MesinSinkron, tanpa mengubah tabel data.
    await db.simpanPengaturan(
      KunciPengaturan.lastSyncAt,
      DateTime.utc(2026, 12, 22, 12).toIso8601String(),
    );
    await tunggu();
    expect(
      (await c.read(ringkasanBerandaProvider.future)).sinkronTerakhir,
      DateTime.utc(2026, 12, 22, 12),
    );
  });

  test('jumlah belum terkirim dipantau, hanya saat berubah', () async {
    final nilai = <int>[];
    final langganan = db.pantauBelumUpload().listen(nilai.add);
    await tunggu();
    await db.simpanJamaah(nama: 'Ahmad', setujuBiometrik: false);
    await tunggu();
    await db.simpanPengaturan('apa_saja', '1');
    await tunggu();
    await langganan.cancel();
    expect(nilai, [0, 1]);
  });
}
