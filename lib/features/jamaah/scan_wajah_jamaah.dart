import 'package:flutter/material.dart';

import '../../core/db/app_database.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/face/face_embedder.dart';
import '../../core/face/face_matcher.dart';
import '../../core/face/face_scan_controller.dart';
import '../wajah/daftar_wajah_page.dart';

Future<double> ambangDariPengaturan(AppDatabase db) => db.ambangSkor();

/// Membuka kamera pendaftaran untuk [nama], lalu mengecek apakah wajahnya
/// sudah terdaftar atas nama jamaah lain. Null = batal.
Future<List<SidikWajah>?> scanWajahJamaah(
  BuildContext context,
  AppDatabase db, {
  required String nama,
  String? idJamaah,
}) async {
  final wajibKedip = await db.wajibKedip();
  if (!context.mounted) return null;
  final hasil = await Navigator.of(context).push<List<SidikWajah>>(
    MaterialPageRoute(
      builder: (_) => DaftarWajahPage(nama: nama, wajibKedip: wajibKedip),
    ),
  );
  if (hasil == null || hasil.isEmpty || !context.mounted) return null;

  final sampel = await db.semuaSampelWajah(
    versiModel: FaceEmbedder.versiModel,
    kecualiJamaah: idJamaah,
  );
  final ambang = await ambangDariPengaturan(db);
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
  final skor = mirip.skor;
  final tetap = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded),
      title: const Text('Wajah mirip jamaah lain'),
      content: Text(
        'Wajah ini mirip dengan ${lain?.nama ?? 'jamaah lain'} '
        '(kemiripan ${skor.toStringAsFixed(2)}).\n\n'
        'Kalau ini orang yang sama, batalkan supaya tidak terdaftar dua '
        'kali. Kalau memang beda orang (mis. saudara kembar), absensi '
        'keduanya bisa tertukar.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Tetap pakai'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Batalkan'),
        ),
      ],
    ),
  );
  return tetap == true ? hasil : null;
}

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
