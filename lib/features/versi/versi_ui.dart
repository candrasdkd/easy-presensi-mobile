import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../core/versi/versi.dart';

/// Halaman app di Play Store (dibuka langsung di aplikasi Play Store).
const urlPlayStore =
    'https://play.google.com/store/apps/details?id=id.pengajian.absensi_pengajian';

/// Buka Play Store. `url_android` di server hanya dipakai kalau diisi
/// (misalnya link uji tertutup Play Console).
Future<void> bukaUpdate(BuildContext context, InfoVersi info) async {
  final url = (info.urlAndroid?.isNotEmpty ?? false)
      ? info.urlAndroid!
      : urlPlayStore;
  final ok = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Play Store tidak bisa dibuka. Update lewat Play Store.'),
      ),
    );
  }
}

/// Versi terpasang di bawah versi minimal: scan & sinkron tidak boleh jalan.
Future<void> tampilkanWajibUpdate(BuildContext context, WidgetRef ref) async {
  final info = ref.read(infoVersiProvider).value;
  if (info == null) return;
  await tampilkanUpdate(context, info);
}

/// Modal ajakan update. Kata-katanya lebih tegas kalau versi terpasang sudah
/// di bawah versi minimal.
Future<void> tampilkanUpdate(BuildContext context, InfoVersi info) {
  final wajib = info.wajibUpdate();
  final pesan = wajib
      ? 'Aplikasi ini versi $versiRilis, sedangkan minimal versi '
            '${info.minimal}. Update ke versi ${info.terbaru} supaya data '
            'absen tetap cocok dengan HP lain.'
      : 'Aplikasi ini versi $versiRilis. Update ke versi ${info.terbaru} '
            'lewat Play Store.';
  return showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.system_update_rounded),
      title: Text(wajib ? 'Wajib update dulu' : 'Versi baru tersedia'),
      content: Text(
        '$pesan'
        '${info.catatan == null ? '' : '\n\n${info.catatan}'}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Nanti'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(c);
            bukaUpdate(context, info);
          },
          child: const Text('Update'),
        ),
      ],
    ),
  );
}

/// Memunculkan modal update kalau versi terpasang lebih lama dari versi
/// terbaru di server; versi sama = tidak terjadi apa-apa.
///
/// Sekali per versi selama app terbuka, dan hanya saat [child] (beranda)
/// sedang tampil, supaya tidak memotong scan absen.
class PengingatUpdate extends ConsumerStatefulWidget {
  const PengingatUpdate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<PengingatUpdate> createState() => _PengingatUpdateState();
}

class _PengingatUpdateState extends ConsumerState<PengingatUpdate> {
  String? _sudahDiingatkan;

  void _ingatkan(InfoVersi info) {
    if (!mounted || _sudahDiingatkan == info.terbaru) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _sudahDiingatkan = info.terbaru;
    tampilkanUpdate(context, info);
  }

  @override
  Widget build(BuildContext context) {
    final info = ref.watch(infoVersiProvider).value;
    // Ikut dibangun ulang saat kembali ke beranda dari halaman lain.
    final tampil = ModalRoute.isCurrentOf(context) ?? true;
    if (tampil &&
        info != null &&
        info.adaBaru() &&
        _sudahDiingatkan != info.terbaru) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ingatkan(info));
    }
    return widget.child;
  }
}

/// Spanduk di beranda kalau ada versi baru.
class SpandukVersi extends ConsumerWidget {
  const SpandukVersi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(cekVersiAwalProvider);
    final info = ref.watch(infoVersiProvider).value;
    if (info == null || !info.adaBaru()) return const SizedBox.shrink();
    final wajib = info.wajibUpdate();
    final warna = wajib ? const Color(0xFFDC2626) : const Color(0xFF2563EB);
    final teks = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: warna.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Icon(Icons.system_update_rounded, color: warna),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wajib
                          ? 'Wajib update ke versi ${info.terbaru}'
                          : 'Versi ${info.terbaru} tersedia',
                      style: teks.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: warna,
                      ),
                    ),
                    Text(
                      info.catatan ?? 'Terpasang versi $versiRilis',
                      style: teks.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: () => bukaUpdate(context, info),
                style: FilledButton.styleFrom(
                  backgroundColor: warna,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Update'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Versi HP ini dibanding versi terbaru di server.
class KartuVersi extends ConsumerWidget {
  const KartuVersi({super.key});

  Future<void> _terbitkan(BuildContext context, WidgetRef ref) async {
    final layanan = ref.read(layananVersiProvider);
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Jadikan $versiRilis versi terbaru?'),
        content: const Text(
          'Semua HP & iPhone yang versinya lebih lama akan melihat '
          'pemberitahuan update.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Terbitkan'),
          ),
        ],
      ),
    );
    if (ya == true) await layanan.terbitkan();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final info = ref.watch(infoVersiProvider).value;
    return Card.filled(
      margin: EdgeInsets.zero,
      color: w.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Versi aplikasi', style: teks.titleSmall),
            const SizedBox(height: 6),
            Text(
              'HP ini: $versiRilis · terbaru: ${info?.terbaru ?? '-'}',
              style: teks.bodySmall?.copyWith(color: w.onSurfaceVariant),
            ),
            if (info != null && bandingkanVersi(versiRilis, info.terbaru) > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(
                  onPressed: () => _terbitkan(context, ref),
                  icon: const Icon(Icons.campaign_outlined),
                  label: Text('Terbitkan $versiRilis sebagai versi terbaru'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
