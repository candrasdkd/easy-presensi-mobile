import 'dart:typed_data';

/// Cahaya yang membuat wajah susah dikenali.
enum MasalahCahaya { membelakangi, gelap, silau, samping }

String pesanCahaya(MasalahCahaya m) => switch (m) {
  MasalahCahaya.membelakangi => 'Jangan membelakangi cahaya',
  MasalahCahaya.gelap => 'Terlalu gelap, cari tempat lebih terang',
  MasalahCahaya.silau => 'Terlalu silau, menjauh dari lampu',
  MasalahCahaya.samping => 'Hadapkan wajah ke arah cahaya',
};

/// Terang satu piksel (0–255) di gambar yang sudah tegak.
typedef BacaTerang = int Function(int x, int y);

/// Terang wajah dan sekitarnya di satu frame.
///
/// Angka batasnya sengaja longgar: kulit gelap di cahaya bagus juga terbaca
/// rendah, jadi yang ditandai hanya cahaya yang jelas buruk. Hasilnya cuma
/// dipakai untuk memberi saran, tidak pernah menolak absen.
///
/// Sama dengan `src/lib/wajah/cahaya.ts` di versi web; ubah keduanya.
class NilaiCahaya {
  const NilaiCahaya({
    required this.wajah,
    required this.latar,
    required this.kiri,
    required this.kanan,
    required this.bagianSilau,
  });

  /// Rata-rata terang bagian tengah wajah (0–255).
  final double wajah;

  /// Rata-rata di luar wajah, setinggi dagu ke atas. Null = tidak terlihat.
  final double? latar;

  /// Rata-rata separuh kiri & kanan wajah.
  final double kiri, kanan;

  /// Bagian wajah yang putih rata (0–1).
  final double bagianSilau;

  MasalahCahaya? get masalah {
    final l = latar;
    if (l != null && wajah < 90 && l - wajah >= 70) {
      return MasalahCahaya.membelakangi;
    }
    if (wajah < 50) return MasalahCahaya.gelap;
    if (bagianSilau >= 0.3) return MasalahCahaya.silau;
    final (redup, terang) = kiri < kanan ? (kiri, kanan) : (kanan, kiri);
    if (terang - redup >= 40 && redup < terang * 0.45) {
      return MasalahCahaya.samping;
    }
    return null;
  }

  @override
  String toString() =>
      'wajah ${wajah.round()} · latar ${latar?.round() ?? '-'} · '
      'kiri ${kiri.round()} / kanan ${kanan.round()}';
}

/// Ukur cahaya dari kotak wajah di gambar tegak [lebar] × [tinggi].
/// Null kalau kotaknya di luar gambar.
NilaiCahaya? ukurCahaya({
  required int lebar,
  required int tinggi,
  required BacaTerang terang,
  required double kiri,
  required double atas,
  required double lebarKotak,
  required double tinggiKotak,
}) {
  const langkahWajah = 4, langkahLatar = 8;

  // Bagian tengah kotak saja, supaya rambut & latar tidak ikut terhitung.
  final tengah = kiri + lebarKotak / 2;
  final x0 = (kiri + lebarKotak * 0.2).ceil().clamp(0, lebar);
  final x1 = (kiri + lebarKotak * 0.8).floor().clamp(0, lebar);
  final y0 = (atas + tinggiKotak * 0.2).ceil().clamp(0, tinggi);
  final y1 = (atas + tinggiKotak * 0.85).floor().clamp(0, tinggi);
  var jumlahKiri = 0, nKiri = 0, jumlahKanan = 0, nKanan = 0, silau = 0;
  for (var y = y0; y < y1; y += langkahWajah) {
    for (var x = x0; x < x1; x += langkahWajah) {
      final t = terang(x, y);
      if (t >= 250) silau++;
      if (x < tengah) {
        jumlahKiri += t;
        nKiri++;
      } else {
        jumlahKanan += t;
        nKanan++;
      }
    }
  }
  if (nKiri == 0 || nKanan == 0) return null;

  // Latar: di luar kotak yang dilebarkan (rambut/kerudung), dari atas gambar
  // sampai dagu. Di bawah dagu isinya baju, bukan cahaya ruangan.
  final kiriLuar = kiri - lebarKotak * 0.25;
  final kananLuar = kiri + lebarKotak * 1.25;
  final atasLuar = atas - tinggiKotak * 0.35;
  final dagu = (atas + tinggiKotak).clamp(0, tinggi);
  var jumlahLatar = 0, nLatar = 0;
  for (var y = 0; y < dagu; y += langkahLatar) {
    for (var x = 0; x < lebar; x += langkahLatar) {
      if (y >= atasLuar && x >= kiriLuar && x <= kananLuar) continue;
      jumlahLatar += terang(x, y);
      nLatar++;
    }
  }

  final n = nKiri + nKanan;
  return NilaiCahaya(
    wajah: (jumlahKiri + jumlahKanan) / n,
    latar: nLatar < 50 ? null : jumlahLatar / nLatar,
    kiri: jumlahKiri / nKiri,
    kanan: jumlahKanan / nKanan,
    bagianSilau: silau / n,
  );
}

/// Membaca terang dari bidang Y frame NV21 [lebar] × [tinggi], memakai
/// koordinat gambar yang sudah diputar tegak [rotasi]° searah jarum jam.
BacaTerang terangNv21(Uint8List nv21, int lebar, int tinggi, int rotasi) =>
    switch (rotasi % 360) {
      90 => (x, y) => nv21[(tinggi - 1 - x) * lebar + y],
      180 => (x, y) => nv21[(tinggi - 1 - y) * lebar + (lebar - 1 - x)],
      270 => (x, y) => nv21[x * lebar + (lebar - 1 - y)],
      _ => (x, y) => nv21[y * lebar + x],
    };

/// Menahan pendaftaran selama cahayanya buruk, tapi paling lama [batas]:
/// di tempat yang memang gelap jamaah tetap harus bisa didaftarkan.
class PenjagaCahaya {
  PenjagaCahaya({this.batas = const Duration(seconds: 6)});

  final Duration batas;
  DateTime? _sejak;
  MasalahCahaya? _dilewati;

  /// Masalah yang akhirnya dibiarkan karena tidak kunjung membaik.
  MasalahCahaya? get dilewati => _dilewati;

  void reset() {
    _sejak = null;
    _dilewati = null;
  }

  /// Masalah yang harus dibetulkan dulu, atau null kalau boleh lanjut.
  MasalahCahaya? periksa(MasalahCahaya? m, {DateTime? waktu}) {
    if (_dilewati != null) return null;
    if (m == null) {
      _sejak = null;
      return null;
    }
    final kini = waktu ?? DateTime.now();
    if (kini.difference(_sejak ??= kini) < batas) return m;
    _dilewati = m;
    return null;
  }
}
