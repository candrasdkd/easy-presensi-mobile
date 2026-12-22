/// Deteksi kedip sederhana dari peluang mata terbuka (ML Kit classification).
///
/// Urutan yang harus terjadi: mata terbuka → mata tertutup → mata terbuka lagi,
/// dalam batas waktu [batasWaktu]. Foto yang diangkat di depan kamera tidak
/// bisa berkedip, jadi tidak akan lulus.
enum TahapKedip {
  tungguTerbuka,
  tungguTertutup,
  tungguTerbukaLagi,
  lulus,
  gagal,
}

class DetektorKedip {
  DetektorKedip({
    this.ambangTerbuka = 0.7,
    this.ambangTertutup = 0.3,
    this.batasWaktu = const Duration(seconds: 8),
  });

  final double ambangTerbuka;
  final double ambangTertutup;
  final Duration batasWaktu;

  TahapKedip _tahap = TahapKedip.tungguTerbuka;
  DateTime? _mulai;

  TahapKedip get tahap => _tahap;
  bool get lulus => _tahap == TahapKedip.lulus;

  void reset() {
    _tahap = TahapKedip.tungguTerbuka;
    _mulai = null;
  }

  /// Masukkan peluang mata kiri & kanan dari satu frame.
  /// [waktu] boleh diisi untuk test; default jam sekarang.
  TahapKedip proses(double? kiri, double? kanan, {DateTime? waktu}) {
    if (_tahap == TahapKedip.lulus || _tahap == TahapKedip.gagal) {
      return _tahap;
    }
    final sekarang = waktu ?? DateTime.now();
    _mulai ??= sekarang;
    if (sekarang.difference(_mulai!) > batasWaktu) {
      return _tahap = TahapKedip.gagal;
    }
    if (kiri == null || kanan == null) return _tahap;

    final terbuka = kiri >= ambangTerbuka && kanan >= ambangTerbuka;
    final tertutup = kiri <= ambangTertutup && kanan <= ambangTertutup;

    switch (_tahap) {
      case TahapKedip.tungguTerbuka:
        if (terbuka) _tahap = TahapKedip.tungguTertutup;
      case TahapKedip.tungguTertutup:
        if (tertutup) _tahap = TahapKedip.tungguTerbukaLagi;
      case TahapKedip.tungguTerbukaLagi:
        if (terbuka) _tahap = TahapKedip.lulus;
      case TahapKedip.lulus:
      case TahapKedip.gagal:
        break;
    }
    return _tahap;
  }
}
