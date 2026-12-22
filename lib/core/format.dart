const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _dua(int n) => n.toString().padLeft(2, '0');

/// 19.32
String formatJam(DateTime t) {
  final l = t.toLocal();
  return '${_dua(l.hour)}.${_dua(l.minute)}';
}

/// Sabtu, 21 Des 2026
String formatTanggalPanjang(DateTime t) {
  final l = t.toLocal();
  return '${_hari[l.weekday - 1]}, ${l.day} ${_bulan[l.month - 1]} ${l.year}';
}

/// "2026-12-21" → Senin, 21 Des 2026
String formatTanggalTeks(String yyyyMmDd) =>
    formatTanggalPanjang(DateTime.parse(yyyyMmDd));

const _bulanPanjang = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Desember 2026
String formatBulan(int tahun, int bulan) =>
    '${_bulanPanjang[bulan - 1]} $tahun';

/// "2026-12-05" → Sab, 5 Des
String formatTanggalSingkat(String yyyyMmDd) {
  final t = DateTime.parse(yyyyMmDd);
  return '${_hari[t.weekday - 1].substring(0, 3)}, ${t.day} ${_bulan[t.month - 1]}';
}
