import 'package:drift/drift.dart';

import 'app_database.dart';

/// Satu pertemuan = satu tanggal (beberapa HP bisa membuka sesi di tanggal
/// yang sama; tetap dihitung satu pertemuan).
class PertemuanRekap {
  const PertemuanRekap({
    required this.tanggal,
    required this.hadir,
    required this.wajah,
  });
  final String tanggal;
  final int hadir;
  final int wajah;
  int get manual => hadir - wajah;
}

class BarisRekap {
  const BarisRekap(this.jamaah, this.hadir);
  final JamaahRow jamaah;

  /// Absen per tanggal.
  final Map<String, AbsensiRow> hadir;
  int get jumlah => hadir.length;
}

/// Seberapa sering seseorang hadir dalam sebulan.
enum Kerajinan { rajin, kadang, jarang, belum }

class RekapBulan {
  const RekapBulan({
    required this.tahun,
    required this.bulan,
    required this.pertemuan,
    required this.jamaah,
  });

  final int tahun;
  final int bulan;
  final List<PertemuanRekap> pertemuan;
  final List<BarisRekap> jamaah;

  List<String> get tanggal => [for (final p in pertemuan) p.tanggal];
  int get totalHadir => pertemuan.fold(0, (a, p) => a + p.hadir);

  /// Rata-rata jamaah hadir per pertemuan.
  double get rataHadir => pertemuan.isEmpty ? 0 : totalHadir / pertemuan.length;

  /// Persentase kehadiran seluruh jamaah di semua pertemuan (0–1).
  double get persenKehadiran {
    final kemungkinan = jamaah.length * pertemuan.length;
    return kemungkinan == 0 ? 0 : totalHadir / kemungkinan;
  }

  /// Persentase kehadiran satu jamaah (0–1).
  double persen(BarisRekap b) =>
      pertemuan.isEmpty ? 0 : b.jumlah / pertemuan.length;

  Kerajinan kerajinan(BarisRekap b) => switch (persen(b)) {
    0 => Kerajinan.belum,
    < 0.5 => Kerajinan.jarang,
    < 0.75 => Kerajinan.kadang,
    _ => Kerajinan.rajin,
  };
}

String _awalanBulan(int tahun, int bulan) =>
    '${tahun.toString().padLeft(4, '0')}-${bulan.toString().padLeft(2, '0')}';

extension LaporanDb on AppDatabase {
  /// Bulan yang punya sesi atau absensi, terbaru dulu.
  Future<List<(int, int)>> bulanTersedia() async {
    final rows = await customSelect(
      'SELECT DISTINCT substr(tanggal, 1, 7) AS b FROM sesi '
      'UNION SELECT DISTINCT substr(tanggal, 1, 7) FROM absensi '
      'ORDER BY 1 DESC',
      readsFrom: {sesi, absensi},
    ).get();
    return [
      for (final r in rows)
        if (r.read<String>('b').length == 7)
          (
            int.parse(r.read<String>('b').substring(0, 4)),
            int.parse(r.read<String>('b').substring(5, 7)),
          ),
    ];
  }

  Future<RekapBulan> rekapBulan(int tahun, int bulan) async {
    final pola = '${_awalanBulan(tahun, bulan)}-%';
    final daftarSesi = await (select(
      sesi,
    )..where((t) => t.tanggal.like(pola))).get();
    final daftarAbsen = await (select(
      absensi,
    )..where((t) => t.tanggal.like(pola))).get();

    final tanggal = {
      for (final s in daftarSesi) s.tanggal,
      for (final a in daftarAbsen) a.tanggal,
    }.toList()..sort();

    final perJamaah = <String, Map<String, AbsensiRow>>{};
    for (final a in daftarAbsen) {
      (perJamaah[a.idJamaah] ??= {})[a.tanggal] = a;
    }

    // Jamaah aktif, ditambah jamaah terhapus yang pernah hadir bulan ini.
    final semua =
        await (select(jamaah)..where(
              (t) =>
                  t.deleted.equals(false) | t.id.isIn(perJamaah.keys.toList()),
            ))
            .get();

    return RekapBulan(
      tahun: tahun,
      bulan: bulan,
      pertemuan: [
        for (final t in tanggal)
          PertemuanRekap(
            tanggal: t,
            hadir: daftarAbsen.where((a) => a.tanggal == t).length,
            wajah: daftarAbsen
                .where((a) => a.tanggal == t && a.cara == 'wajah')
                .length,
          ),
      ],
      jamaah: [
        for (final j in semua) BarisRekap(j, perJamaah[j.id] ?? const {}),
      ],
    );
  }

  /// Rekap yang ikut diperbarui saat data sesi/absensi/jamaah berubah.
  Stream<RekapBulan> pantauRekapBulan(int tahun, int bulan) => pantauTabel({
    sesi,
    absensi,
    jamaah,
  }).asyncMap((_) => rekapBulan(tahun, bulan));
}
