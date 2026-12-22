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
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.system_update_rounded),
      title: const Text('Wajib update dulu'),
      content: Text(
        'Aplikasi ini versi $versiRilis, sedangkan minimal versi '
        '${info.minimal}. Update ke versi ${info.terbaru} supaya data '
        'absen tetap cocok dengan HP lain.'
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

/// Daftar HP & browser beserta versinya (dari laporan saat sinkron).
class DaftarPerangkat extends ConsumerStatefulWidget {
  const DaftarPerangkat({super.key});

  @override
  ConsumerState<DaftarPerangkat> createState() => _DaftarPerangkatState();
}

class _DaftarPerangkatState extends ConsumerState<DaftarPerangkat> {
  late Future<(List<Perangkat>, String)> _muat = _ambil();

  Future<(List<Perangkat>, String)> _ambil() async {
    final layanan = ref.read(layananVersiProvider);
    await layanan.perbarui();
    return (
      await layanan.daftarPerangkat(),
      await ref.read(databaseProvider).idHp(),
    );
  }

  Future<void> _terbitkan() async {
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
    if (ya != true) return;
    await ref.read(layananVersiProvider).terbitkan();
    setState(() => _muat = _ambil());
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final info = ref.watch(infoVersiProvider).value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Versi perangkat', style: teks.titleSmall),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: () => setState(() => _muat = _ambil()),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            Text(
              'HP ini: $versiRilis · terbaru: ${info?.terbaru ?? '-'}',
              style: teks.bodySmall?.copyWith(color: w.onSurfaceVariant),
            ),
            if (info != null && bandingkanVersi(versiRilis, info.terbaru) > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(
                  onPressed: _terbitkan,
                  icon: const Icon(Icons.campaign_outlined),
                  label: Text('Terbitkan $versiRilis sebagai versi terbaru'),
                ),
              ),
            FutureBuilder(
              future: _muat,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Daftar perangkat butuh internet (dan tabel perangkat '
                      'di Supabase).',
                    ),
                  );
                }
                final data = snap.data;
                if (data == null) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final (daftar, idHp) = data;
                return Column(
                  children: [
                    for (final p in daftar)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          p.platform == 'web'
                              ? Icons.phone_iphone_rounded
                              : Icons.phone_android_rounded,
                        ),
                        title: Text(
                          '${p.platform == 'web' ? 'Web' : 'Android'}'
                          '${p.keterangan == null ? '' : ' · ${p.keterangan}'}'
                          '${p.idHp == idHp ? ' (HP ini)' : ''}',
                        ),
                        subtitle: Text(
                          'Aktif ${_tanggal(p.terakhirAktif)} · '
                          '${p.idHp.substring(0, p.idHp.length.clamp(0, 12))}',
                        ),
                        trailing: _Lencana(
                          versi: p.versi,
                          lama:
                              info != null &&
                              bandingkanVersi(p.versi, info.terbaru) < 0,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _tanggal(DateTime t) {
  final l = t.toLocal();
  final d = DateTime.now().difference(l);
  if (d.inMinutes < 60) return 'baru saja';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  return '${l.day}/${l.month}/${l.year}';
}

class _Lencana extends StatelessWidget {
  const _Lencana({required this.versi, required this.lama});
  final String versi;
  final bool lama;

  @override
  Widget build(BuildContext context) {
    final warna = lama ? const Color(0xFFD97706) : const Color(0xFF059669);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        lama ? '$versi · lama' : versi,
        style: TextStyle(color: warna, fontWeight: FontWeight.w700),
      ),
    );
  }
}
