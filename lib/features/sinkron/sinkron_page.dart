import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/app_database.dart';
import '../../core/format.dart';
import '../../core/sinkron/sinkron.dart';
import '../mode_coba/mode_coba_ui.dart';
import '../versi/versi_ui.dart';
import 'keadaan_kirim.dart';

/// Kirim data HP ini ke server, sekalian mengambil yang terbaru. Satu-satunya
/// jalan dari semua tombol Kirim / Ambil. Kegagalan tampil lewat
/// [KeadaanKirim], keberhasilan lewat pesan singkat.
Future<void> kirimData(BuildContext context, WidgetRef ref) async {
  if (ref.read(infoVersiProvider).value?.wajibUpdate() ?? false) {
    await tampilkanWajibUpdate(context, ref);
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  final db = ref.read(databaseProvider);
  final layanan = ref.read(layananSinkronProvider);
  // Akun bukan admin tidak punya akses ke server. Cek ulang dulu, siapa
  // tahu akun ini baru saja dijadikan pengurus.
  if (ref.read(modeCobaProvider).value ?? false) {
    final peran = ref.read(layananPeranProvider);
    await peran.perbarui();
    if (await peran.modeCoba()) {
      if (context.mounted) await tampilkanInfoModeCoba(context);
      return;
    }
  }
  final belum = await db.hitungBelumTerkirim();
  // Unduh otomatis dan tombol ini lewat satu jalur: kalau unduhan
  // otomatis sedang berjalan, tombol menunggu itu selesai lalu mengirim.
  try {
    await layanan.sinkron();
  } catch (e, st) {
    debugPrint('Kirim data gagal: $e\n$st');
    return;
  }
  HapticFeedback.mediumImpact();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          belum.total == 0
              ? 'Data sudah yang terbaru'
              : 'Terkirim: ${belum.teks}',
        ),
      ),
    );
}

class SinkronPage extends ConsumerStatefulWidget {
  const SinkronPage({super.key, this.langsungKirim = false});

  /// Mulai mengirim begitu halaman terbuka (mis. setelah tutup sesi).
  final bool langsungKirim;

  @override
  ConsumerState<SinkronPage> createState() => _SinkronPageState();
}

class _SinkronPageState extends ConsumerState<SinkronPage> {
  @override
  void initState() {
    super.initState();
    if (widget.langsungKirim) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(kirimData(context, ref));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(ringkasanBerandaProvider).value;
    final modeCoba = ref.watch(modeCobaProvider).value ?? false;
    final status =
        ref.watch(statusSinkronProvider).value ??
        ref.read(layananSinkronProvider).status;
    final hasil = status.hasil;

    return Scaffold(
      appBar: AppBar(title: const Text('Kirim data')),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                KartuKirim(
                  keadaan: modeCoba
                      ? const KeadaanKirim(
                          JenisKirim.offline,
                          'Mode coba',
                          'Akun ini belum terdaftar sebagai pengurus, jadi '
                              'data hanya tersimpan di HP ini.',
                          tombol: 'Cek lagi',
                        )
                      : KeadaanKirim.dari(
                          status,
                          belum: r.belum,
                          terakhir: r.sinkronTerakhir,
                        ),
                  belum: modeCoba ? const BelumTerkirim() : r.belum,
                  onTekan: () => kirimData(context, ref),
                ),
                if (status.catatan.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _KartuCatatan(
                    catatan: status.catatan,
                    onDibaca: ref.read(layananSinkronProvider).bersihkanCatatan,
                  ),
                ],
                if (!modeCoba) ...[
                  const SizedBox(height: 12),
                  _KartuArah(
                    kirimTerakhir: r.kirimTerakhir,
                    ambilTerakhir: status.selesai ?? r.sinkronTerakhir,
                  ),
                ],
                const SizedBox(height: 12),
                _KartuLipat(hasil: hasil),
              ],
            ),
    );
  }
}

/// Status, rincian yang belum terkirim, dan satu tombol.
@visibleForTesting
class KartuKirim extends StatelessWidget {
  const KartuKirim({
    super.key,
    required this.keadaan,
    required this.belum,
    required this.onTekan,
  });

  final KeadaanKirim keadaan;
  final BelumTerkirim belum;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final k = keadaan;
    final jalan = k.jenis == JenisKirim.berjalan;
    const ukuranTombol = Size.fromHeight(56);
    const gayaTombol = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      decoration: BoxDecoration(
        color: k.warna.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: k.warna.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(k.ikon, size: 38, color: k.warna),
          ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Column(
              children: [
                Text(
                  k.judul,
                  textAlign: TextAlign.center,
                  style: teks.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  k.keterangan,
                  textAlign: TextAlign.center,
                  style: teks.bodyLarge?.copyWith(color: w.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (belum.total > 0) ...[
            const SizedBox(height: 20),
            Material(
              color: w.surface,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (final (ikon, label, n) in [
                      (Icons.how_to_reg_outlined, 'Absen', belum.absensi),
                      (
                        Icons.face_retouching_natural,
                        'Wajah jamaah',
                        belum.wajah,
                      ),
                      (Icons.person_outline, 'Data jamaah', belum.jamaah),
                      (Icons.event_outlined, 'Sesi pengajian', belum.sesi),
                    ])
                      if (n > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              Icon(ikon, size: 22, color: w.onSurfaceVariant),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(label, style: teks.bodyLarge),
                              ),
                              Text(
                                '$n',
                                style: teks.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
          if (jalan) ...[
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(minHeight: 6, color: k.warna),
            ),
            const SizedBox(height: 8),
          ],
          if (k.tombol != null) ...[
            const SizedBox(height: 20),
            if (k.utama)
              FilledButton.icon(
                onPressed: onTekan,
                style: FilledButton.styleFrom(minimumSize: ukuranTombol),
                icon: Icon(switch (k.jenis) {
                  JenisKirim.menunggu => Icons.send_rounded,
                  JenisKirim.kosong => Icons.download_rounded,
                  _ => Icons.refresh_rounded,
                }),
                label: Text(k.tombol!, style: gayaTombol),
              )
            else
              OutlinedButton.icon(
                onPressed: onTekan,
                style: OutlinedButton.styleFrom(minimumSize: ukuranTombol),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(k.tombol!, style: gayaTombol),
              ),
          ],
        ],
      ),
    );
  }
}

class _KartuCatatan extends StatelessWidget {
  const _KartuCatatan({required this.catatan, required this.onDibaca});
  final List<String> catatan;
  final VoidCallback onDibaca;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Perlu diperhatikan', style: teks.titleSmall),
            const SizedBox(height: 4),
            for (final c in catatan)
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: Text('• $c'),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onDibaca,
                child: const Text('Sudah dibaca'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dua arah data: mana yang harus ditekan, mana yang jalan sendiri.
class _KartuArah extends StatelessWidget {
  const _KartuArah({required this.kirimTerakhir, required this.ambilTerakhir});
  final DateTime? kirimTerakhir;
  final DateTime? ambilTerakhir;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _baris(
            context,
            Icons.arrow_upward_rounded,
            'Kirim ke server',
            'Tekan tombol',
            'Absen, wajah, dan jamaah dari HP ini. '
                '${kirimTerakhir == null ? '' : 'Terakhir ${formatRelatif(kirimTerakhir)}.'}',
          ),
          const Divider(height: 28),
          _baris(
            context,
            Icons.arrow_downward_rounded,
            'Ambil dari server',
            'Otomatis',
            'Data dari HP lain, tiap 5 menit kalau ada internet. '
                '${ambilTerakhir == null ? '' : 'Terakhir ${formatRelatif(ambilTerakhir)}.'}',
          ),
        ],
      ),
    ),
  );

  Widget _baris(
    BuildContext context,
    IconData ikon,
    String judul,
    String cara,
    String ket,
  ) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: w.secondaryContainer,
          foregroundColor: w.onSecondaryContainer,
          child: Icon(ikon, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    judul,
                    style: teks.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: w.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(cara, style: teks.labelSmall),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                ket.trim(),
                style: teks.bodyMedium?.copyWith(color: w.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

const _labelTabel = {
  'absensi': 'Absen',
  'wajah': 'Sampel wajah',
  'jamaah': 'Data jamaah',
  'sesi': 'Sesi',
};

/// Hal yang jarang dibutuhkan: rincian angka dan tanya jawab.
class _KartuLipat extends StatelessWidget {
  const _KartuLipat({required this.hasil});
  final HasilSinkron? hasil;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final h = hasil;
    Widget tanya(String t, String j) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t,
            style: teks.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(j),
        ],
      ),
    );
    return Card.filled(
      margin: EdgeInsets.zero,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ExpansionTile(
            shape: const Border(),
            leading: const Icon(Icons.help_outline),
            title: const Text('Tanya jawab'),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tanya(
                'Kapan harus kirim?',
                'Setiap selesai pengajian, saat ada internet.',
              ),
              tanya(
                'Kalau tidak ada internet?',
                'Absen tetap bisa. Datanya aman di HP ini, kirim nanti kalau '
                    'sudah ada internet.',
              ),
              tanya(
                'Kalau orang yang sama discan di dua HP?',
                'Tetap tercatat sekali per tanggal. Yang dipakai catatan yang '
                    'lebih dulu sampai di server.',
              ),
            ],
          ),
          if (h != null)
            ExpansionTile(
              shape: const Border(),
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(
                h.kirim ? 'Rincian kirim terakhir' : 'Rincian ambil terakhir',
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Table(
                  columnWidths: const {0: FlexColumnWidth(2)},
                  children: [
                    TableRow(
                      children: [
                        const SizedBox(),
                        if (h.kirim) Text('Dikirim', style: teks.labelMedium),
                        Text('Diambil', style: teks.labelMedium),
                      ],
                    ),
                    for (final t in _labelTabel.keys)
                      TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(_labelTabel[t]!),
                          ),
                          if (h.kirim) Text('${h.terkirim[t] ?? 0}'),
                          Text('${h.diterima[t] ?? 0}'),
                        ],
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
