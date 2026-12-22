import 'dart:isolate';
import 'dart:typed_data';

import 'baca_tabel.dart';

/// Baca file di isolate terpisah supaya layar tidak macet.
/// Harus fungsi top-level: closure di dalam method State ikut membawa
/// `this` (State) ke isolate, dan itu tidak bisa dikirim.
Future<HasilBacaImpor> bacaJamaahDiIsolate(String namaFile, Uint8List isi) =>
    Isolate.run(() => bacaJamaahDariTabel(bacaTabel(namaFile, isi)));

/// Satu jamaah hasil baca file impor.
class BarisJamaah {
  const BarisJamaah({
    required this.nomorBaris,
    required this.nama,
    this.namaPanggilan,
    this.jenisKelamin,
    this.kelompok,
    this.jenjang,
    this.noHp,
    this.kode,
    this.idSensus,
  });

  /// Nomor baris di file (1 = judul), untuk pesan ke pengguna.
  final int nomorBaris;
  final String nama;

  /// Null kalau kosong atau sama dengan [nama].
  final String? namaPanggilan;
  final String? jenisKelamin;
  final String? kelompok;
  final String? jenjang;
  final String? noHp;
  final String? kode;

  /// ID jamaah di aplikasi sensus (EasySabil), kalau kolomnya ada di file.
  final String? idSensus;
}

class BarisDilewati {
  const BarisDilewati(this.nomorBaris, this.alasan);
  final int nomorBaris;
  final String alasan;
}

class HasilBacaImpor {
  const HasilBacaImpor({
    required this.jamaah,
    required this.dilewati,
    required this.kolomDikenali,
  });

  final List<BarisJamaah> jamaah;
  final List<BarisDilewati> dilewati;

  /// Nama kolom di aplikasi → judul kolom di file.
  final Map<String, String> kolomDikenali;
}

class KolomNamaTidakAda implements Exception {
  const KolomNamaTidakAda(this.judul);
  final List<String> judul;
  @override
  String toString() =>
      'Kolom nama tidak ditemukan. Judul kolom di file: ${judul.join(', ')}';
}

const _alias = <String, List<String>>{
  'nama': ['nama', 'nama asli', 'nama lengkap', 'nama jamaah', 'name'],
  'namaPanggilan': ['nama panggilan', 'panggilan', 'alias', 'nickname'],
  'jenisKelamin': ['gender', 'jenis kelamin', 'jk', 'l p', 'kelamin', 'sex'],
  'kelompok': ['kelompok', 'kel', 'group', 'majelis'],
  'jenjang': ['jenjang', 'kategori', 'golongan', 'usia'],
  'noHp': [
    'no hp',
    'hp',
    'nomor hp',
    'no telp',
    'telepon',
    'telp',
    'wa',
    'whatsapp',
    'no wa',
    'handphone',
  ],
  'kode': ['kode', 'no anggota', 'nomor anggota', 'id anggota', 'nis', 'nij'],
  'idSensus': ['id sensus', 'idsensus', 'uuid', 'id jamaah'],
  'aktif': ['status keaktifan', 'keaktifan', 'status aktif', 'aktif'],
};

/// Label kolom untuk ditampilkan.
const labelKolom = <String, String>{
  'nama': 'Nama',
  'namaPanggilan': 'Nama panggilan',
  'jenisKelamin': 'Jenis kelamin',
  'kelompok': 'Kelompok',
  'jenjang': 'Jenjang',
  'noHp': 'No HP',
  'kode': 'Kode',
  'idSensus': 'ID Sensus',
  'aktif': 'Keaktifan',
};

/// "Non-Aktif", "Tidak aktif" → true. Kosong / "Aktif" → false.
bool _nonAktif(String? s) {
  if (s == null) return false;
  final t = s.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  return t.startsWith('non') || t.startsWith('tidak');
}

String _rapikanJudul(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// Nama untuk membandingkan: huruf kecil, spasi tunggal.
String kunciNama(String nama) =>
    nama.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

/// "Laki - Laki", "L", "Pria" → L; "Perempuan", "P", "Wanita" → P.
String? normalisasiJenisKelamin(String? s) {
  if (s == null) return null;
  final t = s.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  if (t.isEmpty) return null;
  if (const {'l', 'lakilaki', 'laki', 'pria', 'male', 'ikhwan'}.contains(t)) {
    return 'L';
  }
  if (const {'p', 'perempuan', 'wanita', 'female', 'akhwat'}.contains(t)) {
    return 'P';
  }
  return null;
}

/// Mengubah tabel (baris pertama = judul) menjadi daftar jamaah.
/// Baris kosong dilewati diam-diam; jamaah ganda di file (ID sensus sama,
/// atau nama sama kalau tidak ada ID) dan jamaah non-aktif dilewati dengan
/// alasan.
HasilBacaImpor bacaJamaahDariTabel(List<List<String>> tabel) {
  final idxJudul = tabel.indexWhere((b) => b.any((s) => s.trim().isNotEmpty));
  if (idxJudul < 0) {
    return const HasilBacaImpor(jamaah: [], dilewati: [], kolomDikenali: {});
  }
  final judul = tabel[idxJudul];
  final peta = <String, int>{};
  for (final e in _alias.entries) {
    for (var i = 0; i < judul.length; i++) {
      if (peta.containsValue(i)) continue;
      if (e.value.contains(_rapikanJudul(judul[i]))) {
        peta[e.key] = i;
        break;
      }
    }
  }
  if (!peta.containsKey('nama')) {
    throw KolomNamaTidakAda(judul.where((j) => j.isNotEmpty).toList());
  }

  String? ambil(List<String> b, String kolom) {
    final i = peta[kolom];
    if (i == null || i >= b.length) return null;
    final t = b[i].trim();
    return t.isEmpty ? null : t;
  }

  final jamaah = <BarisJamaah>[];
  final dilewati = <BarisDilewati>[];
  final sudah = <String>{};
  for (var r = idxJudul + 1; r < tabel.length; r++) {
    final b = tabel[r];
    if (b.every((s) => s.trim().isEmpty)) continue;
    final nomor = r + 1;
    final nama = ambil(b, 'nama')?.replaceAll(RegExp(r'\s+'), ' ');
    if (nama == null || nama.length < 2) {
      dilewati.add(BarisDilewati(nomor, 'Nama kosong'));
      continue;
    }
    if (_nonAktif(ambil(b, 'aktif'))) {
      dilewati.add(BarisDilewati(nomor, '$nama non-aktif di sensus'));
      continue;
    }
    final idSensus = ambil(b, 'idSensus');
    if (!sudah.add(idSensus ?? 'nama:${kunciNama(nama)}')) {
      dilewati.add(BarisDilewati(nomor, '$nama muncul dua kali di file'));
      continue;
    }
    final panggilan = ambil(
      b,
      'namaPanggilan',
    )?.replaceAll(RegExp(r'\s+'), ' ');
    jamaah.add(
      BarisJamaah(
        nomorBaris: nomor,
        nama: nama,
        namaPanggilan:
            panggilan == null || kunciNama(panggilan) == kunciNama(nama)
            ? null
            : panggilan,
        jenisKelamin: normalisasiJenisKelamin(ambil(b, 'jenisKelamin')),
        kelompok: ambil(b, 'kelompok'),
        jenjang: ambil(b, 'jenjang'),
        noHp: ambil(b, 'noHp'),
        kode: ambil(b, 'kode'),
        idSensus: idSensus,
      ),
    );
  }
  return HasilBacaImpor(
    jamaah: jamaah,
    dilewati: dilewati,
    kolomDikenali: {for (final e in peta.entries) e.key: judul[e.value]},
  );
}
