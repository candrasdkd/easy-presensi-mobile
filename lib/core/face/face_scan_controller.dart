import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import 'face_detector.dart';
import 'face_embedder.dart';
import 'image_proses.dart';

/// Hasil deteksi satu frame, diberikan ke alur (daftar/cocokkan/absen).
class InfoWajah {
  const InfoWajah({this.wajah, this.masalah, required this.gambarTegak});

  final Face? wajah;
  final MasalahWajah? masalah;
  final Size gambarTegak;

  bool get layak => wajah != null && masalah == null;

  /// Sudut toleh kiri/kanan (derajat). Tandanya bergantung pada orientasi
  /// kamera, jadi alur sebaiknya membandingkan tanda, bukan menebak arah.
  double get yaw => wajah?.headEulerAngleY ?? 0;

  /// Sudut dongak/tunduk (derajat).
  double get pitch => wajah?.headEulerAngleX ?? 0;

  double? get mataKiri => wajah?.leftEyeOpenProbability;
  double? get mataKanan => wajah?.rightEyeOpenProbability;
  bool get mataTerbuka => (mataKiri ?? 1) >= 0.5 && (mataKanan ?? 1) >= 0.5;
}

class SidikWajah {
  const SidikWajah({
    required this.embedding,
    required this.pratinjauJpg,
    required this.durasiMs,
  });

  final Float32List embedding;
  final Uint8List pratinjauJpg;
  final int durasiMs;
}

/// Mengurus kamera depan, deteksi wajah per frame, dan pembuatan sidik wajah.
///
/// Alur pemakai memutuskan kapan mengambil sidik lewat [saatFrame]:
/// kembalikan `true` untuk mengambil sidik dari frame itu. Setelah itu
/// controller otomatis berhenti sejenak sampai [lanjut] dipanggil.
class FaceScanController extends ChangeNotifier {
  FaceScanController({required this.saatFrame, required this.saatSidik});

  bool Function(InfoWajah info) saatFrame;
  void Function(SidikWajah sidik) saatSidik;

  /// Batas toleh kiri/kanan sebelum wajah dianggap "menoleh".
  double sudutMaksimalY = 15;

  final _detektor = DetektorWajah();
  FaceEmbedder? _embedder;
  CameraController? _kamera;
  int _rotasi = 0;

  bool _sibuk = false;
  bool _jeda = false;
  bool _dibuang = false;
  String? _galat;

  CameraController? get kamera => _kamera;
  bool get siap => _kamera?.value.isInitialized ?? false;
  String? get galat => _galat;

  Future<void> mulai() async {
    try {
      _embedder ??= await FaceEmbedder.muat();
    } catch (e) {
      _setGalat('Model wajah belum terpasang atau rusak.\n$e');
      return;
    }
    try {
      final daftar = await availableCameras();
      final depan = daftar.firstWhere(
        (k) => k.lensDirection == CameraLensDirection.front,
        orElse: () => daftar.first,
      );
      _rotasi = rotasiFrame(depan);
      final c = CameraController(
        depan,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await c.initialize();
      if (_dibuang) {
        await c.dispose();
        return;
      }
      await c.startImageStream(_olahFrame);
      _kamera = c;
      notifyListeners();
    } on CameraException catch (e) {
      _setGalat(
        e.code == 'CameraAccessDenied'
            ? 'Izin kamera ditolak. Aktifkan di Setelan HP.'
            : 'Kamera gagal dibuka: ${e.description}',
      );
    }
  }

  void _setGalat(String pesan) {
    if (_dibuang) return;
    _galat = pesan;
    notifyListeners();
  }

  /// Matikan kamera sepenuhnya (hemat baterai, HP tidak panas).
  /// Model wajah tetap dimuat; panggil [mulai] untuk menyalakan lagi.
  Future<void> matikanKamera() async {
    _jeda = true;
    final k = _kamera;
    _kamera = null;
    notifyListeners();
    if (k == null) return;
    try {
      if (k.value.isStreamingImages) await k.stopImageStream();
    } on CameraException catch (_) {}
    await k.dispose();
  }

  /// Lanjut memproses frame setelah sidik diambil.
  void lanjut() => _jeda = false;

  /// Hentikan pemrosesan frame (kamera tetap tampil).
  void jeda() => _jeda = true;

  Future<void> _olahFrame(CameraImage frame) async {
    if (_sibuk || _jeda || _dibuang) return;
    _sibuk = true;
    try {
      final nv21 = frame.planes.length == 1
          ? nv21Rapat(frame.planes.first.bytes, frame.width, frame.height)
          : null;
      final input = nv21 == null ? null : keInputImage(frame, nv21, _rotasi);
      if (nv21 == null || input == null) {
        _setGalat(
          'Format kamera tidak didukung HP ini '
          '(${frame.planes.length} plane, ${frame.width}×${frame.height})',
        );
        _jeda = true;
        return;
      }

      final wajah = await _detektor.deteksi(input);
      if (_dibuang || _jeda) return;

      final gambarTegak = _rotasi % 180 == 0
          ? Size(frame.width.toDouble(), frame.height.toDouble())
          : Size(frame.height.toDouble(), frame.width.toDouble());
      final info = InfoWajah(
        wajah: wajah.length == 1 ? wajah.first : null,
        masalah: cekKualitas(
          wajah,
          gambarTegak,
          sudutMaksimalY: sudutMaksimalY,
        ),
        gambarTegak: gambarTegak,
      );
      if (!saatFrame(info) || !info.layak) return;

      _jeda = true;
      final jam = Stopwatch()..start();
      final f = info.wajah!;
      final kotak = f.boundingBox;
      final potong = await potongWajahDiIsolate(
        PermintaanPotong(
          nv21: Uint8List.fromList(nv21),
          lebar: frame.width,
          tinggi: frame.height,
          rotasi: _rotasi,
          kiri: kotak.left,
          atas: kotak.top,
          lebarKotak: kotak.width,
          tinggiKotak: kotak.height,
          mata1: _titik(f.landmarks[FaceLandmarkType.leftEye]),
          mata2: _titik(f.landmarks[FaceLandmarkType.rightEye]),
          ukuran: _embedder!.ukuranInput,
        ),
      );
      if (_dibuang) return;
      final embedding = _embedder!.embed(potong.input);
      jam.stop();
      saatSidik(
        SidikWajah(
          embedding: embedding,
          pratinjauJpg: potong.pratinjauJpg,
          durasiMs: jam.elapsedMilliseconds,
        ),
      );
    } catch (e, st) {
      debugPrint('Gagal memproses frame: $e\n$st');
      _jeda = false;
    } finally {
      _sibuk = false;
    }
  }

  (double, double)? _titik(FaceLandmark? l) =>
      l == null ? null : (l.position.x.toDouble(), l.position.y.toDouble());

  @override
  void dispose() {
    _dibuang = true;
    final k = _kamera;
    _kamera = null;
    if (k != null) {
      if (k.value.isStreamingImages) k.stopImageStream();
      k.dispose();
    }
    _detektor.tutup();
    _embedder?.tutup();
    super.dispose();
  }
}
