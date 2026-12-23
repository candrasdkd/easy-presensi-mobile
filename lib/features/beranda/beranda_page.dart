import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/app_database.dart';
import '../../core/format.dart';
import '../../core/supabase_client.dart';
import '../../core/ui/komponen.dart';
import '../auth/gerbang_pin.dart';
import '../jamaah/jamaah_page.dart';
import '../laporan/laporan_page.dart';
import '../pengaturan/pengaturan_page.dart';
import '../sesi/sesi_page.dart';
import '../sinkron/penanda_sinkron.dart';
import '../sinkron/keadaan_kirim.dart';
import '../sinkron/sinkron_page.dart';
import '../mode_coba/mode_coba_ui.dart';
import '../versi/versi_ui.dart';

class BerandaPage extends ConsumerWidget {
  const BerandaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesi = ref.watch(sesiTerbukaProvider).value;
    final r = ref.watch(ringkasanBerandaProvider).value;
    final modeCoba = ref.watch(modeCobaProvider).value ?? false;

    void buka(Widget Function() halaman) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => halaman()));

    Widget laporan() =>
        const GerbangPin(judul: 'Laporan', child: LaporanPage());

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(ringkasanBerandaProvider.future),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 12,
            16,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            const _Header(),
            const SizedBox(height: 20),
            const SpandukVersi(),
            const SpandukModeCoba(),
            _KartuSesi(
              sesi: sesi,
              ringkasan: r,
              onTap: () => bukaHalamanSesi(context, ref),
            ),
            const SizedBox(height: 12),
            if (r != null) ...[
              _KartuSinkron(
                r: r,
                modeCoba: modeCoba,
                onTap: () => buka(() => const SinkronPage()),
              ),
              const SizedBox(height: 12),
              _KartuOffline(
                r: r,
                modeCoba: modeCoba,
                onAmbil: () => kirimData(context, ref),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _KartuAngka(
                        ikon: Icons.groups_rounded,
                        warna: const Color(0xFF2563EB),
                        nilai: '${r.totalJamaah}',
                        label: 'Jamaah aktif',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KartuAngka(
                        ikon: Icons.face_retouching_natural,
                        warna: const Color(0xFF7C3AED),
                        nilai: '${r.jamaahBerwajah}',
                        label: 'Wajah terdaftar',
                        progres: r.totalJamaah == 0
                            ? 0
                            : r.jamaahBerwajah / r.totalJamaah,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              KartuRiwayat(
                riwayat: r.riwayat,
                totalJamaah: r.totalJamaah,
                onTap: () => buka(laporan),
              ),
            ],
            const SizedBox(height: 24),
            const _JudulBagian('Menu'),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                _Menu(
                  ikon: Icons.people_alt_rounded,
                  warna: const Color(0xFF0F766E),
                  label: 'Jamaah',
                  keterangan: 'Data & daftar wajah',
                  onTap: () => buka(
                    () =>
                        const GerbangPin(judul: 'Jamaah', child: JamaahPage()),
                  ),
                ),
                _Menu(
                  ikon: Icons.insights_rounded,
                  warna: const Color(0xFFEA580C),
                  label: 'Laporan',
                  keterangan: 'Rekap & ekspor Excel',
                  onTap: () => buka(laporan),
                ),
                _Menu(
                  ikon: Icons.cloud_sync_rounded,
                  warna: const Color(0xFF2563EB),
                  label: 'Kirim data',
                  keterangan: modeCoba || r == null
                      ? 'Ke server'
                      : r.belum.total > 0
                      ? '${r.belum.total} belum dikirim'
                      : 'Semua terkirim',
                  onTap: () => buka(() => const SinkronPage()),
                ),
                _Menu(
                  ikon: Icons.tune_rounded,
                  warna: const Color(0xFF475569),
                  label: 'Pengaturan',
                  keterangan: 'Scan, PIN, akun',
                  onTap: () => buka(
                    () => const GerbangPin(
                      judul: 'Pengaturan',
                      child: PengaturanPage(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Header

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final email = supabase.auth.currentUser?.email ?? '';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatTanggalPanjang(DateTime.now()),
                style: teks.labelLarge?.copyWith(color: w.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              // Selalu satu baris; mengecil di layar sempit.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  "Assalamu'alaikum",
                  maxLines: 1,
                  style: teks.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const ChipSinkron(),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          tooltip: 'Akun',
          onSelected: (v) async {
            if (v == 'keluar') await supabase.auth.signOut();
          },
          itemBuilder: (_) => [
            PopupMenuItem(enabled: false, child: Text(email)),
            const PopupMenuItem(value: 'keluar', child: Text('Keluar')),
          ],
          child: CircleAvatar(
            radius: 22,
            backgroundColor: w.primaryContainer,
            foregroundColor: w.onPrimaryContainer,
            child: Text(
              email.isEmpty ? '?' : email[0].toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Sesi

class _KartuSesi extends StatelessWidget {
  const _KartuSesi({
    required this.sesi,
    required this.ringkasan,
    required this.onTap,
  });

  final SesiRow? sesi;
  final RingkasanBeranda? ringkasan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final hariIni = formatTanggal(DateTime.now());
    final terbuka = sesi != null;
    final basi = terbuka && sesi!.tanggal != hariIni;
    final berjalan = terbuka && !basi;
    final hadir = ringkasan?.hadirHariIni ?? 0;
    final total = ringkasan?.totalJamaah ?? 0;
    const putih = Colors.white;
    final redup = Colors.white.withValues(alpha: 0.8);

    final (status, judul, sub, tombol, ikonTombol) = !terbuka
        ? (
            'Belum ada sesi',
            'Siap mulai pengajian?',
            'Buka sesi untuk mulai mencatat kehadiran hari ini.',
            'Buka sesi',
            Icons.play_arrow_rounded,
          )
        : basi
        ? (
            'Sesi lama belum ditutup',
            formatTanggalTeks(sesi!.tanggal),
            'Buka sesi hari ini, sesi lama akan ditutup otomatis.',
            'Buka sesi hari ini',
            Icons.play_arrow_rounded,
          )
        : (
            'Sesi berlangsung',
            '$hadir hadir',
            'dari $total jamaah · dibuka ${formatJam(sesi!.jamBuka)}',
            'Lanjut absensi',
            Icons.face_retouching_natural,
          );

    return Material(
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: basi
                ? const [Color(0xFFB45309), Color(0xFFD97706)]
                : const [Color(0xFF065F46), Color(0xFF0D9488)],
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              // Hiasan lingkaran samar.
              Positioned(
                right: -40,
                top: -50,
                child: _Bulatan(180, Colors.white.withValues(alpha: 0.07)),
              ),
              Positioned(
                right: 60,
                bottom: -80,
                child: _Bulatan(150, Colors.white.withValues(alpha: 0.05)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PilStatus(teks: status, hidup: berjalan),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                judul,
                                style:
                                    (berjalan
                                            ? teks.headlineLarge
                                            : teks.headlineSmall)
                                        ?.copyWith(
                                          color: putih,
                                          fontWeight: FontWeight.w800,
                                        ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                sub,
                                style: teks.bodyMedium?.copyWith(color: redup),
                              ),
                            ],
                          ),
                        ),
                        if (berjalan) ...[
                          const SizedBox(width: 12),
                          CincinProgres(
                            nilai: total == 0 ? 0 : hadir / total,
                            ukuran: 80,
                            tebal: 8,
                            warna: putih,
                            warnaLatar: Colors.white.withValues(alpha: 0.2),
                            tengah: Text(
                              '${total == 0 ? 0 : (hadir * 100 / total).round()}%',
                              style: teks.titleMedium?.copyWith(
                                color: putih,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: putih,
                          foregroundColor: basi
                              ? const Color(0xFF92400E)
                              : const Color(0xFF065F46),
                          minimumSize: const Size.fromHeight(52),
                          textStyle: teks.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: Icon(ikonTombol),
                        label: Text(tombol),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bulatan extends StatelessWidget {
  const _Bulatan(this.ukuran, this.warna);
  final double ukuran;
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    decoration: BoxDecoration(shape: BoxShape.circle, color: warna),
  );
}

/// Pil status di kartu sesi, dengan titik berdenyut kalau sesi berjalan.
class _PilStatus extends StatefulWidget {
  const _PilStatus({required this.teks, required this.hidup});
  final String teks;
  final bool hidup;

  @override
  State<_PilStatus> createState() => _PilStatusState();
}

class _PilStatusState extends State<_PilStatus>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.hidup) _anim.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_PilStatus old) {
    super.didUpdateWidget(old);
    if (widget.hidup && !_anim.isAnimating) {
      _anim.repeat(reverse: true);
    } else if (!widget.hidup) {
      _anim.stop();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: widget.hidup
                ? Tween(begin: 0.35, end: 1.0).animate(_anim)
                : const AlwaysStoppedAnimation(0.6),
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.hidup ? const Color(0xFF6EE7B7) : Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            widget.teks,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Sinkron

class _KartuSinkron extends ConsumerWidget {
  const _KartuSinkron({
    required this.r,
    required this.modeCoba,
    required this.onTap,
  });
  final RingkasanBeranda r;
  final bool modeCoba;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    if (modeCoba) {
      return _Kartu(
        onTap: () => tampilkanInfoModeCoba(context),
        child: Row(
          children: [
            const _IkonBulat(Icons.phone_android_rounded, Color(0xFF2563EB)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Data tersimpan di HP ini',
                    style: teks.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Mode coba · tidak dikirim ke server',
                    style: teks.bodySmall?.copyWith(color: w.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.info_outline, color: w.outline),
          ],
        ),
      );
    }
    final status =
        ref.watch(statusSinkronProvider).value ??
        ref.read(layananSinkronProvider).status;
    final k = KeadaanKirim.dari(
      status,
      belum: r.belum,
      terakhir: r.sinkronTerakhir,
    );
    final catatan = status.catatan;
    final jalan = k.jenis == JenisKirim.berjalan;
    return _Kartu(
      onTap: onTap,
      child: Row(
        children: [
          _IkonBulat(k.ikon, k.warna),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  k.judul,
                  style: teks.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  catatan.isNotEmpty
                      ? '${catatan.length} hal perlu diperhatikan · ketuk '
                            'untuk lihat'
                      : switch (k.jenis) {
                          JenisKirim.menunggu => r.belum.teks,
                          JenisKirim.gagal => 'Ketuk untuk lihat sebabnya',
                          _ => k.keterangan,
                        },
                  style: teks.bodySmall?.copyWith(
                    color: catatan.isNotEmpty
                        ? const Color(0xFFB45309)
                        : w.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (jalan)
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (k.jenis == JenisKirim.menunggu ||
              k.jenis == JenisKirim.kosong)
            FilledButton(
              onPressed: () => kirimData(context, ref),
              child: Text(k.jenis == JenisKirim.menunggu ? 'Kirim' : 'Ambil'),
            )
          else
            Icon(Icons.chevron_right, color: w.outline),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Offline

/// Apa saja yang harus sudah ada di HP supaya scan jalan tanpa internet.
class _KartuOffline extends StatefulWidget {
  const _KartuOffline({
    required this.r,
    required this.modeCoba,
    required this.onAmbil,
  });
  final RingkasanBeranda r;
  final bool modeCoba;
  final VoidCallback onAmbil;

  @override
  State<_KartuOffline> createState() => _KartuOfflineState();
}

class _KartuOfflineState extends State<_KartuOffline> {
  bool _buka = false;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final r = widget.r;
    final adaData = r.totalJamaah > 0 && r.jamaahBerwajah > 0;
    final terakhir = r.sinkronTerakhir;
    final modeCoba = widget.modeCoba;
    // Mode coba tidak pernah sinkron: data memang hanya di HP ini.
    final baru =
        modeCoba ||
        (terakhir != null &&
            DateTime.now().difference(terakhir.toLocal()) <
                const Duration(days: 1));
    final siap = adaData;
    final terbuka = _buka || !siap;
    const hijau = Color(0xFF059669);
    const kuning = Color(0xFFD97706);

    final syarat = <(bool, bool, String, String)>[
      (
        true,
        true,
        'Model pengenal wajah',
        'Sudah ada di dalam aplikasi, tidak perlu diunduh',
      ),
      (
        adaData,
        true,
        'Data jamaah & wajah',
        adaData
            ? '${r.totalJamaah} jamaah · ${r.jamaahBerwajah} berwajah tersimpan di HP'
            : modeCoba
            ? 'Belum ada. Tambah jamaah & daftarkan wajah di menu Jamaah'
            : 'Belum ada. Ambil dulu selagi ada internet',
      ),
      if (!modeCoba)
        (
          baru,
          false,
          'Data terbaru',
          baru
              ? 'Diambil ${formatRelatif(terakhir)}'
              : 'Ambil sebelum berangkat supaya wajah yang baru didaftarkan ikut',
        ),
      (
        true,
        false,
        'Absen tanpa internet',
        modeCoba
            ? 'Semua tersimpan di HP ini'
            : 'Tersimpan di HP, kirim nanti saat ada internet',
      ),
    ];

    return _Kartu(
      onTap: () => setState(() => _buka = !_buka),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IkonBulat(
                siap ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
                siap ? hijau : kuning,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      siap ? 'Siap dipakai offline' : 'Belum siap offline',
                      style: teks.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      siap
                          ? 'Scan & absen tetap jalan tanpa internet'
                          : 'Data wajah belum ada di HP ini',
                      style: teks.bodySmall?.copyWith(
                        color: w.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedRotation(
                turns: terbuka ? 0.25 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.chevron_right, color: w.outline),
              ),
            ],
          ),
          if (terbuka) ...[
            const SizedBox(height: 8),
            for (final (ok, wajib, judul, ket) in syarat)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      ok
                          ? Icons.check_circle_rounded
                          : Icons.error_outline_rounded,
                      size: 20,
                      color: ok ? hijau : (wajib ? kuning : w.outline),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            wajib ? judul : '$judul (anjuran)',
                            style: teks.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            ket,
                            style: teks.bodySmall?.copyWith(
                              color: w.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (!modeCoba && (!siap || !baru)) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: widget.onAmbil,
                  icon: const Icon(Icons.cloud_download_rounded),
                  label: Text(
                    r.belum.total > 0
                        ? 'Kirim & ambil data'
                        : 'Ambil data terbaru',
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Angka

class _KartuAngka extends StatelessWidget {
  const _KartuAngka({
    required this.ikon,
    required this.warna,
    required this.nilai,
    required this.label,
    this.progres,
  });

  final IconData ikon;
  final Color warna;
  final String nilai;
  final String label;
  final double? progres;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    return _Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IkonBulat(ikon, warna, ukuran: 36),
              const Spacer(),
              if (progres != null)
                Text(
                  '${(progres! * 100).round()}%',
                  style: teks.labelLarge?.copyWith(
                    color: warna,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            nilai,
            style: teks.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: teks.bodySmall?.copyWith(color: w.onSurfaceVariant),
          ),
          if (progres != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progres,
                minHeight: 6,
                color: warna,
                backgroundColor: warna.withValues(alpha: 0.12),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Riwayat

/// Jumlah hadir beberapa pertemuan terakhir. Bentuknya mengikuti banyaknya
/// data: grafik batang baru terbaca mulai [_minimalGrafik] pertemuan; di
/// bawah itu dipakai daftar supaya kartunya tidak terlihat kosong.
@visibleForTesting
class KartuRiwayat extends StatelessWidget {
  const KartuRiwayat({
    super.key,
    required this.riwayat,
    required this.totalJamaah,
    required this.onTap,
  });

  /// (tanggal, hadir), lama → baru.
  final List<(String, int)> riwayat;
  final int totalJamaah;
  final VoidCallback onTap;

  static const _minimalGrafik = 4;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final n = riwayat.length;
    final rata = n == 0 ? 0.0 : riwayat.fold(0, (a, e) => a + e.$2) / n;
    final teksRata = formatRata(rata);

    return _Kartu(
      // Laporan masih kosong kalau belum ada pertemuan.
      onTap: n == 0 ? null : onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kehadiran terakhir',
                      style: teks.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      switch (n) {
                        0 => 'Belum ada pertemuan',
                        1 => 'Baru 1 pertemuan',
                        _ => 'Rata-rata $teksRata orang per pertemuan',
                      },
                      style: teks.bodySmall?.copyWith(
                        color: w.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (n > 0) ...[
                Text(
                  'Laporan',
                  style: teks.labelLarge?.copyWith(color: w.primary),
                ),
                Icon(Icons.chevron_right, color: w.primary, size: 20),
              ],
            ],
          ),
          const SizedBox(height: 16),
          if (n == 0)
            const _RiwayatKosong()
          else if (n < _minimalGrafik)
            for (final (i, (tgl, hadir)) in riwayat.reversed.indexed) ...[
              if (i > 0) const SizedBox(height: 16),
              BarisPertemuan(tanggal: tgl, hadir: hadir, total: totalJamaah),
            ]
          else
            _GrafikRiwayat(riwayat),
        ],
      ),
    );
  }
}

/// Bayangan grafik, supaya terlihat apa yang nanti muncul di sini.
class _RiwayatKosong extends StatelessWidget {
  const _RiwayatKosong();

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final t in const [22.0, 34.0, 28.0, 44.0, 38.0, 54.0])
              Expanded(
                child: Center(
                  heightFactor: 1,
                  child: Container(
                    width: 32,
                    height: t,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: w.surfaceContainerHighest,
                    ),
                  ),
                ),
              ),
          ],
        ),
        Divider(height: 1, color: w.outlineVariant),
        const SizedBox(height: 12),
        Text(
          'Setelah sesi pertama dibuka, jumlah yang hadir di tiap pertemuan '
          'tampil di sini.',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: w.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _GrafikRiwayat extends StatelessWidget {
  const _GrafikRiwayat(this.data);
  final List<(String, int)> data;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    // Paling kecil 5, supaya 1 orang hadir tidak tampil setinggi penuh.
    final maks = data.fold(5, (a, e) => max(a, e.$2));
    final hariIni = formatTanggal(DateTime.now());
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (tgl, hadir) in data)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$hadir',
                    style: teks.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: hadir / maks),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => Container(
                      width: 32,
                      height: 6 + 60 * v,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: tgl == hariIni
                            ? w.primary
                            : w.primary.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Mengecil di layar sempit atau huruf besar, tidak terlipat.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _tglPendek(tgl),
                      maxLines: 1,
                      style: teks.labelSmall?.copyWith(
                        color: tgl == hariIni ? w.primary : w.onSurfaceVariant,
                        fontWeight: tgl == hariIni ? FontWeight.w700 : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

String _tglPendek(String yyyyMmDd) {
  final s = formatTanggalSingkat(yyyyMmDd); // "Sab, 5 Des"
  return s.substring(s.indexOf(',') + 2);
}

// ---------------------------------------------------------------- Menu

class _Menu extends StatelessWidget {
  const _Menu({
    required this.ikon,
    required this.warna,
    required this.label,
    required this.keterangan,
    required this.onTap,
  });

  final IconData ikon;
  final Color warna;
  final String label;
  final String keterangan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    return _Kartu(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _IkonBulat(ikon, warna, ukuran: 40),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: teks.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                keterangan,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: teks.bodySmall?.copyWith(color: w.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Umum

class _JudulBagian extends StatelessWidget {
  const _JudulBagian(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      teks,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    return Material(
      color: w.surfaceContainerLow,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}

class _IkonBulat extends StatelessWidget {
  const _IkonBulat(this.ikon, this.warna, {this.ukuran = 44});
  final IconData ikon;
  final Color warna;
  final double ukuran;

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    decoration: BoxDecoration(
      color: warna.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(ukuran * 0.32),
    ),
    child: Icon(ikon, color: warna, size: ukuran * 0.55),
  );
}
