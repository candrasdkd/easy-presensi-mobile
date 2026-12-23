import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/db/laporan_db.dart';
import '../../core/format.dart';
import '../../core/ui/komponen.dart';
import '../easysabil/easysabil_ui.dart';
import 'ekspor_laporan.dart';
import 'rincian_laporan.dart';

final bulanTersediaProvider = StreamProvider<List<(int, int)>>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .pantauTabel({db.sesi, db.absensi})
      .asyncMap((_) => db.bulanTersedia());
});

final rekapBulanProvider = StreamProvider.family<RekapBulan, (int, int)>(
  (ref, b) => ref.watch(databaseProvider).pantauRekapBulan(b.$1, b.$2),
);

enum _Urut {
  sering('Paling sering hadir'),
  jarang('Paling jarang hadir'),
  nama('Nama A–Z');

  const _Urut(this.label);
  final String label;
}

class LaporanPage extends ConsumerStatefulWidget {
  const LaporanPage({super.key});

  @override
  ConsumerState<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends ConsumerState<LaporanPage> {
  final _cari = TextEditingController();
  (int, int)? _bulan;
  bool _perPertemuan = true;
  _Urut _urut = _Urut.sering;
  Kerajinan? _golongan;
  String? _jenjang;
  bool _mengekspor = false;

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  void _gantiBulan((int, int) b) => setState(() {
    _bulan = b;
    // Kelompoknya bisa tidak ada di bulan lain.
    _golongan = null;
  });

  Future<void> _pilihBulan(
    List<(int, int)> tersedia,
    (int, int) sekarang,
  ) async {
    final b = await showModalBottomSheet<(int, int)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final x in tersedia)
              ListTile(
                title: Text(formatBulan(x.$1, x.$2)),
                selected: x == sekarang,
                trailing: x == sekarang ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(c, x),
              ),
          ],
        ),
      ),
    );
    if (b != null) _gantiBulan(b);
  }

  Future<void> _ekspor(RekapBulan r) async {
    setState(() => _mengekspor = true);
    try {
      await eksporLaporan(r);
    } catch (e) {
      debugPrint('Ekspor laporan: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File Excel gagal dibuat. Coba lagi.')),
      );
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
    final kini = DateTime.now();
    final bulanIni = (kini.year, kini.month);
    final bulan = _bulan ?? tersedia.firstOrNull ?? bulanIni;
    final rekap = ref.watch(rekapBulanProvider(bulan)).value;
    final adaIsi = rekap != null && rekap.pertemuan.isNotEmpty;

    return Scaffold(
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverAppBar.medium(
            title: const Text('Laporan'),
            actions: [
              if (adaIsi)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton.tonalIcon(
                    onPressed: _mengekspor ? null : () => _ekspor(rekap),
                    icon: _mengekspor
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Bagikan Excel'),
                  ),
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: _PemilihBulan(
              bulan: bulan,
              // Di luar rentang ini pasti kosong.
              awal: _palingAwal([...tersedia, bulanIni]),
              akhir: _palingAkhir([...tersedia, bulanIni]),
              onGanti: _gantiBulan,
              onPilih: tersedia.length < 2
                  ? null
                  : () => _pilihBulan(tersedia, bulan),
            ),
          ),
          if (rekap == null)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (!adaIsi)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _BulanKosong(
                terbaru: tersedia.firstOrNull,
                onBuka: _gantiBulan,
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

  List<Widget> _isi(RekapBulan r) => [
    SliverToBoxAdapter(child: _Ringkasan(r)),
    SliverPersistentHeader(
      pinned: true,
      delegate: HeaderTetap(
        // Ikut membesar bersama ukuran huruf HP.
        tinggi: 16 + max(48, 24 + MediaQuery.textScalerOf(context).scale(20)),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PilihanDua(
              kiri: 'Pertemuan',
              kanan: 'Jamaah',
              pilihKiri: _perPertemuan,
              onUbah: (v) => setState(() => _perPertemuan = v),
            ),
          ),
        ),
      ),
    ),
    if (_perPertemuan) _daftarPertemuan(r) else ..._daftarJamaah(r),
  ];

  Widget _daftarPertemuan(RekapBulan r) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
    sliver: SliverList.separated(
      itemCount: r.pertemuan.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final p = r.pertemuan[r.pertemuan.length - 1 - i];
        return _KartuPertemuan(
          p: p,
          total: r.jamaah.length,
          onTap: () => bukaRincianPertemuan(
            context,
            r,
            p,
            onKirimEasySabil: () => kirimKeEasySabil(context, ref, p.tanggal),
          ),
        );
      },
    ),
  );

  List<Widget> _daftarJamaah(RekapBulan r) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final daftarJenjang = {for (final b in r.jamaah) ?b.jamaah.jenjang}.toList()
      ..sort();
    // Jenjang pilihan bisa hilang kalau datanya berubah.
    final jenjang = daftarJenjang.contains(_jenjang) ? _jenjang : null;
    final sejenjang = [
      for (final b in r.jamaah)
        if (jenjang == null || b.jamaah.jenjang == jenjang) b,
    ];
    final jumlah = <Kerajinan, int>{};
    for (final b in sejenjang) {
      jumlah.update(r.kerajinan(b), (n) => n + 1, ifAbsent: () => 1);
    }

    final cari = _cari.text.trim().toLowerCase();
    int nama(BarisRekap a, BarisRekap b) =>
        a.jamaah.kunciUrut.compareTo(b.jamaah.kunciUrut);
    final baris =
        [
          for (final b in sejenjang)
            if ((_golongan == null || r.kerajinan(b) == _golongan) &&
                (cari.isEmpty ||
                    b.jamaah.namaTampil.toLowerCase().contains(cari) ||
                    b.jamaah.nama.toLowerCase().contains(cari)))
              b,
        ]..sort((a, b) {
          final beda = switch (_urut) {
            _Urut.sering => b.jumlah.compareTo(a.jumlah),
            _Urut.jarang => a.jumlah.compareTo(b.jumlah),
            _Urut.nama => 0,
          };
          return beda != 0 ? beda : nama(a, b);
        });

    final satu = r.pertemuan.length == 1;
    String label(Kerajinan g) => switch (g) {
      Kerajinan.rajin => satu ? 'Hadir' : 'Rajin',
      Kerajinan.kadang => 'Kadang',
      Kerajinan.jarang => 'Jarang',
      Kerajinan.belum => 'Belum hadir',
    };
    final arti = switch (_golongan) {
      null => null,
      Kerajinan.rajin => satu ? null : 'hadir 75% ke atas',
      Kerajinan.kadang => 'hadir 50–74%',
      Kerajinan.jarang => 'hadir di bawah 50%',
      Kerajinan.belum => satu ? null : 'belum hadir sama sekali',
    };

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: SearchBar(
            controller: _cari,
            hintText: 'Cari nama',
            leading: const Icon(Icons.search),
            trailing: [
              if (_cari.text.isNotEmpty)
                IconButton(
                  tooltip: 'Hapus pencarian',
                  onPressed: () => setState(_cari.clear),
                  icon: const Icon(Icons.close),
                ),
            ],
            elevation: const WidgetStatePropertyAll(0),
            constraints: const BoxConstraints(minHeight: 48),
            onChanged: (_) => setState(() {}),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text('Semua ${sejenjang.length}'),
                selected: _golongan == null,
                onSelected: (_) => setState(() => _golongan = null),
              ),
              for (final g in Kerajinan.values)
                if (jumlah.containsKey(g) || g == _golongan)
                  ChoiceChip(
                    label: Text('${label(g)} ${jumlah[g] ?? 0}'),
                    selected: _golongan == g,
                    onSelected: (v) => setState(() => _golongan = v ? g : null),
                  ),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                ['${baris.length} jamaah', ?arti].join(' · '),
                style: teks.bodyMedium?.copyWith(color: w.onSurfaceVariant),
              ),
              Wrap(
                children: [
                  if (daftarJenjang.length > 1)
                    _Pilihan<String?>(
                      nilai: jenjang,
                      isi: {
                        null: 'Semua jenjang',
                        for (final j in daftarJenjang) j: j,
                      },
                      onPilih: (j) => setState(() => _jenjang = j),
                    ),
                  _Pilihan<_Urut>(
                    nilai: _urut,
                    isi: {for (final u in _Urut.values) u: u.label},
                    onPilih: (u) => setState(() => _urut = u),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      if (baris.isEmpty)
        const SliverToBoxAdapter(
          child: PesanKosong(
            icon: Icons.search_off,
            teks: 'Tidak ada jamaah yang cocok',
          ),
        )
      else
        SliverList.builder(
          itemCount: baris.length,
          itemBuilder: (_, i) => _BarisJamaah(
            rekap: r,
            b: baris[i],
            onTap: () => bukaRincianJamaah(context, r, baris[i]),
          ),
        ),
    ];
  }
}

int _urutanBulan((int, int) b) => b.$1 * 12 + b.$2;

(int, int) _palingAwal(List<(int, int)> b) =>
    b.reduce((x, y) => _urutanBulan(x) <= _urutanBulan(y) ? x : y);

(int, int) _palingAkhir(List<(int, int)> b) =>
    b.reduce((x, y) => _urutanBulan(x) >= _urutanBulan(y) ? x : y);

class _PemilihBulan extends StatelessWidget {
  const _PemilihBulan({
    required this.bulan,
    required this.awal,
    required this.akhir,
    required this.onGanti,
    required this.onPilih,
  });

  final (int, int) bulan;
  final (int, int) awal;
  final (int, int) akhir;
  final ValueChanged<(int, int)> onGanti;
  final VoidCallback? onPilih;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final n = _urutanBulan(bulan);
    void geser(int d) {
      final t = DateTime(bulan.$1, bulan.$2 + d);
      onGanti((t.year, t.month));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Bulan sebelumnya',
            onPressed: n > _urutanBulan(awal) ? () => geser(-1) : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: InkWell(
              onTap: onPilih,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        formatBulan(bulan.$1, bulan.$2),
                        textAlign: TextAlign.center,
                        style: teks.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (onPilih != null) const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Bulan berikutnya',
            onPressed: n < _urutanBulan(akhir) ? () => geser(1) : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _BulanKosong extends StatelessWidget {
  const _BulanKosong({required this.terbaru, required this.onBuka});
  final (int, int)? terbaru;
  final ValueChanged<(int, int)> onBuka;

  @override
  Widget build(BuildContext context) {
    final b = terbaru;
    if (b == null) {
      return const PesanKosong(
        icon: Icons.event_note_outlined,
        teks: 'Belum ada pertemuan.\nLaporan terisi setelah sesi dibuka.',
      );
    }
    return PesanKosong(
      icon: Icons.event_busy_outlined,
      teks: 'Tidak ada pertemuan di bulan ini',
      aksi: FilledButton.tonal(
        onPressed: () => onBuka(b),
        child: Text('Lihat ${formatBulan(b.$1, b.$2)}'),
      ),
    );
  }
}

/// Satu kalimat tentang bulan itu: berapa yang biasanya hadir.
class _Ringkasan extends StatelessWidget {
  const _Ringkasan(this.r);
  final RekapBulan r;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final n = r.pertemuan.length;
    final warna = w.onPrimaryContainer;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: w.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n == 1 ? 'Jamaah hadir' : 'Rata-rata hadir',
                  style: teks.titleSmall?.copyWith(color: warna),
                ),
                Text.rich(
                  TextSpan(
                    text: formatRata(r.rataHadir),
                    style: teks.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: warna,
                    ),
                    children: [
                      TextSpan(
                        text: ' dari ${r.jamaah.length}',
                        style: teks.titleMedium?.copyWith(color: warna),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  n == 1 ? 'Baru 1 pertemuan' : 'Dihitung dari $n pertemuan',
                  style: teks.bodyMedium?.copyWith(color: warna),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          CincinProgres(
            nilai: r.persenKehadiran,
            ukuran: 84,
            tebal: 9,
            warnaLatar: w.surface.withValues(alpha: 0.7),
            tengah: Padding(
              padding: const EdgeInsets.all(14),
              child: FittedBox(
                child: Text(
                  '${(r.persenKehadiran * 100).round()}%',
                  style: teks.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: warna,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuPertemuan extends StatelessWidget {
  const _KartuPertemuan({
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
    return Material(
      color: w.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            children: [
              BarisPertemuan(tanggal: p.tanggal, hadir: p.hadir, total: total),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${p.wajah} scan wajah · ${p.manual} manual',
                      style: teks.bodySmall?.copyWith(
                        color: w.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    'Lihat nama',
                    style: teks.labelLarge?.copyWith(color: w.primary),
                  ),
                  Icon(Icons.chevron_right, size: 20, color: w.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol teks kecil yang membuka daftar pilihan.
class _Pilihan<T> extends StatelessWidget {
  const _Pilihan({
    required this.nilai,
    required this.isi,
    required this.onPilih,
  });

  final T nilai;
  final Map<T, String> isi;
  final ValueChanged<T> onPilih;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final e in isi.entries)
        MenuItemButton(
          onPressed: () => onPilih(e.key),
          trailingIcon: e.key == nilai ? const Icon(Icons.check) : null,
          child: Text(e.value),
        ),
    ],
    builder: (_, menu, _) => TextButton(
      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(isi[nilai] ?? '')),
          const Icon(Icons.arrow_drop_down, size: 20),
        ],
      ),
    ),
  );
}

class _BarisJamaah extends StatelessWidget {
  const _BarisJamaah({
    required this.rekap,
    required this.b,
    required this.onTap,
  });
  final RekapBulan rekap;
  final BarisRekap b;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final j = b.jamaah;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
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
                  // Satu tanda per pertemuan, lama → baru.
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final t in rekap.tanggal)
                        TandaHadir(b.hadir.containsKey(t)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text.rich(
              TextSpan(
                text: '${b.jumlah}',
                style: teks.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                children: [
                  TextSpan(
                    text: ' dari ${rekap.pertemuan.length}',
                    style: teks.bodySmall?.copyWith(color: w.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: w.outline),
          ],
        ),
      ),
    );
  }
}
