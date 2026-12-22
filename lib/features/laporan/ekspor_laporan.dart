import 'dart:typed_data';

import '../../core/db/jamaah_db.dart';
import '../../core/db/laporan_db.dart';
import '../../core/ekspor/tulis_xlsx.dart';
import '../../core/format.dart';
import '../../core/impor/pilih_berkas.dart';
import '../../core/ui/komponen.dart';

const mimeXlsx =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

String namaFileLaporan(RekapBulan r) =>
    'Laporan_Absensi_${r.tahun}-${r.bulan.toString().padLeft(2, '0')}.xlsx';

/// Tiga lembar: rekap per jamaah (H per tanggal), per pertemuan, dan
/// detail setiap absen.
Uint8List buatXlsxLaporan(RekapBulan r) {
  final tanggal = r.tanggal;
  final jamaah = [...r.jamaah]
    ..sort((a, b) => a.jamaah.kunciUrut.compareTo(b.jamaah.kunciUrut));
  final total = r.jamaah.length;

  String pendek(String t) {
    final d = DateTime.parse(t);
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
  }

  double persen(int a, int b) =>
      b == 0 ? 0 : double.parse((a * 100 / b).toStringAsFixed(1));

  final rekap = LembarXlsx(
    'Rekap ${formatBulan(r.tahun, r.bulan)}',
    [
      [
        'No',
        'Nama Panggilan',
        'Nama Asli',
        'Kelompok',
        'Jenjang',
        'Gender',
        for (final t in tanggal) pendek(t),
        'Hadir',
        'Pertemuan',
        '% Kehadiran',
        'ID Sensus',
      ],
      for (var i = 0; i < jamaah.length; i++)
        [
          i + 1,
          jamaah[i].jamaah.namaTampil,
          jamaah[i].jamaah.nama,
          jamaah[i].jamaah.kelompok,
          jamaah[i].jamaah.jenjang,
          jamaah[i].jamaah.jenisKelamin,
          for (final t in tanggal) jamaah[i].hadir.containsKey(t) ? 'H' : '-',
          jamaah[i].jumlah,
          tanggal.length,
          persen(jamaah[i].jumlah, tanggal.length),
          jamaah[i].jamaah.idSensus,
        ],
    ],
    lebarKolom: {
      0: 5,
      1: 24,
      2: 32,
      3: 14,
      4: 12,
      5: 8,
      for (var i = 0; i < tanggal.length; i++) 6 + i: 7,
      6 + tanggal.length: 8,
      7 + tanggal.length: 11,
      8 + tanggal.length: 13,
      9 + tanggal.length: 38,
    },
  );

  final pertemuan = LembarXlsx(
    'Per Pertemuan',
    [
      ['Tanggal', 'Hadir', 'Scan Wajah', 'Manual', 'Total Jamaah', '% Hadir'],
      for (final p in r.pertemuan)
        [
          formatTanggalTeks(p.tanggal),
          p.hadir,
          p.wajah,
          p.manual,
          total,
          persen(p.hadir, total),
        ],
      [
        'Rata-rata',
        double.parse(r.rataHadir.toStringAsFixed(1)),
        null,
        null,
        total,
        persen(r.totalHadir, total * r.pertemuan.length),
      ],
    ],
    lebarKolom: const {0: 24, 1: 8, 2: 12, 3: 9, 4: 13, 5: 10},
  );

  final detail = [
    for (final b in jamaah)
      for (final a in b.hadir.values) (b.jamaah, a),
  ]..sort((x, y) => x.$2.jamMasuk.compareTo(y.$2.jamMasuk));
  final rincian = LembarXlsx(
    'Detail Absen',
    [
      ['Tanggal', 'Jam', 'Nama Panggilan', 'Nama Asli', 'Cara', 'Skor Wajah'],
      for (final (j, a) in detail)
        [
          formatTanggalTeks(a.tanggal),
          formatJam(a.jamMasuk),
          j.namaTampil,
          j.nama,
          a.cara == 'wajah' ? 'Scan wajah' : 'Manual',
          a.skor == null ? null : double.parse(a.skor!.toStringAsFixed(3)),
        ],
    ],
    lebarKolom: const {0: 24, 1: 7, 2: 24, 3: 32, 4: 12, 5: 11},
  );

  return tulisXlsx([rekap, pertemuan, rincian]);
}

Future<void> eksporLaporan(RekapBulan r) =>
    bagikanBerkas(namaFileLaporan(r), buatXlsxLaporan(r), mimeXlsx);
