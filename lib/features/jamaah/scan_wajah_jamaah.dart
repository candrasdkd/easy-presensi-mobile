import 'package:flutter/material.dart';

import '../../core/db/app_database.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/face/face_embedder.dart';
import '../../core/face/face_matcher.dart';
import '../../core/face/face_scan_controller.dart';
import '../wajah/daftar_wajah_page.dart';

/// Di bawah ini, wajah yang ditambahkan kemungkinan bukan orang yang sama
/// dengan sampel lamanya. Jauh di bawah ambang absen, karena beda cahaya
/// saja sudah menurunkan skor.
const batasOrangSama = 0.5;

Future<double> ambangDariPengaturan(AppDatabase db) => db.ambangSkor();

/// Membuka kamera pendaftaran untuk [nama], lalu mengecek apakah wajahnya
/// sudah terdaftar atas nama jamaah lain. Null = batal.
///
/// [tambah]: wajahnya akan ditambahkan ke sampel lama [idJamaah], jadi dicek
/// juga apakah memang orang yang sama.
Future<List<SidikWajah>?> scanWajahJamaah(
  BuildContext context,
  AppDatabase db, {
  required String nama,
  String? idJamaah,
  bool tambah = false,
}) async {
  final wajibKedip = await db.wajibKedip();
  if (!context.mounted) return null;
  final hasil = await Navigator.of(context).push<List<SidikWajah>>(
    MaterialPageRoute(
      builder: (_) => DaftarWajahPage(nama: nama, wajibKedip: wajibKedip),
    ),
  );
  if (hasil == null || hasil.isEmpty || !context.mounted) return null;

  final semua = await db.semuaSampelWajah(versiModel: FaceEmbedder.versiModel);
  final sampel = semua.where((s) => s.idJamaah != idJamaah).toList();
  final ambang = await ambangDariPengaturan(db);
  if (tambah) {
    final sendiri = semua.where((s) => s.idJamaah == idJamaah);
    final skor = kemiripanTertinggi(
      [for (final s in hasil) s.embedding],
      [for (final s in sendiri) s.embedding],
    );
    if (skor != null && skor < batasOrangSama) {
      if (!context.mounted) return null;
      final benar = await _tanya(
        context,
        judul: 'Pastikan ini $nama',
        isi:
            'Wajah barusan kurang mirip dengan wajah $nama yang sudah '
            'tersimpan (kemiripan ${skor.toStringAsFixed(2)}).\n\n'
            'Kalau yang discan orang lain, dia akan tercatat hadir sebagai '
            '$nama.',
        lanjut: 'Ya, ini orangnya',
      );
      if (!benar) return null;
    }
  }
  SkorJamaah? mirip;
  for (final s in hasil) {
    final t = FaceMatcher(ambang: ambang).cocokkan(s.embedding, sampel).terbaik;
    if (t != null &&
        t.skor >= ambang &&
        (mirip == null || t.skor > mirip.skor)) {
      mirip = t;
    }
  }
  if (mirip == null) return hasil;

  final lain = await db.ambilJamaah(mirip.idJamaah);
  if (!context.mounted) return null;
  final tetap = await _tanya(
    context,
    judul: 'Wajah mirip jamaah lain',
    isi:
        'Wajah ini mirip dengan ${lain?.nama ?? 'jamaah lain'} '
        '(kemiripan ${mirip.skor.toStringAsFixed(2)}).\n\n'
        'Kalau ini orang yang sama, batalkan supaya tidak terdaftar dua '
        'kali. Kalau memang beda orang (mis. saudara kembar), absensi '
        'keduanya bisa tertukar.',
    lanjut: 'Tetap pakai',
  );
  return tetap ? hasil : null;
}

/// Peringatan dengan pilihan aman ("Batalkan") sebagai tombol utama.
Future<bool> _tanya(
  BuildContext context, {
  required String judul,
  required String isi,
  required String lanjut,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(lanjut),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    ) ??
    false;

/// Scan cepat dari daftar: minta konfirmasi persetujuan (kalau belum),
/// scan, lalu langsung simpan. True = wajah tersimpan.
Future<bool> scanCepatJamaah(
  BuildContext context,
  AppDatabase db,
  JamaahRow j,
) async {
  if (!j.setujuBiometrik) {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.verified_user_outlined),
        title: Text('Persetujuan ${j.nama}'),
        content: const Text(
          'Sampaikan ke jamaah: wajahnya akan diubah menjadi kode angka '
          'untuk absensi. Foto tidak disimpan, dan datanya bisa dihapus '
          'kapan saja atas permintaannya.\n\nApakah jamaah setuju?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Setuju, mulai scan'),
          ),
        ],
      ),
    );
    if (setuju != true || !context.mounted) return false;
  }
  final sidik = await scanWajahJamaah(
    context,
    db,
    nama: j.nama,
    idJamaah: j.id,
  );
  if (sidik == null) return false;
  await db.aturPersetujuan(j.id, true);
  await db.gantiWajah(j.id, [
    for (final s in sidik) s.embedding,
  ], versiModel: FaceEmbedder.versiModel);
  return true;
}
