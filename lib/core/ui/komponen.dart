import 'dart:math' show max;

import 'package:flutter/material.dart';

import '../db/app_database.dart';
import '../db/jamaah_db.dart';
import '../format.dart';

// Komponen tampilan yang dipakai halaman Jamaah dan Sesi.

final _gelar = RegExp(
  r'^(bpk|bapak|pak|ibu|bu|sdr|sdri|saudara|saudari|h|hj|ust|ustadz|ustadzah|'
  r'kak|mas|mbak|mba|dik|adik|dr|ir)\.?\s+',
  caseSensitive: false,
);

/// "Bpk. H. Agung M" → "Agung M". Dipakai untuk urutan & inisial.
String tanpaGelar(String s) {
  var t = s.trim();
  while (true) {
    final m = _gelar.firstMatch(t);
    if (m == null || m.end >= t.length) return t;
    t = t.substring(m.end).trimLeft();
  }
}

String inisial(String nama) {
  final kata = tanpaGelar(
    nama,
  ).split(RegExp(r'\s+')).where((k) => k.isNotEmpty);
  final s = kata.take(2).map((k) => k[0].toUpperCase()).join();
  return s.isEmpty ? '?' : s;
}

extension UrutJamaah on JamaahRow {
  /// Kunci urutan: nama yang tampil, tanpa gelar, huruf kecil.
  String get kunciUrut => tanpaGelar(namaTampil).toLowerCase();

  /// Huruf untuk judul kelompok di daftar (A–Z, selain itu #).
  String get hurufAwal {
    final k = kunciUrut;
    if (k.isEmpty) return '#';
    final c = k[0].toUpperCase();
    return RegExp('[A-Z]').hasMatch(c) ? c : '#';
  }
}

/// Menyisipkan judul huruf (String) di antara item yang sudah urut.
List<Object> kelompokkanPerHuruf<T>(List<T> urut, String Function(T) huruf) {
  final hasil = <Object>[];
  String? terakhir;
  for (final x in urut) {
    final h = huruf(x);
    if (h != terakhir) {
      hasil.add(h);
      terakhir = h;
    }
    hasil.add(x as Object);
  }
  return hasil;
}

class AvatarJamaah extends StatelessWidget {
  const AvatarJamaah({
    super.key,
    required this.jamaah,
    this.lencana,
    this.radius = 22,
  });

  final JamaahRow jamaah;
  final Widget? lencana;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final p = jamaah.jenisKelamin == 'P';
    final avatar = CircleAvatar(
      radius: radius,
      backgroundColor: p ? w.tertiaryContainer : w.secondaryContainer,
      foregroundColor: p ? w.onTertiaryContainer : w.onSecondaryContainer,
      child: Text(
        inisial(jamaah.namaTampil),
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: radius * 0.66),
      ),
    );
    final l = lencana;
    if (l == null) return avatar;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(right: -3, bottom: -3, child: l),
      ],
    );
  }
}

/// Lingkaran kecil berikon di pojok avatar.
class LencanaBulat extends StatelessWidget {
  const LencanaBulat({
    super.key,
    required this.icon,
    required this.warna,
    required this.warnaIkon,
  });

  final IconData icon;
  final Color warna;
  final Color warnaIkon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: warna,
      shape: BoxShape.circle,
      border: Border.all(
        color: Theme.of(context).colorScheme.surface,
        width: 2,
      ),
    ),
    child: Icon(icon, size: 12, color: warnaIkon),
  );
}

/// Label kecil berbentuk kapsul.
class Pil extends StatelessWidget {
  const Pil(this.label, {super.key, this.icon, this.warna, this.warnaTeks});

  final String label;
  final IconData? icon;
  final Color? warna;
  final Color? warnaTeks;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final fg = warnaTeks ?? w.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: warna ?? w.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CincinProgres extends StatelessWidget {
  const CincinProgres({
    super.key,
    required this.nilai,
    required this.ukuran,
    required this.tengah,
    this.tebal = 8,
    this.warna,
    this.warnaLatar,
  });

  final double nilai;
  final double ukuran;
  final double tebal;
  final Widget tengah;
  final Color? warna;
  final Color? warnaLatar;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: ukuran,
      child: Stack(
        fit: StackFit.expand,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: nilai.clamp(0, 1)),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => CircularProgressIndicator(
              value: v,
              strokeWidth: tebal,
              strokeCap: StrokeCap.round,
              color: warna ?? w.primary,
              backgroundColor: warnaLatar ?? w.surfaceContainerHighest,
            ),
          ),
          Center(child: tengah),
        ],
      ),
    );
  }
}

class JudulHuruf extends StatelessWidget {
  const JudulHuruf(this.huruf, {super.key});
  final String huruf;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 2),
    child: Text(
      huruf,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

/// Bagian yang tetap terlihat di atas saat daftar digulir.
class HeaderTetap extends SliverPersistentHeaderDelegate {
  HeaderTetap({required this.tinggi, required this.child});

  final double tinggi;
  final Widget child;

  @override
  double get minExtent => tinggi;
  @override
  double get maxExtent => tinggi;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final w = Theme.of(context).colorScheme;
    return Material(
      color: overlaps ? w.surfaceContainer : w.surface,
      child: SizedBox.expand(child: child),
    );
  }

  @override
  bool shouldRebuild(HeaderTetap old) => true;
}

/// Pesan di tengah layar saat daftar kosong.
class PesanKosong extends StatelessWidget {
  const PesanKosong({
    super.key,
    required this.icon,
    required this.teks,
    this.aksi,
  });
  final IconData icon;
  final String teks;

  /// Tombol di bawah pesan.
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: w.outlineVariant),
          const SizedBox(height: 8),
          Text(
            teks,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: w.outline),
          ),
          if (aksi != null) ...[const SizedBox(height: 16), aksi!],
        ],
      ),
    );
  }
}

/// Satu pertemuan: tanggal, "1 dari 158", dan garis bagian yang hadir.
class BarisPertemuan extends StatelessWidget {
  const BarisPertemuan({
    super.key,
    required this.tanggal,
    required this.hadir,
    required this.total,
  });
  final String tanggal;
  final int hadir;
  final int total;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final kini = DateTime.now();
    final hariIni = tanggal == formatTanggal(kini);
    final panjang = formatTanggalTeks(tanggal); // "Rabu, 23 Des 2026"
    final tahun = ' ${kini.year}';
    // Yang hadir bisa lebih dari jamaah aktif: ada yang sudah dihapus.
    final bagian = total == 0 ? 0.0 : (hadir / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    panjang.endsWith(tahun)
                        ? panjang.substring(0, panjang.length - tahun.length)
                        : panjang,
                    style: teks.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (hariIni)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: w.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Hari ini',
                        style: teks.labelSmall?.copyWith(
                          color: w.onPrimaryContainer,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text.rich(
              TextSpan(
                text: '$hadir',
                style: teks.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                children: [
                  TextSpan(
                    text: total == 0 ? ' hadir' : ' dari $total',
                    style: teks.bodySmall?.copyWith(color: w.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (total > 0) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              // Sedikit yang hadir tetap terlihat; tidak ada = benar kosong.
              value: hadir == 0 ? 0 : max(bagian, 0.03),
              minHeight: 8,
              color: hariIni ? w.primary : w.primary.withValues(alpha: 0.55),
              backgroundColor: w.surfaceContainerHighest,
              semanticsLabel: 'Bagian jamaah yang hadir',
              semanticsValue: '${(bagian * 100).round()}%',
            ),
          ),
        ],
      ],
    );
  }
}
