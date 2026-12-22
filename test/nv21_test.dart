import 'dart:typed_data';

import 'package:absensi_pengajian/core/face/face_detector.dart';
import 'package:absensi_pengajian/core/face/image_proses.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('nv21Rapat', () {
    test('buffer dengan padding dipotong ke lebar × tinggi × 1,5', () {
      // 640×480 dengan rowStride 704: plugin membuat 704×480 + 640×480/2.
      final kebesaran = Uint8List(704 * 480 + 640 * 480 ~/ 2);
      final hasil = nv21Rapat(kebesaran, 640, 480)!;
      expect(hasil.length, 640 * 480 * 3 ~/ 2);
    });

    test('buffer yang sudah pas tidak disalin', () {
      final pas = Uint8List(640 * 480 * 3 ~/ 2);
      expect(identical(nv21Rapat(pas, 640, 480), pas), isTrue);
    });

    test('buffer kekurangan ditolak', () {
      expect(nv21Rapat(Uint8List(100), 640, 480), isNull);
    });
  });

  test('NV21 abu-abu netral menjadi RGB abu-abu', () {
    const w = 4, h = 2;
    final nv21 = Uint8List(w * h * 3 ~/ 2)..fillRange(0, w * h, 128);
    nv21.fillRange(w * h, nv21.length, 128); // U = V = 128 → tanpa warna
    final g = nv21KeGambar(nv21, w, h);
    final p = g.getPixel(1, 1);
    expect([p.r, p.g, p.b], [128, 128, 128]);
  });

  test('potongWajah menghasilkan input 112×112×3 ternormalisasi', () {
    const w = 320, h = 240;
    final nv21 = Uint8List(w * h * 3 ~/ 2)..fillRange(0, w * h * 3 ~/ 2, 128);
    // Rotasi 270 (kamera depan): gambar tegak berukuran 240×320.
    final hasil = potongWajah(
      PermintaanPotong(
        nv21: nv21,
        lebar: w,
        tinggi: h,
        rotasi: 270,
        kiri: 60,
        atas: 100,
        lebarKotak: 120,
        tinggiKotak: 140,
        mata1: (100, 150),
        mata2: (150, 160),
      ),
    );
    expect(hasil.input.length, 112 * 112 * 3);
    expect(hasil.input.every((v) => v >= -1 && v <= 1), isTrue);
    expect(hasil.pratinjauJpg, isNotEmpty);
  });

  test('sudutMata: mata datar = 0, urutan titik tidak berpengaruh', () {
    expect(sudutMata((10, 50), (60, 50)), closeTo(0, 1e-9));
    expect(
      sudutMata((60, 60), (10, 50)),
      closeTo(sudutMata((10, 50), (60, 60)), 1e-9),
    );
  });
}
