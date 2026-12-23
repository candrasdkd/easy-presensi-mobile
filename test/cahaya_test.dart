import 'dart:typed_data';

import 'package:absensi_pengajian/core/face/cahaya.dart';
import 'package:absensi_pengajian/core/face/image_proses.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Pemandangan 240×320 dengan wajah di kotak (60, 80, 120, 140).
/// Sama dengan `test/cahaya.test.ts` di versi web.
NilaiCahaya ukur({required int kiri, required int kanan, required int latar}) =>
    ukurCahaya(
      lebar: 240,
      tinggi: 320,
      terang: (x, y) => x >= 60 && x < 180 && y >= 80 && y < 220
          ? (x < 120 ? kiri : kanan)
          : latar,
      kiri: 60,
      atas: 80,
      lebarKotak: 120,
      tinggiKotak: 140,
    )!;

void main() {
  test('cahaya biasa tidak ditandai, termasuk kulit gelap', () {
    expect(ukur(kiri: 140, kanan: 130, latar: 120).masalah, isNull);
    expect(ukur(kiri: 65, kanan: 60, latar: 110).masalah, isNull);
    expect(ukur(kiri: 150, kanan: 95, latar: 90).masalah, isNull);
  });

  test('cahaya yang jelas buruk ditandai', () {
    expect(
      ukur(kiri: 60, kanan: 65, latar: 200).masalah,
      MasalahCahaya.membelakangi,
    );
    expect(ukur(kiri: 30, kanan: 35, latar: 40).masalah, MasalahCahaya.gelap);
    expect(ukur(kiri: 255, kanan: 200, latar: 90).masalah, MasalahCahaya.silau);
    expect(
      ukur(kiri: 180, kanan: 60, latar: 90).masalah,
      MasalahCahaya.samping,
    );
  });

  test('angka yang diukur sesuai gambarnya', () {
    final n = ukur(kiri: 100, kanan: 200, latar: 50);
    expect((n.kiri, n.kanan, n.latar), (100, 200, 50));
    expect(n.wajah, closeTo(150, 3));
  });

  test('kotak di luar gambar: tidak diukur', () {
    expect(
      ukurCahaya(
        lebar: 100,
        tinggi: 100,
        terang: (_, _) => 0,
        kiri: 200,
        atas: 200,
        lebarKotak: 50,
        tinggiKotak: 50,
      ),
      isNull,
    );
  });

  for (final rotasi in [0, 90, 180, 270]) {
    test('terangNv21 rotasi $rotasi sama dengan gambar yang diputar', () {
      const w = 6, h = 4;
      final nv21 = Uint8List(w * h * 3 ~/ 2)
        ..fillRange(w * h, w * h * 3 ~/ 2, 128);
      for (var i = 0; i < w * h; i++) {
        nv21[i] = i * 10;
      }
      final g = nv21KeGambar(nv21, w, h);
      final tegak = rotasi == 0 ? g : img.copyRotate(g, angle: rotasi);
      final baca = terangNv21(nv21, w, h, rotasi);
      for (var y = 0; y < tegak.height; y++) {
        for (var x = 0; x < tegak.width; x++) {
          expect(baca(x, y), tegak.getPixel(x, y).r, reason: '($x, $y)');
        }
      }
    });
  }

  group('PenjagaCahaya', () {
    final t0 = DateTime(2026, 12, 23, 19);
    DateTime detik(int d) => t0.add(Duration(seconds: d));

    test('menahan, lalu melepas setelah 6 detik dan mengingat masalahnya', () {
      final p = PenjagaCahaya();
      const m = MasalahCahaya.gelap;
      expect(p.periksa(m, waktu: detik(0)), m);
      expect(p.periksa(m, waktu: detik(5)), m);
      expect(p.dilewati, isNull);
      expect(p.periksa(m, waktu: detik(6)), isNull);
      expect(p.periksa(m, waktu: detik(7)), isNull);
      expect(p.dilewati, m);
      p.reset();
      expect(p.periksa(m, waktu: detik(8)), m);
    });

    test('cahaya membaik: langsung lanjut tanpa catatan', () {
      final p = PenjagaCahaya();
      expect(p.periksa(MasalahCahaya.gelap, waktu: detik(0)), isNotNull);
      expect(p.periksa(null, waktu: detik(3)), isNull);
      expect(p.periksa(MasalahCahaya.gelap, waktu: detik(7)), isNotNull);
      expect(p.dilewati, isNull);
    });
  });
}
