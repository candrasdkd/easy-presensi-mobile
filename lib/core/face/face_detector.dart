import 'dart:typed_data';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Pembungkus ML Kit Face Detection (offline, gratis).
class DetektorWajah {
  final _detektor = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true, // peluang mata terbuka → liveness
      enableLandmarks: true, // posisi mata → meluruskan wajah
      performanceMode: FaceDetectorMode.fast,
      minFaceSize: 0.15,
    ),
  );

  Future<List<Face>> deteksi(InputImage gambar) =>
      _detektor.processImage(gambar);

  Future<void> tutup() => _detektor.close();
}

/// Rotasi frame kamera supaya tegak. Aplikasi dikunci potret, jadi cukup
/// orientasi sensor (kamera depan umumnya 270°).
int rotasiFrame(CameraDescription kamera) => kamera.sensorOrientation % 360;

/// Buffer NV21 dengan panjang tepat lebar × tinggi × 1,5.
///
/// camera_android_camerax 0.7.x membuat buffer lebih panjang dari seharusnya
/// kalau Y plane di HP itu punya padding per baris (rowStride > lebar):
/// ukurannya = Y plane + padding + lebar×tinggi/2, padahal isi yang ditulis
/// tetap rapat (Y rapat lalu VU). ML Kit menolak buffer itu
/// (InputImageConverterError), jadi kelebihan di ujung dipotong.
Uint8List? nv21Rapat(Uint8List bytes, int lebar, int tinggi) {
  final panjang = lebar * tinggi * 3 ~/ 2;
  if (bytes.length < panjang) return null;
  return bytes.length == panjang
      ? bytes
      : Uint8List.sublistView(bytes, 0, panjang);
}

/// Frame CameraX dengan format NV21 datang sebagai satu plane.
/// [nv21] = hasil [nv21Rapat] dari frame yang sama.
InputImage? keInputImage(CameraImage frame, Uint8List nv21, int rotasi) {
  final r = InputImageRotationValue.fromRawValue(rotasi);
  if (r == null) return null;
  return InputImage.fromBytes(
    bytes: nv21,
    metadata: InputImageMetadata(
      size: Size(frame.width.toDouble(), frame.height.toDouble()),
      rotation: r,
      format: InputImageFormat.nv21,
      bytesPerRow: frame.width,
    ),
  );
}

enum MasalahWajah {
  tidakAda,
  lebihDariSatu,
  terlaluJauh,
  terlaluDekat,
  tidakDiTengah,
  menoleh,
  miring,
}

String pesanMasalah(MasalahWajah m) => switch (m) {
  MasalahWajah.tidakAda => 'Posisikan wajah di dalam bingkai',
  MasalahWajah.lebihDariSatu => 'Pastikan hanya satu wajah',
  MasalahWajah.terlaluJauh => 'Dekatkan wajah',
  MasalahWajah.terlaluDekat => 'Jauhkan sedikit',
  MasalahWajah.tidakDiTengah => 'Posisikan wajah di tengah bingkai',
  MasalahWajah.menoleh => 'Hadap lurus ke kamera',
  MasalahWajah.miring => 'Tegakkan kepala',
};

/// Patokan bingkai oval di layar kamera. Kamera ditampilkan penuh layar
/// (BoxFit.cover), jadi posisi vertikal layar = posisi vertikal gambar.
abstract final class BingkaiWajah {
  /// Pusat oval, sebagai pecahan tinggi layar/gambar.
  static const pusatY = 0.45;

  /// Lebar oval sebagai pecahan lebar layar.
  static const lebarLayar = 0.72;

  /// Tinggi oval = lebar × rasio ini.
  static const rasioTinggi = 1.32;
}

/// Cek letak & ukuran kotak wajah terhadap gambar tegak. `null` = pas.
/// Lebar wajah dibandingkan dengan LEBAR gambar; karena layar lebih sempit
/// dari gambar (cover), wajah 0,25–0,62 lebar gambar ≈ mengisi oval.
MasalahWajah? cekPosisi(
  Rect kotak,
  Size gambar, {
  double rasioMinimal = 0.25,
  double rasioMaksimal = 0.62,
  double toleransiX = 0.12,
  double toleransiY = 0.15,
}) {
  final rasio = kotak.width / gambar.width;
  if (rasio < rasioMinimal) return MasalahWajah.terlaluJauh;
  if (rasio > rasioMaksimal) return MasalahWajah.terlaluDekat;
  final dx = (kotak.center.dx / gambar.width - 0.5).abs();
  final dy = (kotak.center.dy / gambar.height - BingkaiWajah.pusatY).abs();
  if (dx > toleransiX || dy > toleransiY) return MasalahWajah.tidakDiTengah;
  return null;
}

/// Cek kualitas sebelum wajah dipakai. `null` = layak.
/// [gambarTegak] = ukuran gambar setelah diputar tegak.
/// [sudutMaksimalY] dilonggarkan saat langkah "toleh kiri/kanan".
MasalahWajah? cekKualitas(
  List<Face> wajah,
  Size gambarTegak, {
  double sudutMaksimalY = 15,
  double sudutMaksimalZ = 15,
}) {
  if (wajah.isEmpty) return MasalahWajah.tidakAda;
  if (wajah.length > 1) return MasalahWajah.lebihDariSatu;
  final f = wajah.first;
  final posisi = cekPosisi(f.boundingBox, gambarTegak);
  if (posisi != null) return posisi;
  if ((f.headEulerAngleY ?? 0).abs() > sudutMaksimalY) {
    return MasalahWajah.menoleh;
  }
  if ((f.headEulerAngleZ ?? 0).abs() > sudutMaksimalZ) {
    return MasalahWajah.miring;
  }
  return null;
}
