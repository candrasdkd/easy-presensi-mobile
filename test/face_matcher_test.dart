import 'dart:typed_data';

import 'package:absensi_pengajian/core/face/face_matcher.dart';
import 'package:absensi_pengajian/core/face/liveness.dart';
import 'package:flutter_test/flutter_test.dart';

Float32List v(List<double> x) => normalisasiL2(x);

void main() {
  group('cosineSimilarity', () {
    test('vektor sama = 1, tegak lurus = 0, berlawanan = -1', () {
      expect(cosineSimilarity([1, 0], [2, 0]), closeTo(1, 1e-9));
      expect(cosineSimilarity([1, 0], [0, 3]), closeTo(0, 1e-9));
      expect(cosineSimilarity([1, 0], [-1, 0]), closeTo(-1, 1e-9));
    });

    test('panjang berbeda ditolak', () {
      expect(() => cosineSimilarity([1, 0], [1, 0, 0]), throwsArgumentError);
    });

    test('normalisasiL2 menghasilkan panjang 1', () {
      final n = normalisasiL2([3, 4]);
      expect(n[0], closeTo(0.6, 1e-6));
      expect(n[1], closeTo(0.8, 1e-6));
    });
  });

  group('FaceMatcher', () {
    const matcher = FaceMatcher(ambang: 0.75, selisihMinimal: 0.10);
    final sampel = [
      SampelWajah(idJamaah: 'ahmad', embedding: v([1, 0, 0])),
      SampelWajah(idJamaah: 'ahmad', embedding: v([0.9, 0.1, 0])),
      SampelWajah(idJamaah: 'budi', embedding: v([0, 1, 0])),
    ];

    test('cocok jelas → hadir, skor diambil dari sampel terbaik', () {
      final h = matcher.cocokkan(v([1, 0.02, 0]), sampel);
      expect(h.status, StatusCocok.hadir);
      expect(h.terbaik!.idJamaah, 'ahmad');
      expect(h.terbaik!.skor, greaterThan(0.99));
      expect(h.peringkat.length, 2, reason: 'satu skor per jamaah');
    });

    test('di bawah ambang → tidak dikenali', () {
      final h = matcher.cocokkan(v([0, 0, 1]), sampel);
      expect(h.status, StatusCocok.tidakDikenali);
    });

    test('dua jamaah sama-sama mirip → ragu', () {
      final h = matcher.cocokkan(v([1, 1, 0]), [
        SampelWajah(idJamaah: 'a', embedding: v([1, 0.9, 0])),
        SampelWajah(idJamaah: 'b', embedding: v([0.9, 1, 0])),
      ]);
      expect(h.terbaik!.skor, greaterThanOrEqualTo(0.75));
      expect(h.status, StatusCocok.ragu);
    });

    test('belum ada sampel → tidak dikenali', () {
      expect(
        matcher.cocokkan(v([1, 0]), const []).status,
        StatusCocok.tidakDikenali,
      );
    });
  });

  test('embedding bolak-balik ke bytes tidak berubah', () {
    final e = Float32List.fromList(List.generate(192, (i) => i / 192));
    final b = embeddingKeBytes(e);
    expect(b.length, 768);
    expect(bytesKeEmbedding(b), e);
  });

  group('DetektorKedip', () {
    final t0 = DateTime(2026, 12, 21, 19);
    DateTime t(int ms) => t0.add(Duration(milliseconds: ms));

    test('terbuka → tertutup → terbuka = lulus', () {
      final d = DetektorKedip();
      d.proses(0.9, 0.9, waktu: t(0));
      d.proses(0.1, 0.1, waktu: t(100));
      expect(d.proses(0.95, 0.9, waktu: t(250)), TahapKedip.lulus);
    });

    test('mata terus terbuka (foto) tidak lulus', () {
      final d = DetektorKedip();
      for (var i = 0; i < 20; i++) {
        d.proses(0.9, 0.9, waktu: t(i * 100));
      }
      expect(d.lulus, isFalse);
    });

    test('hanya satu mata tertutup (kedip sebelah) tidak dihitung', () {
      final d = DetektorKedip();
      d.proses(0.9, 0.9, waktu: t(0));
      d.proses(0.1, 0.9, waktu: t(100));
      d.proses(0.9, 0.9, waktu: t(200));
      expect(d.lulus, isFalse);
    });

    test('lewat batas waktu = gagal, reset bisa mencoba lagi', () {
      final d = DetektorKedip(batasWaktu: const Duration(seconds: 2));
      d.proses(0.9, 0.9, waktu: t(0));
      expect(d.proses(0.1, 0.1, waktu: t(3000)), TahapKedip.gagal);
      d.reset();
      expect(d.tahap, TahapKedip.tungguTerbuka);
    });
  });

  group('rincianSkor', () {
    const m = FaceMatcher();
    HasilCocok hasil(StatusCocok s, List<double> skor) => HasilCocok(
      status: s,
      peringkat: [for (final (i, x) in skor.indexed) SkorJamaah('$i', x)],
    );

    test('nyaris lolos tidak dibulatkan menjadi lolos', () {
      expect(
        rincianSkor(hasil(StatusCocok.tidakDikenali, [0.748, 0.2]), m),
        'Kemiripan 0.74 · perlu 0.75',
      );
    });
    test('ragu menyebut orang kedua tanpa nama', () {
      expect(
        rincianSkor(hasil(StatusCocok.ragu, [0.81, 0.76]), m),
        'Kemiripan 0.81 · orang kedua 0.76',
      );
    });
    test('hadir atau tanpa data: tidak ada rincian', () {
      expect(rincianSkor(hasil(StatusCocok.hadir, [0.9]), m), isNull);
      expect(rincianSkor(hasil(StatusCocok.tidakDikenali, []), m), isNull);
    });
  });
}
