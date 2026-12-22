import 'dart:math';
import 'dart:typed_data';

import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/face/face_matcher.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Vektor acak ternormalisasi, deterministik per [benih].
Float32List acak(int benih) {
  final r = Random(benih);
  return normalisasiL2([for (var i = 0; i < 192; i++) r.nextDouble() - 0.5]);
}

/// Campuran [a] dan [b]: makin besar [t], makin mirip [b].
Float32List campur(Float32List a, Float32List b, double t) => normalisasiL2([
  for (var i = 0; i < a.length; i++) a[i] * (1 - t) + b[i] * t,
]);

void main() {
  group('sampel belajar otomatis', () {
    late AppDatabase db;
    late String id;
    final dasar = acak(1);
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      id = await db.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
    });
    tearDown(() => db.close());

    Future<List<WajahRow>> aktif() =>
        (db.select(db.wajah)..where((t) => t.deleted.equals(false))).get();

    test('tidak belajar untuk jamaah yang belum daftar wajah', () async {
      expect(await db.belajarSampelWajah(id, acak(2), versiModel: 'v'), false);
      expect(await aktif(), isEmpty);
    });

    test('sidik yang hampir sama tidak disimpan ulang', () async {
      await db.gantiWajah(id, [dasar], versiModel: 'v');
      expect(
        await db.belajarSampelWajah(
          id,
          campur(dasar, acak(9), 0.05),
          versiModel: 'v',
        ),
        false,
      );
    });

    test('maksimal 5 sampel otomatis, sampel daftar tidak tersentuh', () async {
      await db.gantiWajah(id, [dasar, acak(3)], versiModel: 'v');
      for (var i = 0; i < 7; i++) {
        final baru = await db.belajarSampelWajah(
          id,
          acak(100 + i),
          versiModel: 'v',
        );
        expect(baru, isTrue);
      }
      final w = await aktif();
      expect(w.where((x) => x.sumber == 'daftar'), hasLength(2));
      expect(w.where((x) => x.sumber == 'otomatis'), hasLength(5));
      // Sampel otomatis yang dibuang ditandai untuk diupload sebagai hapus.
      final buang = await (db.select(
        db.wajah,
      )..where((t) => t.deleted.equals(true))).get();
      expect(buang, hasLength(2));
      expect(buang.every((x) => x.statusUpload == 0), isTrue);
      expect(
        (await db.semuaSampelWajah(versiModel: 'v')).length,
        7,
        reason: 'sampel otomatis ikut dipakai mencocokkan',
      );
    });

    test('daftar ulang menghapus sampel otomatis juga', () async {
      await db.gantiWajah(id, [dasar], versiModel: 'v');
      await db.belajarSampelWajah(id, acak(50), versiModel: 'v');
      await db.gantiWajah(id, [acak(60)], versiModel: 'v');
      final w = await aktif();
      expect(w.single.sumber, 'daftar');
    });
  });

  group('layakDipelajari', () {
    const m = FaceMatcher(ambang: 0.75, selisihMinimal: 0.10);
    HasilCocok h(double a, [double? b]) => HasilCocok(
      status: StatusCocok.hadir,
      peringkat: [SkorJamaah('a', a), if (b != null) SkorJamaah('b', b)],
    );

    test('hanya yang jauh di atas ambang dan unggul jelas', () {
      expect(layakDipelajari(h(0.80), m), isFalse);
      expect(layakDipelajari(h(0.83), m), isTrue);
      expect(layakDipelajari(h(0.86, 0.75), m), isFalse);
      expect(layakDipelajari(h(0.86, 0.70), m), isTrue);
      expect(
        layakDipelajari(
          const HasilCocok(
            status: StatusCocok.ragu,
            peringkat: [SkorJamaah('a', 0.9)],
          ),
          m,
        ),
        isFalse,
      );
    });
  });

  group('GabungFrame', () {
    final a = acak(1), b = acak(2);
    final sampel = [
      SampelWajah(idJamaah: 'A', embedding: a),
      SampelWajah(idJamaah: 'B', embedding: b),
    ];
    const m = FaceMatcher(ambang: 0.75, selisihMinimal: 0.10);

    test('frame pertama sangat yakin → langsung diputuskan', () {
      final g = GabungFrame(m);
      final r = g.tambah(a, sampel)!;
      expect(r.$1.status, StatusCocok.hadir);
      expect(r.$1.terbaik!.idJamaah, 'A');
      expect(g.sedangMengumpulkan, isFalse);
    });

    test('frame buram lalu frame bagus → hadir dari frame terbaik', () {
      final g = GabungFrame(m);
      final buram = campur(a, acak(7), 0.75);
      expect(g.tambah(buram, sampel), isNull);
      expect(g.jumlahFrame, 1);
      final r = g.tambah(a, sampel)!;
      expect(r.$1.status, StatusCocok.hadir);
      expect(identical(r.$2, a), isTrue);
    });

    test('tiga frame tidak dikenali → tidak dikenali', () {
      final g = GabungFrame(m);
      expect(g.tambah(acak(30), sampel), isNull);
      expect(g.tambah(acak(31), sampel), isNull);
      final r = g.tambah(acak(32), sampel)!;
      expect(r.$1.status, StatusCocok.tidakDikenali);
      expect(g.sedangMengumpulkan, isFalse);
    });

    test('frame menunjuk orang berbeda → ragu', () {
      // ambang tinggi supaya tidak ada yang "langsung yakin".
      final g = GabungFrame(
        const FaceMatcher(ambang: 0.75, selisihMinimal: 0.10),
        yakinLangsung: 0.5,
      );
      expect(g.tambah(campur(a, b, 0.1), sampel), isNull);
      expect(g.tambah(campur(a, b, 0.9), sampel), isNull);
      final r = g.tambah(acak(40), sampel)!;
      expect(r.$1.status, StatusCocok.ragu);
    });
  });
}
