import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/db/sesi_db.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('jumlah jamaah dan wajah, riwayat hadir', () async {
    expect(await db.jumlahJamaahDanWajah(), (0, 0));
    expect(await db.riwayatHadir(6), isEmpty);

    final a = await db.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
    final b = await db.simpanJamaah(nama: 'Budi', setujuBiometrik: true);
    final c = await db.simpanJamaah(nama: 'Citra', setujuBiometrik: true);
    await db
        .into(db.wajah)
        .insert(
          WajahCompanion.insert(
            id: 'w1',
            idJamaah: a,
            embedding: Uint8List(4),
            versiModel: 'v',
            updatedAt: DateTime(2026),
          ),
        );
    await db
        .into(db.wajah)
        .insert(
          WajahCompanion.insert(
            id: 'w2',
            idJamaah: a,
            embedding: Uint8List(4),
            versiModel: 'v',
            updatedAt: DateTime(2026),
          ),
        );
    await db.hapusJamaah(c);
    expect(await db.jumlahJamaahDanWajah(), (2, 1));

    final s1 = await db.bukaSesi(waktu: DateTime(2026, 12, 5, 19));
    await db.absen(s1, a, cara: 'manual');
    await db.absen(s1, b, cara: 'manual');
    await db.tutupSesi(s1.id, waktu: DateTime(2026, 12, 5, 21));
    await db.bukaSesi(waktu: DateTime(2026, 12, 12, 19));
    expect(await db.riwayatHadir(6), [('2026-12-05', 2), ('2026-12-12', 0)]);
    expect(await db.riwayatHadir(1), [('2026-12-12', 0)]);
  });
}
