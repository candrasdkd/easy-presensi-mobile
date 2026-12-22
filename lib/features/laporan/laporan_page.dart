import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/db/laporan_db.dart';
import '../../core/format.dart';
import '../../core/ui/komponen.dart';
import '../easysabil/easysabil_ui.dart';
import 'ekspor_laporan.dart';

final bulanTersediaProvider = StreamProvider<List<(int, int)>>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect('SELECT 1', readsFrom: {db.sesi, db.absensi})
      .watch()
      .asyncMap((_) => db.bulanTersedia());
});

final rekapBulanProvider = StreamProvider.family<RekapBulan, (int, int)>(
  (ref, b) => ref.watch(databaseProvider).pantauRekapBulan(b.$1, b.$2),
);

enum _Urut { kehadiran, nama }

class LaporanPage extends ConsumerStatefulWidget {
  const LaporanPage({super.key});

  @override
  ConsumerState<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends ConsumerState<LaporanPage> {
  (int, int)? _bulan;
  bool _perPertemuan = false;
  _Urut _urut = _Urut.kehadiran;
  String? _jenjang;
  bool _mengekspor = false;

  (int, int) _geser((int, int) b, int n) {
    final t = DateTime(b.$1, b.$2 + n);
    return (t.year, t.month);
  }

  Future<void> _pilihBulan(List<(int, int)> tersedia) async {
    final b = await showModalBottomSheet<(int, int)>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final x in tersedia)
              ListTile(
                leading: const Icon(Icons.calendar_month),
                title: Text(formatBulan(x.$1, x.$2)),
                selected: x == _bulan,
                onTap: () => Navigator.pop(c, x),
              ),
          ],
        ),
      ),
    );
    if (b != null) setState(() => _bulan = b);
  }

  Future<void> _ekspor(RekapBulan r) async {
    setState(() => _mengekspor = true);
    try {
      await eksporLaporan(r);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal ekspor: $e')));
    } finally {
      if (mounted) setState(() => _mengekspor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tersedia = ref.watch(bulanTersediaProvider).value;
    if (tersedia == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final sekarang = DateTime.now();
    final bulan =
        _bulan ??
        (tersedia.isNotEmpty
            ? tersedia.first
            : (sekarang.year, sekarang.month));
    final rekap = ref.watch(rekapBulanProvider(bulan)).value;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.medium(
            title: const Text('Laporan'),
            actions: [
              if (rekap != null && rekap.pertemuan.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilledButton.tonalIcon(
                    onPressed: _mengekspor ? null : () => _ekspor(rekap),
                    icon: _mengekspor
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share, size: 18),
                    label: const Text('Excel'),
                  ),
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Bulan sebelumnya',
                    onPressed: () => setState(() => _bulan = _geser(bulan, -1)),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: tersedia.isEmpty
                          ? null
                          : () => _pilihBulan(tersedia),
                      icon: const Icon(Icons.calendar_month),
                      label: Text(
                        formatBulan(bulan.$1, bulan.$2),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Bulan berikutnya',
                    onPressed: () => setState(() => _bulan = _geser(bulan, 1)),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
          ),
          if (rekap == null)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (rekap.pertemuan.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: PesanKosong(
                icon: Icons.event_busy,
                teks: 'Belum ada pertemuan di bulan ini',
              ),
            )
          else
            ..._isi(rekap),
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _isi(RekapBulan r) {
    final teks = Theme.of(context).textTheme;
    final daftarJenjang = {for (final b in r.jamaah) ?b.jamaah.jenjang}.toList()
      ..sort();
    final baris =
        r.jamaah
            .where((b) => _jenjang == null || b.jamaah.jenjang == _jenjang)
            .toList()
          ..sort(
            (a, b) => _urut == _Urut.nama
                ? a.jamaah.kunciUrut.compareTo(b.jamaah.kunciUrut)
                : (b.jumlah.compareTo(a.jumlah) != 0
                      ? b.jumlah.compareTo(a.jumlah)
                      : a.jamaah.kunciUrut.compareTo(b.jamaah.kunciUrut)),
          );

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Row(
            children: [
              _KotakAngka(label: 'Pertemuan', nilai: '${r.pertemuan.length}'),
              const SizedBox(width: 8),
              _KotakAngka(
                label: 'Rata-rata hadir',
                nilai: r.rataHadir.toStringAsFixed(
                  r.rataHadir == r.rataHadir.roundToDouble() ? 0 : 1,
                ),
              ),
              const SizedBox(width: 8),
              _KotakAngka(
                label: 'Kehadiran',
                nilai: '${(r.persenKehadiran * 100).round()}%',
                sorot: true,
              ),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: _GrafikPertemuan(rekap: r, totalJamaah: r.jamaah.length),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.people_outline, size: 18),
                label: Text('Per jamaah'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.event_note, size: 18),
                label: Text('Per pertemuan'),
              ),
            ],
            selected: {_perPertemuan},
            onSelectionChanged: (v) => setState(() => _perPertemuan = v.first),
          ),
        ),
      ),
      if (_perPertemuan)
        SliverList.builder(
          itemCount: r.pertemuan.length,
          itemBuilder: (_, i) {
            final p = r.pertemuan[r.pertemuan.length - 1 - i];
            return _BarisPertemuan(
              p: p,
              total: r.jamaah.length,
              onTap: () => _detailPertemuan(r, p),
            );
          },
        )
      else ...[
        SliverToBoxAdapter(
          child: SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final u in _Urut.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: ChoiceChip(
                        label: Text(
                          u == _Urut.kehadiran ? 'Paling rajin' : 'Nama A–Z',
                        ),
                        selected: _urut == u,
                        onSelected: (_) => setState(() => _urut = u),
                      ),
                    ),
                  ),
                if (daftarJenjang.isNotEmpty)
                  const VerticalDivider(indent: 14, endIndent: 14, width: 16),
                for (final jj in daftarJenjang)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: FilterChip(
                        label: Text(jj),
                        selected: _jenjang == jj,
                        onSelected: (v) =>
                            setState(() => _jenjang = v ? jj : null),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text('${baris.length} jamaah', style: teks.labelMedium),
          ),
        ),
        SliverList.builder(
          itemCount: baris.length,
          itemBuilder: (_, i) => _BarisJamaah(rekap: r, b: baris[i]),
        ),
      ],
    ];
  }

  void _detailPertemuan(RekapBulan r, PertemuanRekap p) {
    final hadir = [
      for (final b in r.jamaah)
        if (b.hadir[p.tanggal] != null) (b.jamaah, b.hadir[p.tanggal]!),
    ]..sort((a, b) => a.$2.jamMasuk.compareTo(b.$2.jamMasuk));
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.95,
        builder: (_, scroll) => ListView(
          controller: scroll,
          children: [
            ListTile(
              title: Text(
                formatTanggalTeks(p.tanggal),
                style: Theme.of(c).textTheme.titleLarge,
              ),
              subtitle: Text(
                '${p.hadir} hadir dari ${r.jamaah.length} · '
                'wajah ${p.wajah} · manual ${p.manual}',
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: FilledButton.tonalIcon(
                onPressed: p.hadir == 0
                    ? null
                    : () => kirimKeEasySabil(context, ref, p.tanggal),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.cloud_upload_outlined),
                label: const Text('Kirim ke EasySabil'),
              ),
            ),
            const Divider(),
            for (final (j, a) in hadir)
              ListTile(
                leading: AvatarJamaah(jamaah: j, radius: 18),
                title: Text(j.namaTampil),
                subtitle: Text(a.cara == 'wajah' ? 'Scan wajah' : 'Manual'),
                trailing: Text(formatJam(a.jamMasuk)),
              ),
          ],
        ),
      ),
    );
  }
}

class _KotakAngka extends StatelessWidget {
  const _KotakAngka({
    required this.label,
    required this.nilai,
    this.sorot = false,
  });

  final String label;
  final String nilai;
  final bool sorot;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final fg = sorot ? w.onPrimaryContainer : w.onSurface;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: sorot ? w.primaryContainer : w.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              nilai,
              style: teks.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: teks.labelMedium?.copyWith(color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// Batang jumlah hadir per pertemuan.
class _GrafikPertemuan extends StatelessWidget {
  const _GrafikPertemuan({required this.rekap, required this.totalJamaah});
  final RekapBulan rekap;
  final int totalJamaah;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final p = rekap.pertemuan;
    final maks = totalJamaah == 0 ? 1 : totalJamaah;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        decoration: BoxDecoration(
          color: w.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hadir per pertemuan', style: teks.titleSmall),
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final x in p)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: p.length > 8 ? 2 : 6,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${x.hadir}',
                              style: teks.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            TweenAnimationBuilder<double>(
                              tween: Tween(end: x.hadir / maks),
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOutCubic,
                              builder: (_, v, _) => Container(
                                height: 4 + 100 * v,
                                decoration: BoxDecoration(
                                  color: w.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              DateTime.parse(x.tanggal).day.toString(),
                              style: teks.labelSmall?.copyWith(
                                color: w.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarisPertemuan extends StatelessWidget {
  const _BarisPertemuan({
    required this.p,
    required this.total,
    required this.onTap,
  });

  final PertemuanRekap p;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final t = DateTime.parse(p.tanggal);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 52,
              decoration: BoxDecoration(
                color: w.secondaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${t.day}',
                    style: teks.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: w.onSecondaryContainer,
                    ),
                  ),
                  Text(
                    formatTanggalSingkat(p.tanggal).split(',').first,
                    style: teks.labelSmall?.copyWith(
                      color: w.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${p.hadir} hadir dari $total',
                    style: teks.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    children: [
                      Pil(
                        'Wajah ${p.wajah}',
                        icon: Icons.face_retouching_natural,
                      ),
                      Pil('Manual ${p.manual}', icon: Icons.edit_note),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              '${total == 0 ? 0 : (p.hadir * 100 / total).round()}%',
              style: teks.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: w.primary,
              ),
            ),
            Icon(Icons.chevron_right, color: w.outline),
          ],
        ),
      ),
    );
  }
}

class _BarisJamaah extends StatelessWidget {
  const _BarisJamaah({required this.rekap, required this.b});
  final RekapBulan rekap;
  final BarisRekap b;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final persen = rekap.persen(b);
    final j = b.jamaah;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        children: [
          AvatarJamaah(jamaah: j, radius: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  j.namaTampil,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: teks.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                // Satu titik per pertemuan: penuh = hadir.
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final t in rekap.tanggal)
                      Tooltip(
                        message: formatTanggalSingkat(t),
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: b.hadir.containsKey(t)
                                ? w.primary
                                : w.surfaceContainerHighest,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${(persen * 100).round()}%',
                style: teks.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: persen >= 0.75
                      ? w.primary
                      : (persen >= 0.5 ? w.onSurface : w.error),
                ),
              ),
              Text(
                '${b.jumlah}/${rekap.pertemuan.length}',
                style: teks.labelSmall?.copyWith(color: w.outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
