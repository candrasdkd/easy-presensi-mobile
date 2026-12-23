import 'dart:async' show unawaited;
import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import 'cahaya.dart';
import 'face_detector.dart';
import 'face_embedder.dart';
import 'image_proses.dart';
import 'pembatas_deteksi.dart';

/// Hasil deteksi satu frame, diberikan ke alur (daftar/cocokkan/absen).
class InfoWajah {
  const InfoWajah({
    this.wajah,
    this.masalah,
    this.cahaya,
    required this.gambarTegak,
  });

  final Face? wajah;
  final MasalahWajah? masalah;

  /// Cahaya di wajah; hanya diukur kalau posisinya sudah [layak].
  final NilaiCahaya? cahaya;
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

  /// Setiap frame kamera disalin dari Android ke Dart, dan itu yang paling
  /// membebani HP (bukan deteksinya). Deteksi + kedip cukup 15 frame/detik;
  /// lebih dari itu hanya membuang baterai.
  static const fpsKamera = 15;

  /// Selama tidak ada wajah, frame cukup diperiksa sekitar 5 kali per detik.
  static const jedaTanpaWajah = Duration(milliseconds: 200);

  final _detektor = DetektorWajah();
  final _pembatas = PembatasDeteksi(jeda: jedaTanpaWajah);
  FaceEmbedder? _embedder;
  CameraController? _kamera;
  int _rotasi = 0;

  bool _sibuk = false;
  bool _jeda = false;
  bool _tahan = false;
  bool _dibuang = false;

  /// Naik setiap kamera dimatikan, supaya [mulai] yang masih berjalan tahu
  /// kameranya tidak jadi dipakai.
  int _generasi = 0;
  Future<void>? _memulai;
  String? _galat;

  CameraController? get kamera => _kamera;
  bool get siap => _kamera?.value.isInitialized ?? false;
  String? get galat => _galat;

  /// Menyalakan kamera; tidak apa-apa kalau kamera sudah menyala. Kalau
  /// kamera sedang dinyalakan, tunggu itu dulu: proses lama yang dibatalkan
  /// [matikanKamera] tidak membuat panggilan ini ikut gagal.
  Future<void> mulai() async {
    final generasi = _generasi;
    while (_memulai != null) {
      await _memulai;
    }
    if (_dibuang || generasi != _generasi || _kamera != null) return;
    final proses = _memulai = _mulai();
    try {
      await proses;
    } finally {
      if (identical(_memulai, proses)) _memulai = null;
    }
  }

  Future<void> _mulai() async {
    if (_dibuang || _kamera != null) return;
    final generasi = _generasi;
    bool batal() => _dibuang || generasi != _generasi;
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
      CameraController buat({int? fps}) => CameraController(
        depan,
        ResolutionPreset.medium,
        enableAudio: false,
        fps: fps,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      var c = buat(fps: fpsKamera);
      try {
        await c.initialize();
      } on CameraException catch (e) {
        if (e.code == 'CameraAccessDenied') rethrow;
        // HP yang tidak mendukung fps itu: pakai bawaan kameranya.
        await c.dispose();
        c = buat();
        await c.initialize();
      }
      if (batal()) {
        await c.dispose();
        return;
      }
      _pembatas.ulang();
      // Dicatat sebelum stream dimulai, supaya dispose / matikanKamera yang
      // datang di tengah jalan ikut mematikannya (kalau tidak, kamera terus
      // menyala di belakang layar).
      _kamera = c;
      try {
        await c.startImageStream(_olahFrame);
      } on CameraException {
        if (batal()) return;
        rethrow;
      }
      if (batal()) return;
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
    _generasi++;
    final k = _kamera;
    _kamera = null;
    notifyListeners();
    if (k != null) await _tutup(k);
  }

  static Future<void> _tutup(CameraController k) async {
    try {
      if (k.value.isStreamingImages) await k.stopImageStream();
    } on CameraException catch (_) {}
    try {
      await k.dispose();
    } on CameraException catch (_) {}
  }

  /// Lanjut memproses frame setelah sidik diambil.
  void lanjut() => _jeda = false;

  /// Hentikan pemrosesan frame (kamera tetap tampil).
  void jeda() => _jeda = true;

  /// Selama true frame dilewati, apa pun yang dipanggil di [lanjut]. Untuk
  /// saat ada dialog di atas kamera: wajah pengurus tidak ikut discan, dan
  /// deteksi tidak berebut tenaga HP dengan dialognya.
  set tahan(bool v) => _tahan = v;

  Future<void> _olahFrame(CameraImage frame) async {
    if (_sibuk || _jeda || _tahan || _dibuang || !_pembatas.boleh) return;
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
      _pembatas.catat(adaWajah: wajah.isNotEmpty);
      if (_dibuang || _jeda || _tahan) return;

      final gambarTegak = _rotasi % 180 == 0
          ? Size(frame.width.toDouble(), frame.height.toDouble())
          : Size(frame.height.toDouble(), frame.width.toDouble());
      final masalah = cekKualitas(
        wajah,
        gambarTegak,
        sudutMaksimalY: sudutMaksimalY,
      );
      final info = InfoWajah(
        wajah: wajah.length == 1 ? wajah.first : null,
        masalah: masalah,
        cahaya: masalah != null
            ? null
            : ukurCahaya(
                lebar: gambarTegak.width.toInt(),
                tinggi: gambarTegak.height.toInt(),
                terang: terangNv21(nv21, frame.width, frame.height, _rotasi),
                kiri: wajah.first.boundingBox.left,
                atas: wajah.first.boundingBox.top,
                lebarKotak: wajah.first.boundingBox.width,
                tinggiKotak: wajah.first.boundingBox.height,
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
    if (k != null) unawaited(_tutup(k));
    _detektor.tutup();
    _embedder?.tutup();
    super.dispose();
  }
}
