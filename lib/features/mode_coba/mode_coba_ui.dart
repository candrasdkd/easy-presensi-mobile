import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';

const _biru = Color(0xFF2563EB);

/// Spanduk di beranda untuk akun yang bukan admin (mis. penguji Play Store).
class SpandukModeCoba extends ConsumerWidget {
  const SpandukModeCoba({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(cekPeranAwalProvider);
    if (!(ref.watch(modeCobaProvider).value ?? false)) {
      return const SizedBox.shrink();
    }
    final teks = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: _biru.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => tampilkanInfoModeCoba(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                const Icon(Icons.science_outlined, color: _biru),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mode coba',
                        style: teks.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: _biru,
                        ),
                      ),
                      Text(
                        'Semua fitur bisa dicoba. Data hanya tersimpan di '
                        'HP ini, tidak dikirim ke server.',
                        style: teks.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.info_outline, color: _biru, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> tampilkanInfoModeCoba(BuildContext context) => showDialog<void>(
  context: context,
  builder: (c) => AlertDialog(
    icon: const Icon(Icons.science_outlined),
    title: const Text('Mode coba'),
    content: const Text(
      'Akun ini belum terdaftar sebagai pengurus, jadi tidak punya akses ke '
      'data jamaah di server.\n\n'
      'Semua fitur tetap bisa dicoba di HP ini: tambah jamaah, daftarkan '
      'wajah, buka sesi, scan wajah, absen manual, laporan, dan ekspor '
      'Excel. Data hanya tersimpan di HP ini dan tidak disinkronkan.\n\n'
      'Untuk dipakai sungguhan, minta pengelola menjadikan akun ini '
      'pengurus.',
    ),
    actions: [
      FilledButton(
        onPressed: () => Navigator.pop(c),
        child: const Text('Mengerti'),
      ),
    ],
  ),
);
