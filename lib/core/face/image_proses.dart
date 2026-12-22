import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Data mentah satu frame + posisi wajah, dikirim ke isolate untuk diproses.
/// Koordinat kotak & mata mengikuti gambar yang SUDAH diputar tegak
/// (sama seperti hasil ML Kit).
class PermintaanPotong {
  const PermintaanPotong({
    required this.nv21,
    required this.lebar,
    required this.tinggi,
    required this.rotasi,
    required this.kiri,
    required this.atas,
    required this.lebarKotak,
    required this.tinggiKotak,
    this.mata1,
    this.mata2,
    this.ukuran = 112,
  });

  final Uint8List nv21;
  final int lebar;
  final int tinggi;

  /// 0, 90, 180, atau 270 derajat searah jarum jam.
  final int rotasi;
  final double kiri, atas, lebarKotak, tinggiKotak;

  /// Posisi dua mata (x, y), urutan bebas. Dipakai untuk meluruskan wajah.
  final (double, double)? mata1, mata2;

  /// Sisi input model (MobileFaceNet: 112).
  final int ukuran;
}

class HasilPotong {
  const HasilPotong({required this.input, required this.pratinjauJpg});

  /// Piksel RGB ternormalisasi ((v - 127.5) / 128), urutan HWC.
  final Float32List input;

  /// Wajah hasil potong, untuk ditampilkan di layar uji.
  final Uint8List pratinjauJpg;
}

/// NV21: bidang Y (lebar × tinggi), lalu V/U berselang-seling setengah resolusi.
img.Image nv21KeGambar(Uint8List nv21, int lebar, int tinggi) {
  final rgb = Uint8List(lebar * tinggi * 3);
  final ukuranY = lebar * tinggi;
  var o = 0;
  for (var y = 0; y < tinggi; y++) {
    final barisUv = ukuranY + (y >> 1) * lebar;
    for (var x = 0; x < lebar; x++) {
      final yy = nv21[y * lebar + x];
      final iUv = barisUv + (x & ~1);
      final v = nv21[iUv] - 128;
      final u = nv21[iUv + 1] - 128;
      rgb[o++] = _jepit(yy + 1.402 * v);
      rgb[o++] = _jepit(yy - 0.344136 * u - 0.714136 * v);
      rgb[o++] = _jepit(yy + 1.772 * u);
    }
  }
  return img.Image.fromBytes(
    width: lebar,
    height: tinggi,
    bytes: rgb.buffer,
    numChannels: 3,
  );
}

int _jepit(double n) => n < 0 ? 0 : (n > 255 ? 255 : n.round());

/// Sudut garis kedua mata dalam derajat (0 = lurus mendatar).
double sudutMata((double, double) a, (double, double) b) {
  final (kiri, kanan) = a.$1 <= b.$1 ? (a, b) : (b, a);
  return math.atan2(kanan.$2 - kiri.$2, kanan.$1 - kiri.$1) * 180 / math.pi;
}

/// Menjalankan [potongWajah] di isolate terpisah supaya UI tidak tersendat.
/// Sengaja top-level: closure hanya membawa [p], bukan objek State/kamera.
Future<HasilPotong> potongWajahDiIsolate(PermintaanPotong p) =>
    Isolate.run(() => potongWajah(p));

/// Putar tegak → potong persegi di sekitar wajah → luruskan mata → 112×112.
/// Fungsi murni, aman dijalankan di `Isolate.run`.
HasilPotong potongWajah(PermintaanPotong p) {
  var gambar = nv21KeGambar(p.nv21, p.lebar, p.tinggi);
  if (p.rotasi % 360 != 0) gambar = img.copyRotate(gambar, angle: p.rotasi);

  final cx = p.kiri + p.lebarKotak / 2;
  final cy = p.atas + p.tinggiKotak / 2;
  final sisi = math.max(p.lebarKotak, p.tinggiKotak);

  // Potong lebih lebar dulu supaya sudut tidak kosong setelah diputar.
  final sisiLebar = sisi * 1.5;
  final x0 = (cx - sisiLebar / 2).round().clamp(0, gambar.width - 1);
  final y0 = (cy - sisiLebar / 2).round().clamp(0, gambar.height - 1);
  final x1 = (cx + sisiLebar / 2).round().clamp(x0 + 1, gambar.width);
  final y1 = (cy + sisiLebar / 2).round().clamp(y0 + 1, gambar.height);
  var wajah = img.copyCrop(
    gambar,
    x: x0,
    y: y0,
    width: x1 - x0,
    height: y1 - y0,
  );

  if (p.mata1 != null && p.mata2 != null) {
    final sudut = sudutMata(p.mata1!, p.mata2!);
    if (sudut.abs() > 1) {
      // copyRotate memutar searah jarum jam; putar balik supaya mata datar.
      wajah = img.copyRotate(
        wajah,
        angle: -sudut,
        interpolation: img.Interpolation.linear,
      );
    }
  }

  // Potong tengah seukuran kotak wajah asli.
  final skala = sisi / sisiLebar;
  final s = (math.min(wajah.width, wajah.height) * skala).round();
  wajah = img.copyCrop(
    wajah,
    x: (wajah.width - s) ~/ 2,
    y: (wajah.height - s) ~/ 2,
    width: s,
    height: s,
  );

  final kecil = img.copyResize(
    wajah,
    width: p.ukuran,
    height: p.ukuran,
    interpolation: img.Interpolation.linear,
  );

  final piksel = kecil.getBytes(order: img.ChannelOrder.rgb);
  final input = Float32List(piksel.length);
  for (var i = 0; i < piksel.length; i++) {
    input[i] = (piksel[i] - 127.5) / 128.0;
  }
  return HasilPotong(
    input: input,
    pratinjauJpg: Uint8List.fromList(img.encodeJpg(kecil, quality: 85)),
  );
}
