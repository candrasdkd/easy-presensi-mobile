import 'dart:math';

import 'package:absensi_pengajian/core/security/pbkdf2.dart';
import 'package:crypto/crypto.dart';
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
    expect(
      (await db.hitungBelumTerkirim()).teks,
      '1 absen · 1 data jamaah · 2 sesi',
    );
  });

  test('formatTanggal memakai YYYY-MM-DD', () {
    expect(formatTanggal(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
  });

  group('PIN', () {
    String hex(List<int> b) =>
        b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

    test('PBKDF2-HMAC-SHA256 sesuai vektor uji', () {
      final p = 'password'.codeUnits, s = 'salt'.codeUnits;
      expect(
        hex(pbkdf2Sha256(p, s, 1)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
      expect(
        hex(pbkdf2Sha256(p, s, 4096)),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      );
      // Lebih dari satu blok keluaran.
      expect(
        hex(
          pbkdf2Sha256(
            'passwordPASSWORDpassword'.codeUnits,
            'saltSALTsaltSALTsaltSALTsaltSALTsalt'.codeUnits,
            4096,
            40,
          ),
        ),
        '348c89dbcbd32b2f32d814b8116e84cf2b17347ebc1800181c4e2a1fb8dd53e1'
        'c635518c7dac47e9',
      );
    });

    test('PBKDF2 sama dengan hitungan HMAC dari package:crypto', () {
      final acak = Random(7);
      List<int> bytes(int n) => List.generate(n, (_) => acak.nextInt(256));
      for (final n in [1, 6, 63, 64, 65, 100]) {
        final sandi = bytes(n), salt = bytes(24);
        final hmac = Hmac(sha256, sandi);
        var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
        final t = [...u];
        for (var i = 1; i < 25; i++) {
          u = hmac.convert(u).bytes;
          for (var j = 0; j < 32; j++) {
            t[j] ^= u[j];
          }
        }
        expect(pbkdf2Sha256(sandi, salt, 25), t, reason: 'sandi $n byte');
      }
    });

    test('PIN benar tanpa salah sebelumnya tidak menulis database', () async {
      final pin = PinService(db);
      await pin.atur('123456');
      await pumpEventQueue();
      var tulis = 0;
      final l = db.tableUpdates().listen((_) => tulis++);
      expect(await pin.periksa('123456'), isA<PinBenar>());
      await pumpEventQueue();
      expect(tulis, 0);
      await pin.periksa('000000');
      expect(await pin.periksa('123456'), isA<PinBenar>());
      expect(await db.bacaPengaturan(KunciPengaturan.pinSalah), isNull);
      await l.cancel();
    });

    test('disimpan sebagai hash PBKDF2 dan bisa dicocokkan', () async {
      final pin = PinService(db);
      expect(await pin.sudahDiatur(), isFalse);

      await pin.atur('123456');

      expect(await pin.sudahDiatur(), isTrue);
      expect(await pin.periksa('123456'), isA<PinBenar>());
      expect(
        await pin.periksa('654321'),
        isA<PinSalah>().having((h) => h.sisa, 'sisa', batasSalahPin - 1),
      );
      final hash = (await db.bacaPengaturan(KunciPengaturan.pinHash))!;
      expect(hash, startsWith(r'pbkdf2-sha256$'));
      expect(hash, isNot(contains('123456')));
    });

    test(
      'salah 5 kali = dikunci, tetap dikunci walau layar PIN dibuka ulang',
      () async {
        await PinService(db).atur('123456');
        final t = DateTime(2026, 12, 21, 19);
        for (var i = 1; i < batasSalahPin; i++) {
          expect(
            await PinService(db).periksa('000000', sekarang: t),
            isA<PinSalah>(),
          );
        }
        expect(
          await PinService(db).periksa('000000', sekarang: t),
          isA<PinTerkunci>(),
        );

        // Layanan baru (= layar baru) membaca kunci yang sama.
        final pin = PinService(db);
        final sebentar = t.add(const Duration(seconds: 5));
        expect(
          await pin.terkunciSampai(sekarang: sebentar),
          t.add(lamaKunciPin),
        );
        expect(
          await pin.periksa('123456', sekarang: sebentar),
          isA<PinTerkunci>(),
          reason: 'PIN benar pun ditolak selama dikunci',
        );

        final lewat = t.add(lamaKunciPin + const Duration(seconds: 1));
        expect(await pin.periksa('123456', sekarang: lewat), isA<PinBenar>());
        expect(await pin.terkunciSampai(sekarang: lewat), isNull);
        expect(
          await pin.periksa('000000', sekarang: lewat),
          isA<PinSalah>().having((h) => h.sisa, 'sisa', batasSalahPin - 1),
          reason: 'PIN benar mengulang hitungan dari nol',
        );
      },
    );

    test(
      'PIN dari versi lama (SHA-256) tetap bisa dipakai lalu di-upgrade',
      () async {
        await db.simpanPengaturan(KunciPengaturan.pinSalt, 'garam');
        await db.simpanPengaturan(
          KunciPengaturan.pinHash,
          hashPinLama('123456', 'garam'),
        );
        final pin = PinService(db);
        expect(await pin.periksa('654321'), isA<PinSalah>());
        expect(
          await db.bacaPengaturan(KunciPengaturan.pinHash),
          hashPinLama('123456', 'garam'),
          reason: 'PIN salah tidak mengubah apa-apa',
        );

        expect(await pin.periksa('123456'), isA<PinBenar>());
        expect(
          await db.bacaPengaturan(KunciPengaturan.pinHash),
          startsWith(r'pbkdf2-sha256$'),
        );
        expect(await pin.periksa('123456'), isA<PinBenar>());
      },
    );

    test('format PIN harus 6 digit angka', () {
      expect(formatPinValid('123456'), isTrue);
      expect(formatPinValid('12345'), isFalse);
      expect(formatPinValid('12a456'), isFalse);
    });
  });
}
