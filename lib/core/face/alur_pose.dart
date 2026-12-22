/// Langkah pengambilan sampel saat pendaftaran wajah.
enum Pose { lurus, kiri, kanan, atas, bawah }

extension InfoPose on Pose {
  String get label => switch (this) {
    Pose.lurus => 'Lurus',
    Pose.kiri => 'Kiri',
    Pose.kanan => 'Kanan',
    Pose.atas => 'Atas',
    Pose.bawah => 'Bawah',
  };

  String get arahan => switch (this) {
    Pose.lurus => 'Lihat lurus ke kamera',
    Pose.kiri => 'Toleh perlahan ke kiri',
    Pose.kanan => 'Sekarang toleh ke kanan',
    Pose.atas => 'Dongakkan kepala sedikit',
    Pose.bawah => 'Sekarang tunduk sedikit',
  };
}

class PenilaianPose {
  const PenilaianPose({
    required this.ambil,
    required this.cocok,
    required this.arahan,
  });

  /// Pose sudah ditahan cukup lama: ambil sampel dari frame ini.
  final bool ambil;

  /// Pose sesuai di frame ini (bingkai boleh hijau).
  final bool cocok;
  final String arahan;
}

/// Menilai pose kepala per frame dan memutuskan kapan sampel diambil.
///
/// Tanda sudut toleh (yaw) dari ML Kit bergantung pada kamera, jadi arah
/// tidak ditebak: langkah "kiri" menerima toleh ke sisi mana pun dan
/// mengingat tandanya; langkah "kanan" wajib ke sisi sebaliknya.
/// Begitu juga dongak (pitch): "atas" menerima sisi mana pun, "bawah" wajib
/// sisi sebaliknya. Sampel atas/bawah membuat jamaah yang sedikit mendongak
/// atau menunduk saat absen tetap dikenali.
class AlurPose {
  AlurPose({
    this.urutan = const [
      Pose.lurus,
      Pose.kiri,
      Pose.kanan,
      Pose.atas,
      Pose.bawah,
    ],
    this.batasLurus = 8,
    this.batasLurusPitch = 10,
    this.tolehMinimal = 15,
    this.tolehMaksimal = 40,
    this.dongakMinimal = 10,
    this.dongakMaksimal = 30,
    this.frameStabil = 3,
  });

  final List<Pose> urutan;
  final double batasLurus;
  final double batasLurusPitch;
  final double tolehMinimal;
  final double tolehMaksimal;
  final double dongakMinimal;
  final double dongakMaksimal;

  /// Pose harus bertahan sekian frame berturut-turut sebelum diambil.
  final int frameStabil;

  int _langkah = 0;
  int _stabil = 0;
  double? _tandaSisiPertama;
  double? _tandaDongakPertama;

  int get langkah => _langkah;
  bool get selesai => _langkah >= urutan.length;
  Pose? get poseSekarang => selesai ? null : urutan[_langkah];
  double get progres => _langkah / urutan.length;

  /// Batas toleh yang dipakai cek kualitas untuk langkah sekarang.
  double get sudutMaksimalY =>
      poseSekarang == Pose.lurus ? 15 : tolehMaksimal + 5;

  void ulangiStabil() => _stabil = 0;

  /// [yaw] = toleh kiri/kanan, [pitch] = dongak/tunduk (derajat, ML Kit).
  PenilaianPose nilai(
    double yaw, {
    double pitch = 0,
    required bool mataTerbuka,
  }) {
    final pose = poseSekarang;
    if (pose == null) {
      return const PenilaianPose(ambil: false, cocok: true, arahan: 'Selesai');
    }
    final besar = yaw.abs();
    final tanda = yaw.sign;

    var cocok = false;
    var arahan = pose.arahan;
    final besarP = pitch.abs();
    final tandaP = pitch.sign;
    switch (pose) {
      case Pose.lurus:
        cocok = besar < batasLurus && besarP < batasLurusPitch;
        if (besar < batasLurus && besarP >= batasLurusPitch) {
          arahan = 'Tegakkan kepala, lihat lurus';
        }
      case Pose.kiri:
        cocok = besar >= tolehMinimal && besar <= tolehMaksimal;
        if (besar > tolehMaksimal) arahan = 'Sedikit saja, jangan terlalu jauh';
      case Pose.kanan:
        final sisiLain =
            _tandaSisiPertama == null || tanda == -_tandaSisiPertama!;
        cocok = sisiLain && besar >= tolehMinimal && besar <= tolehMaksimal;
        if (sisiLain && besar > tolehMaksimal) {
          arahan = 'Sedikit saja, jangan terlalu jauh';
        }
      case Pose.atas:
      case Pose.bawah:
        final sisiLain =
            pose == Pose.atas ||
            _tandaDongakPertama == null ||
            tandaP == -_tandaDongakPertama!;
        final lurusSamping = besar < tolehMinimal;
        cocok =
            sisiLain &&
            lurusSamping &&
            besarP >= dongakMinimal &&
            besarP <= dongakMaksimal;
        if (!lurusSamping) {
          arahan = 'Hadap ke depan, jangan menoleh';
        } else if (sisiLain && besarP > dongakMaksimal) {
          arahan = 'Sedikit saja, jangan terlalu jauh';
        }
    }

    if (cocok && !mataTerbuka) {
      cocok = false;
      arahan = 'Buka mata';
    }
    if (!cocok) {
      _stabil = 0;
      return PenilaianPose(ambil: false, cocok: false, arahan: arahan);
    }

    _stabil++;
    if (_stabil < frameStabil) {
      return const PenilaianPose(ambil: false, cocok: true, arahan: 'Tahan…');
    }
    _stabil = 0;
    if (pose == Pose.kiri) _tandaSisiPertama = tanda;
    if (pose == Pose.atas) _tandaDongakPertama = tandaP;
    return const PenilaianPose(ambil: true, cocok: true, arahan: 'Tahan…');
  }

  /// Dipanggil setelah sampel langkah sekarang berhasil disimpan.
  void maju() {
    if (!selesai) _langkah++;
    _stabil = 0;
  }

  void ulang() {
    _langkah = 0;
    _stabil = 0;
    _tandaSisiPertama = null;
    _tandaDongakPertama = null;
  }
}
