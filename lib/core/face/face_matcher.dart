import 'dart:math' as math;
import 'dart:typed_data';

/// Satu sidik wajah tersimpan milik seorang jamaah.
class SampelWajah {
  const SampelWajah({required this.idJamaah, required this.embedding});
  final String idJamaah;
  final Float32List embedding;
}

enum StatusCocok {
  /// Skor ≥ ambang dan unggul jelas dari kandidat kedua.
  hadir,

  /// Skor ≥ ambang tapi kandidat kedua terlalu dekat: minta scan ulang.
  ragu,

  /// Skor di bawah ambang.
  tidakDikenali,
}

class SkorJamaah {
  const SkorJamaah(this.idJamaah, this.skor);
  final String idJamaah;
  final double skor;

  @override
  String toString() => '$idJamaah=${skor.toStringAsFixed(3)}';
}

class HasilCocok {
  const HasilCocok({required this.status, required this.peringkat});
  final StatusCocok status;

  /// Semua jamaah, skor tertinggi lebih dulu.
  final List<SkorJamaah> peringkat;

  SkorJamaah? get terbaik => peringkat.isEmpty ? null : peringkat.first;
  SkorJamaah? get kedua => peringkat.length < 2 ? null : peringkat[1];
}

/// Mengubah vektor menjadi panjang 1 (L2), supaya cosine = dot product.
Float32List normalisasiL2(List<double> v) {
  var jumlah = 0.0;
  for (final x in v) {
    jumlah += x * x;
  }
  final panjang = math.sqrt(jumlah);
  final hasil = Float32List(v.length);
  if (panjang == 0) return hasil;
  for (var i = 0; i < v.length; i++) {
    hasil[i] = v[i] / panjang;
  }
  return hasil;
}

double cosineSimilarity(List<double> a, List<double> b) {
  if (a.length != b.length) {
    throw ArgumentError(
      'Panjang sidik wajah berbeda: ${a.length} vs ${b.length}',
    );
  }
  var dot = 0.0, na = 0.0, nb = 0.0;
  for (var i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    na += a[i] * a[i];
    nb += b[i] * b[i];
  }
  if (na == 0 || nb == 0) return 0;
  return dot / (math.sqrt(na) * math.sqrt(nb));
}

/// Kemiripan tertinggi antara salah satu [a] dan salah satu [b], atau null
/// kalau salah satunya kosong.
double? kemiripanTertinggi(Iterable<Float32List> a, Iterable<Float32List> b) {
  double? tertinggi;
  for (final x in a) {
    for (final y in b) {
      final s = cosineSimilarity(x, y);
      if (tertinggi == null || s > tertinggi) tertinggi = s;
    }
  }
  return tertinggi;
}

/// Aturan keputusan (rancangan, bagian "Alur scan wajah"):
/// skor jamaah = skor tertinggi dari semua sampelnya; hadir kalau
/// skor ≥ [ambang] DAN selisih dengan jamaah kedua ≥ [selisihMinimal].
class FaceMatcher {
  const FaceMatcher({this.ambang = 0.75, this.selisihMinimal = 0.10});

  final double ambang;
  final double selisihMinimal;

  HasilCocok cocokkan(List<double> kueri, Iterable<SampelWajah> sampel) {
    final terbaikPerJamaah = <String, double>{};
    for (final s in sampel) {
      final skor = cosineSimilarity(kueri, s.embedding);
      final lama = terbaikPerJamaah[s.idJamaah];
      if (lama == null || skor > lama) terbaikPerJamaah[s.idJamaah] = skor;
    }

    final peringkat = [
      for (final e in terbaikPerJamaah.entries) SkorJamaah(e.key, e.value),
    ]..sort((a, b) => b.skor.compareTo(a.skor));

    final status = _putuskan(peringkat);
    return HasilCocok(status: status, peringkat: peringkat);
  }

  StatusCocok _putuskan(List<SkorJamaah> peringkat) {
    if (peringkat.isEmpty || peringkat.first.skor < ambang) {
      return StatusCocok.tidakDikenali;
    }
    if (peringkat.length > 1 &&
        peringkat.first.skor - peringkat[1].skor < selisihMinimal) {
      return StatusCocok.ragu;
    }
    return StatusCocok.hadir;
  }
}

/// Penjelasan angka untuk hasil yang gagal, supaya pengurus tahu nyaris lolos
/// atau jauh. Tanpa nama, karena layarnya terlihat semua orang.
/// Null kalau tidak ada yang bisa dijelaskan.
String? rincianSkor(HasilCocok h, FaceMatcher m) {
  // Dipotong, bukan dibulatkan: 0,748 tidak boleh tampil "0.75 · perlu 0.75".
  String angka(double s) =>
      ((s * 100 + 1e-6).floorToDouble() / 100).toStringAsFixed(2);
  final t = h.terbaik;
  if (t == null) return null;
  return switch (h.status) {
    StatusCocok.hadir => null,
    StatusCocok.tidakDikenali =>
      'Kemiripan ${angka(t.skor)} · perlu ${angka(m.ambang)}',
    StatusCocok.ragu =>
      h.kedua == null
          ? 'Kemiripan ${angka(t.skor)}'
          : 'Kemiripan ${angka(t.skor)} · orang kedua ${angka(h.kedua!.skor)}',
  };
}

/// Apakah hasil [h] cukup meyakinkan untuk dijadikan sampel otomatis:
/// jauh di atas ambang DAN jauh unggul dari jamaah kedua. Sengaja ketat,
/// supaya aplikasi tidak pernah "belajar" dari orang yang salah.
bool layakDipelajari(
  HasilCocok h,
  FaceMatcher m, {
  double tambahanAmbang = 0.07,
  double tambahanSelisih = 0.05,
}) {
  final t = h.terbaik;
  if (h.status != StatusCocok.hadir || t == null) return false;
  if (t.skor < m.ambang + tambahanAmbang) return false;
  final k = h.kedua;
  return k == null || t.skor - k.skor >= m.selisihMinimal + tambahanSelisih;
}

/// Menggabungkan hasil beberapa frame berturut-turut dari orang yang sama.
///
/// Satu frame bisa buram atau terkena kedip; dengan beberapa frame,
/// diambil frame terbaik. Kalau frame pertama sudah sangat yakin, langsung
/// diputuskan supaya tetap cepat.
class GabungFrame {
  GabungFrame(this.matcher, {this.maksFrame = 3, this.yakinLangsung = 0.05});

  final FaceMatcher matcher;
  final int maksFrame;

  /// Skor ≥ ambang + ini di satu frame → langsung diputuskan.
  final double yakinLangsung;

  final _frame = <(HasilCocok, Float32List)>[];

  int get jumlahFrame => _frame.length;
  bool get sedangMengumpulkan => _frame.isNotEmpty;

  void reset() => _frame.clear();

  /// Tambah satu frame. Mengembalikan keputusan akhir (hasil + sidik frame
  /// yang dipakai), atau null kalau masih butuh frame lagi.
  (HasilCocok, Float32List)? tambah(
    Float32List sidik,
    Iterable<SampelWajah> sampel,
  ) {
    final h = matcher.cocokkan(sidik, sampel);
    _frame.add((h, sidik));
    final t = h.terbaik;
    if (h.status == StatusCocok.hadir &&
        t != null &&
        t.skor >= matcher.ambang + yakinLangsung) {
      return _selesai((h, sidik));
    }
    if (_frame.length < maksFrame) return null;
    return _selesai(_putuskan());
  }

  (HasilCocok, Float32List) _putuskan() {
    final hadir = _frame
        .where((f) => f.$1.status == StatusCocok.hadir)
        .toList();
    if (hadir.isNotEmpty) {
      hadir.sort((a, b) => b.$1.terbaik!.skor.compareTo(a.$1.terbaik!.skor));
      final orang = {for (final f in hadir) f.$1.terbaik!.idJamaah};
      if (orang.length == 1) return hadir.first;
      // Frame berbeda menunjuk orang berbeda: jangan menebak.
      return (
        HasilCocok(
          status: StatusCocok.ragu,
          peringkat: hadir.first.$1.peringkat,
        ),
        hadir.first.$2,
      );
    }
    final urut = [..._frame]
      ..sort(
        (a, b) => (b.$1.terbaik?.skor ?? 0).compareTo(a.$1.terbaik?.skor ?? 0),
      );
    return urut.first;
  }

  (HasilCocok, Float32List) _selesai((HasilCocok, Float32List) hasil) {
    _frame.clear();
    return hasil;
  }
}

/// Simpan/baca sidik wajah sebagai BLOB float32 (192 angka = 768 byte).
Uint8List embeddingKeBytes(Float32List e) =>
    Uint8List.view(Float32List.fromList(e).buffer);

Float32List bytesKeEmbedding(Uint8List b) =>
    Float32List.view(Uint8List.fromList(b).buffer);
