import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/jamaah_db.dart';
import '../../app/providers.dart';
import '../../core/db/app_database.dart';
import '../../core/db/sesi_db.dart';
import '../../core/format.dart';
import '../../core/supabase_client.dart';
import '../../core/ui/komponen.dart';
import '../auth/minta_pin.dart';
import '../sinkron/sinkron_page.dart';
import '../versi/versi_ui.dart';
import 'absensi_scan_page.dart';

final sesiProvider = StreamProvider.family<SesiRow?, String>(
  (ref, id) => ref.watch(databaseProvider).pantauSesi(id),
);

final kehadiranProvider = StreamProvider.family<List<KehadiranJamaah>, String>(
  (ref, tanggal) => ref.watch(databaseProvider).pantauKehadiran(tanggal),
);

/// Buka sesi hari ini (atau lanjutkan yang sudah terbuka), lalu masuk
/// ke halaman sesi.
Future<void> bukaHalamanSesi(BuildContext context, WidgetRef ref) async {
  if (ref.read(infoVersiProvider).value?.wajibUpdate() ?? false) {
    await tampilkanWajibUpdate(context, ref);
    return;
  }
  final db = ref.read(databaseProvider);
  final terbuka = ref.read(sesiTerbukaProvider).value;
  final hariIni = formatTanggal(DateTime.now());

  if (terbuka == null || terbuka.tanggal != hariIni) {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.play_circle_outline),
        title: const Text('Buka sesi hari ini?'),
        content: Text(
          [
            formatTanggalPanjang(DateTime.now()),
            if (terbuka != null)
              '\nSesi ${formatTanggalTeks(terbuka.tanggal)} belum ditutup dan '
                  'akan ditutup otomatis.',
          ].join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Buka sesi'),
          ),
        ],
      ),
    );
    if (ya != true || !context.mounted) return;
  }
  final s = await db.bukaSesi(dibukaOleh: supabase.auth.currentUser?.id);
  if (!context.mounted) return;
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => SesiPage(idSesi: s.id)));
}

class SesiPage extends ConsumerStatefulWidget {
  const SesiPage({super.key, required this.idSesi});
  final String idSesi;

  @override
  ConsumerState<SesiPage> createState() => _SesiPageState();
}

class _SesiPageState extends ConsumerState<SesiPage> {
  bool _tabHadir = false;
  String _cari = '';

  /// PIN admin sudah dimasukkan, jadi absen manual berikutnya tidak perlu
  /// PIN lagi. Berlaku selama halaman ini terbuka, sampai app ke latar atau
  /// masuk mode scan (HP bisa berpindah tangan).
  bool _izinManual = false;
  late final AppLifecycleListener _siklus;

  AppDatabase get _db => ref.read(databaseProvider);

  @override
  void initState() {
    super.initState();
    _siklus = AppLifecycleListener(onHide: () => _izinManual = false);
  }

  @override
  void dispose() {
    _siklus.dispose();
    super.dispose();
  }

  Future<void> _scan(SesiRow s) async {
    _izinManual = false;
    final lewatPin = await Navigator.of(
      context,
    ).push(MaterialPageRoute<bool>(builder: (_) => AbsensiScanPage(sesi: s)));
    // Keluar dari mode scan sudah memakai PIN.
    if (lewatPin ?? false) _izinManual = true;
  }

  Future<void> _absenManual(SesiRow s, KehadiranJamaah k) async {
    final judul = 'Absen manual: ${k.jamaah.namaTampil}?';
    final keterangan = k.punyaWajah
        ? 'Jamaah ini sudah punya data wajah. Gunakan absen manual hanya '
              'kalau scan gagal.'
        : 'Jamaah ini belum punya data wajah.';
    if (_izinManual) {
      final ya = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(judul),
          content: Text(keterangan),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Catat hadir'),
            ),
          ],
        ),
      );
      if (ya != true) return;
    } else {
      final ok = await mintaPin(
        context,
        ref,
        judul: judul,
        keterangan: keterangan,
      );
      if (!ok) return;
      _izinManual = true;
    }
    final h = await _db.absen(s, k.jamaah.id, cara: 'manual');
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (h) {
            AbsenTercatat() => '${k.jamaah.namaTampil} tercatat hadir',
            SudahAbsen(:final absen) =>
              '${k.jamaah.namaTampil} sudah absen jam ${formatJam(absen.jamMasuk)}',
          }),
        ),
      );
  }

  Future<void> _batalkan(KehadiranJamaah k) async {
    final a = k.absen!;
    if (a.statusUpload != 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sudah terkirim ke server, tidak bisa dibatalkan.'),
        ),
      );
      return;
    }
    final ok = await mintaPin(
      context,
      ref,
      judul: 'Batalkan absen?',
      keterangan:
          '${k.jamaah.namaTampil} (${a.cara}, ${formatJam(a.jamMasuk)}) akan '
          'dihapus dari daftar hadir.',
    );
    if (!ok) return;
    await _db.batalkanAbsen(a.idJamaah, a.tanggal);
  }

  Future<void> _ubahKedip() async {
    final sekarang = ref.read(wajibKedipProvider).value ?? false;
    final ok = await mintaPin(
      context,
      ref,
      judul: sekarang ? 'Matikan wajib kedip?' : 'Nyalakan wajib kedip?',
      keterangan: sekarang
          ? 'Scan jadi lebih cepat, tapi foto wajah di HP bisa ikut lolos. '
                'Pastikan ada pengurus yang mengawasi saat scan.'
          : 'Jamaah harus berkedip sebelum dikenali, supaya tidak bisa '
                'absen memakai foto.',
    );
    if (!ok) return;
    await _db.aturWajibKedip(!sekarang);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(sekarang ? 'Scan tanpa kedip' : 'Scan wajib kedip'),
      ),
    );
  }

  Future<void> _tutup(SesiRow s) async {
    final r = await _db.rekapSesi(s.tanggal);
    if (!mounted) return;
    final ok = await mintaPin(
      context,
      ref,
      judul: 'Tutup sesi?',
      keterangan:
          '${r.hadir} hadir dari ${r.totalJamaah} jamaah. '
          'Setelah ditutup, scan tidak bisa dipakai.',
    );
    if (!ok || !mounted) return;
    await _db.tutupSesi(s.id);
    if (!mounted) return;
    final modeCoba = ref.read(modeCobaProvider).value ?? false;
    final online = ref.read(layananSinkronProvider).status.online;
    final kirim = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.task_alt),
        title: const Text('Sesi ditutup'),
        content: Text(
          '${formatTanggalTeks(s.tanggal)}\n\n'
          'Hadir: ${r.hadir} dari ${r.totalJamaah}\n'
          '• Scan wajah: ${r.lewatWajah}\n'
          '• Manual: ${r.manual}\n'
          'Tidak hadir: ${r.tidakHadir}\n\n'
          '${modeCoba
              ? 'Data tersimpan di HP ini.'
              : online
              ? 'Data masih di HP ini. Kirim ke server sekarang?'
              : 'Data tersimpan di HP ini. Kirim dari beranda saat sudah ada '
                    'internet.'}',
        ),
        actions: [
          if (modeCoba || !online)
            FilledButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Oke'),
            )
          else ...[
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Nanti'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Kirim sekarang'),
            ),
          ],
        ],
      ),
    );
    if (!mounted) return;
    final nav = Navigator.of(context);
    if (kirim == true) {
      await nav.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const SinkronPage(langsungKirim: true),
        ),
      );
    } else {
      nav.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sesiProvider(widget.idSesi)).value;
    ref.watch(wajibKedipProvider); // supaya nilainya siap untuk menu
    if (s == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final daftar = ref.watch(kehadiranProvider(s.tanggal)).value;
    final terbuka = s.status == 'buka';
    final teks = Theme.of(context).textTheme;

    final appBar = SliverAppBar(
      pinned: true,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sesi absensi'),
          Text(formatTanggalTeks(s.tanggal), style: teks.bodySmall),
        ],
      ),
      actions: [
        if (terbuka)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilledButton.tonalIcon(
              onPressed: () => _tutup(s),
              icon: const Icon(Icons.lock_outline, size: 18),
              label: const Text('Tutup'),
            ),
          ),
        PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'kedip') _ubahKedip();
          },
          itemBuilder: (_) => [
            CheckedPopupMenuItem(
              value: 'kedip',
              checked: ref.read(wajibKedipProvider).value ?? false,
              child: const Text('Wajib kedip saat scan'),
            ),
          ],
        ),
      ],
    );

    if (daftar == null) {
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            appBar,
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
      );
    }

    final hadir = daftar.where((k) => k.hadir).toList()
      ..sort((a, b) => b.absen!.jamMasuk.compareTo(a.absen!.jamMasuk));
    final belum = daftar.where((k) => !k.hadir && !k.jamaah.deleted).toList()
      ..sort((a, b) => a.jamaah.kunciUrut.compareTo(b.jamaah.kunciUrut));
    final total = daftar.where((k) => !k.jamaah.deleted).length;
    final wajah = hadir.where((k) => k.absen!.cara == 'wajah').length;
    final adaWajah = daftar.any((k) => k.punyaWajah);
    final q = _cari.toLowerCase();
    bool cocok(KehadiranJamaah k) =>
        q.isEmpty ||
        k.jamaah.nama.toLowerCase().contains(q) ||
        (k.jamaah.namaPanggilan?.toLowerCase().contains(q) ?? false);
    final tampil = (_tabHadir ? hadir : belum).where(cocok).toList();
    final item = _tabHadir
        ? <Object>[...tampil]
        : kelompokkanPerHuruf(tampil, (k) => k.jamaah.hurufAwal);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          appBar,
          SliverToBoxAdapter(
            child: _KartuSesi(
              sesi: s,
              hadir: hadir.length,
              total: total,
              wajah: wajah,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: terbuka
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          onPressed: adaWajah ? () => _scan(s) : null,
                          icon: const Icon(
                            Icons.face_retouching_natural,
                            size: 28,
                          ),
                          label: const Text(
                            'Mulai scan absensi',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(64),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                        if (!adaWajah)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Belum ada jamaah yang wajahnya terdaftar. '
                              'Pakai tombol Hadir di bawah, atau daftarkan '
                              'wajah di menu Jamaah.',
                              style: teks.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    )
                  : FilledButton.tonalIcon(
                      onPressed: () => bukaHalamanSesi(context, ref),
                      icon: const Icon(Icons.lock_open),
                      label: const Text('Buka lagi sesi ini'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: HeaderTetap(
              tinggi: 116,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: false,
                            icon: const Icon(Icons.hourglass_empty, size: 18),
                            label: Text('Belum hadir · ${belum.length}'),
                          ),
                          ButtonSegment(
                            value: true,
                            icon: const Icon(Icons.how_to_reg, size: 18),
                            label: Text('Hadir · ${hadir.length}'),
                          ),
                        ],
                        selected: {_tabHadir},
                        onSelectionChanged: (v) =>
                            setState(() => _tabHadir = v.first),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: SearchBar(
                        hintText: 'Cari nama',
                        leading: const Icon(Icons.search),
                        elevation: const WidgetStatePropertyAll(0),
                        constraints: const BoxConstraints(minHeight: 44),
                        onChanged: (v) => setState(() => _cari = v.trim()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (tampil.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: PesanKosong(
                icon: _tabHadir
                    ? Icons.event_seat_outlined
                    : (q.isEmpty
                          ? Icons.celebration_outlined
                          : Icons.search_off),
                teks: _tabHadir
                    ? (q.isEmpty
                          ? 'Belum ada yang hadir'
                          : 'Tidak ada yang cocok')
                    : (q.isEmpty
                          ? 'Semua jamaah sudah hadir'
                          : 'Tidak ada yang cocok'),
              ),
            )
          else
            SliverList.builder(
              itemCount: item.length,
              itemBuilder: (_, i) => switch (item[i]) {
                final String h => JudulHuruf(h),
                final KehadiranJamaah k when k.absen == null => _BarisBelum(
                  k: k,
                  terbuka: terbuka,
                  onHadir: () => _absenManual(s, k),
                ),
                final KehadiranJamaah k => _BarisHadir(
                  k: k,
                  hpLain: k.absen!.idHp != s.idHp,
                  onLongPress: terbuka ? () => _batalkan(k) : null,
                ),
                _ => const SizedBox.shrink(),
              },
            ),
          SliverToBoxAdapter(
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: _tabHadir && terbuka && hadir.isNotEmpty
                    ? Text(
                        'Tekan lama nama untuk membatalkan absen',
                        textAlign: TextAlign.center,
                        style: teks.bodySmall,
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuSesi extends StatelessWidget {
  const _KartuSesi({
    required this.sesi,
    required this.hadir,
    required this.total,
    required this.wajah,
  });

  final SesiRow sesi;
  final int hadir;
  final int total;
  final int wajah;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final terbuka = sesi.status == 'buka';
    final latar = terbuka ? w.primaryContainer : w.surfaceContainerHighest;
    final depan = terbuka ? w.onPrimaryContainer : w.onSurface;
    final persen = total == 0 ? 0 : (hadir * 100 / total).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Card.filled(
        color: latar,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Pil(
                terbuka
                    ? 'Terbuka sejak ${formatJam(sesi.jamBuka)}'
                    : 'Ditutup'
                          '${sesi.jamTutup == null ? '' : ' ${formatJam(sesi.jamTutup!)}'}',
                icon: terbuka ? Icons.circle : Icons.lock,
                warna: terbuka ? w.primary : w.outlineVariant,
                warnaTeks: terbuka ? w.onPrimary : w.onSurface,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CincinProgres(
                    nilai: total == 0 ? 0 : hadir / total,
                    ukuran: 112,
                    tebal: 11,
                    warna: terbuka ? w.primary : w.outline,
                    warnaLatar: depan.withValues(alpha: 0.12),
                    tengah: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$hadir',
                          style: teks.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: depan,
                          ),
                        ),
                        Text(
                          'dari $total',
                          style: teks.labelMedium?.copyWith(color: depan),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$persen% hadir',
                          style: teks.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: depan,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _Stat(
                          icon: Icons.face_retouching_natural,
                          label: 'Scan wajah',
                          nilai: wajah,
                          warna: depan,
                        ),
                        _Stat(
                          icon: Icons.edit_note,
                          label: 'Manual',
                          nilai: hadir - wajah,
                          warna: depan,
                        ),
                        _Stat(
                          icon: Icons.hourglass_empty,
                          label: 'Belum hadir',
                          nilai: total - hadir,
                          warna: depan,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.label,
    required this.nilai,
    required this.warna,
  });

  final IconData icon;
  final String label;
  final int nilai;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 18, color: warna.withValues(alpha: 0.7)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: teks.bodyMedium?.copyWith(
                color: warna.withValues(alpha: 0.85),
              ),
            ),
          ),
          Text(
            '$nilai',
            style: teks.titleSmall?.copyWith(
              color: warna,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisBelum extends StatelessWidget {
  const _BarisBelum({
    required this.k,
    required this.terbuka,
    required this.onHadir,
  });

  final KehadiranJamaah k;
  final bool terbuka;
  final VoidCallback onHadir;

  @override
  Widget build(BuildContext context) {
    final j = k.jamaah;
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    return InkWell(
      onTap: terbuka ? onHadir : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
        child: Row(
          children: [
            AvatarJamaah(
              jamaah: j,
              radius: 20,
              lencana: k.punyaWajah
                  ? null
                  : LencanaBulat(
                      icon: Icons.no_photography,
                      warna: w.surfaceContainerHighest,
                      warnaIkon: w.outline,
                    ),
            ),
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
                  Text(
                    [
                      if (j.namaPanggilan != null) j.nama,
                      ?j.jenjang,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: teks.bodySmall?.copyWith(color: w.outline),
                  ),
                ],
              ),
            ),
            if (terbuka)
              FilledButton.tonalIcon(
                onPressed: onHadir,
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Hadir'),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BarisHadir extends StatelessWidget {
  const _BarisHadir({
    required this.k,
    required this.hpLain,
    required this.onLongPress,
  });

  final KehadiranJamaah k;
  final bool hpLain;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final j = k.jamaah;
    final a = k.absen!;
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final lewatWajah = a.cara == 'wajah';
    return InkWell(
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
        child: Row(
          children: [
            AvatarJamaah(
              jamaah: j,
              radius: 20,
              lencana: LencanaBulat(
                icon: lewatWajah ? Icons.check : Icons.edit,
                warna: lewatWajah ? w.primary : w.tertiary,
                warnaIkon: lewatWajah ? w.onPrimary : w.onTertiary,
              ),
            ),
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
                  if (j.namaPanggilan != null)
                    Text(
                      j.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: teks.bodySmall?.copyWith(color: w.outline),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Pil(
                          lewatWajah
                              ? 'Wajah${a.skor == null ? '' : ' ${a.skor!.toStringAsFixed(2)}'}'
                              : 'Manual',
                          icon: lewatWajah
                              ? Icons.face_retouching_natural
                              : Icons.edit_note,
                        ),
                        if (hpLain)
                          const Pil('HP lain', icon: Icons.smartphone),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Text(
              formatJam(a.jamMasuk),
              style: teks.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: w.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
