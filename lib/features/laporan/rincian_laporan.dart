import 'package:flutter/material.dart';

import '../../core/db/app_database.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/db/laporan_db.dart';
import '../../core/format.dart';
import '../../core/ui/komponen.dart';

Future<void> _lembar(
  BuildContext context,
  Widget Function(ScrollController) isi,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.75,
    maxChildSize: 1,
    builder: (_, gulir) => isi(gulir),
  ),
);

/// Siapa yang hadir dan tidak hadir di satu pertemuan.
Future<void> bukaRincianPertemuan(
  BuildContext context,
  RekapBulan rekap,
  PertemuanRekap pertemuan, {
  required VoidCallback onKirimEasySabil,
}) => _lembar(
  context,
  (gulir) => RincianPertemuan(
    rekap: rekap,
    pertemuan: pertemuan,
    gulir: gulir,
    onKirimEasySabil: onKirimEasySabil,
  ),
);

/// Kehadiran satu jamaah di tiap pertemuan bulan itu.
Future<void> bukaRincianJamaah(
  BuildContext context,
  RekapBulan rekap,
  BarisRekap baris,
) => _lembar(
  context,
  (gulir) => RincianJamaah(rekap: rekap, baris: baris, gulir: gulir),
);

class RincianPertemuan extends StatefulWidget {
  const RincianPertemuan({
    super.key,
    required this.rekap,
    required this.pertemuan,
    required this.onKirimEasySabil,
    this.gulir,
  });

  final RekapBulan rekap;
  final PertemuanRekap pertemuan;
  final VoidCallback onKirimEasySabil;
  final ScrollController? gulir;

  @override
  State<RincianPertemuan> createState() => _RincianPertemuanState();
}

class _RincianPertemuanState extends State<RincianPertemuan> {
  bool _tampilHadir = true;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final p = widget.pertemuan;
    final hadir = <(JamaahRow, AbsensiRow)>[];
    final tidak = <JamaahRow>[];
    for (final b in widget.rekap.jamaah) {
      final a = b.hadir[p.tanggal];
      a == null ? tidak.add(b.jamaah) : hadir.add((b.jamaah, a));
    }
    hadir.sort((a, b) => a.$2.jamMasuk.compareTo(b.$2.jamMasuk));
    tidak.sort((a, b) => a.kunciUrut.compareTo(b.kunciUrut));
    final labelTidak = _tidakHadir(p.tanggal);

    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            controller: widget.gulir,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                sliver: SliverList.list(
                  children: [
                    Text(
                      formatTanggalTeks(p.tanggal),
                      style: teks.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${p.wajah} scan wajah · ${p.manual} diabsen manual',
                      style: teks.bodyMedium?.copyWith(
                        color: w.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    PilihanDua(
                      kiri: 'Hadir (${hadir.length})',
                      kanan: '$labelTidak (${tidak.length})',
                      pilihKiri: _tampilHadir,
                      onUbah: (v) => setState(() => _tampilHadir = v),
                    ),
                  ],
                ),
              ),
              if (_tampilHadir && hadir.isEmpty)
                const SliverToBoxAdapter(
                  child: PesanKosong(
                    icon: Icons.person_off_outlined,
                    teks: 'Belum ada yang hadir',
                  ),
                )
              else if (!_tampilHadir && tidak.isEmpty)
                const SliverToBoxAdapter(
                  child: PesanKosong(
                    icon: Icons.verified_outlined,
                    teks: 'Semua jamaah hadir',
                  ),
                )
              else
                SliverList.builder(
                  itemCount: _tampilHadir ? hadir.length : tidak.length,
                  itemBuilder: (_, i) {
                    final j = _tampilHadir ? hadir[i].$1 : tidak[i];
                    final a = _tampilHadir ? hadir[i].$2 : null;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      leading: AvatarJamaah(jamaah: j, radius: 20),
                      title: Text(j.namaTampil),
                      subtitle: a == null
                          ? (j.kelompok == null ? null : Text(j.kelompok!))
                          : Text(_cara(a)),
                      trailing: a == null
                          ? null
                          : Text(formatJam(a.jamMasuk), style: teks.titleSmall),
                    );
                  },
                ),
            ],
          ),
        ),
        Material(
          color: w.surfaceContainer,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: FilledButton.tonalIcon(
                onPressed: hadir.isEmpty ? null : widget.onKirimEasySabil,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.cloud_upload_outlined),
                label: const Text('Kirim ke EasySabil'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class RincianJamaah extends StatelessWidget {
  const RincianJamaah({
    super.key,
    required this.rekap,
    required this.baris,
    this.gulir,
  });

  final RekapBulan rekap;
  final BarisRekap baris;
  final ScrollController? gulir;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final j = baris.jamaah;
    final asal = [?j.jenjang, ?j.kelompok].join(' · ');
    return ListView(
      controller: gulir,
      padding: EdgeInsets.only(
        bottom: 16 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Row(
            children: [
              AvatarJamaah(jamaah: j, radius: 26),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      j.namaTampil,
                      style: teks.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (asal.isNotEmpty)
                      Text(
                        asal,
                        style: teks.bodyMedium?.copyWith(
                          color: w.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: w.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            baris.jumlah == 0
                ? 'Belum hadir di ${formatBulan(rekap.tahun, rekap.bulan)}'
                : 'Hadir ${baris.jumlah} dari ${rekap.pertemuan.length} '
                      'pertemuan di ${formatBulan(rekap.tahun, rekap.bulan)}',
            style: teks.titleSmall?.copyWith(color: w.onPrimaryContainer),
          ),
        ),
        for (final t in rekap.tanggal.reversed)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            leading: TandaHadir(baris.hadir.containsKey(t), ukuran: 28),
            title: Text(formatTanggalTeks(t)),
            subtitle: Text(switch (baris.hadir[t]) {
              null => _tidakHadir(t),
              final a => _cara(a),
            }),
            trailing: switch (baris.hadir[t]) {
              null => null,
              final a => Text(formatJam(a.jamMasuk), style: teks.titleSmall),
            },
          ),
      ],
    );
  }
}

/// Pertemuan hari ini mungkin masih berjalan.
String _tidakHadir(String tanggal) =>
    tanggal == formatTanggal(DateTime.now()) ? 'Belum hadir' : 'Tidak hadir';

String _cara(AbsensiRow a) =>
    a.cara == 'wajah' ? 'Scan wajah' : 'Diabsen manual';

/// Bulatan bercentang = hadir, bulatan kosong bergaris = tidak.
class TandaHadir extends StatelessWidget {
  const TandaHadir(this.hadir, {super.key, this.ukuran = 16});
  final bool hadir;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hadir ? w.primary : null,
        border: hadir ? null : Border.all(color: w.outlineVariant, width: 1.5),
      ),
      child: hadir
          ? Icon(Icons.check, size: ukuran * 0.7, color: w.onPrimary)
          : null,
    );
  }
}

/// Tombol pilihan kiri/kanan selebar layar.
class PilihanDua extends StatelessWidget {
  const PilihanDua({
    super.key,
    required this.kiri,
    required this.kanan,
    required this.pilihKiri,
    required this.onUbah,
  });

  final String kiri;
  final String kanan;
  final bool pilihKiri;
  final ValueChanged<bool> onUbah;

  @override
  Widget build(BuildContext context) {
    // Mengecil di layar sempit atau huruf besar, tidak terpotong.
    Widget label(String s) =>
        FittedBox(fit: BoxFit.scaleDown, child: Text(s, maxLines: 1));
    return SegmentedButton<bool>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: true, label: label(kiri)),
        ButtonSegment(value: false, label: label(kanan)),
      ],
      selected: {pilihKiri},
      onSelectionChanged: (v) => onUbah(v.first),
    );
  }
}
