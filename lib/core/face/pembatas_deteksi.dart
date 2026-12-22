/// Mengatur seberapa sering frame kamera diperiksa.
///
/// Deteksi wajah di setiap frame berat untuk HP. Selama tidak ada wajah di
/// depan kamera, cukup periksa sekali tiap [jeda]; begitu ada wajah, setiap
/// frame diperiksa lagi supaya kedip dan posisi wajah tetap terbaca.
class PembatasDeteksi {
  PembatasDeteksi({required this.jeda, Duration Function()? waktu})
    : _waktu = waktu ?? (Stopwatch()..start()).elapsedFunction;

  final Duration jeda;
  final Duration Function() _waktu;
  Duration? _berikutnya;

  /// Apakah frame sekarang perlu diperiksa.
  bool get boleh {
    final b = _berikutnya;
    return b == null || _waktu() >= b;
  }

  /// Catat hasil pemeriksaan frame terakhir.
  void catat({required bool adaWajah}) =>
      _berikutnya = adaWajah ? null : _waktu() + jeda;

  /// Periksa frame berikutnya tanpa menunggu (mis. kamera baru menyala).
  void ulang() => _berikutnya = null;
}

extension on Stopwatch {
  Duration Function() get elapsedFunction =>
      () => elapsed;
}
