import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/providers.dart';
import '../../core/format.dart';
import '../../core/sinkron/server_sinkron.dart';
import '../mode_coba/mode_coba_ui.dart';
import '../versi/versi_ui.dart';

String pesanGalatSinkron(Object e) {
  if (e is BentrokUnik) {
    return 'Ada jamaah yang kode atau ID sensusnya sama dengan jamaah lain '
        'di server. Coba sinkron lagi sebentar lagi; kalau masih gagal, '
        'periksa kode jamaah yang baru ditambahkan.';
  }
  if (e is PostgrestException) {
    if (e.code == '42501') {
      return 'Akun ini belum terdaftar sebagai admin di Supabase. '
          'Tambahkan user id-nya ke tabel admin.';
    }
    if (e.code == 'PGRST204' ||
        e.code == '42703' ||
        e.message.contains('updated_at')) {
      return 'Struktur database di server belum lengkap. Jalankan file SQL '
          'terbaru (…_sinkron.sql) di Supabase SQL Editor.';
    }
    return 'Server menolak data: ${e.message}';
  }
  if (e is AuthException) {
    return 'Login sudah kedaluwarsa. Keluar lalu login lagi.';
  }
  if (galatJaringan(e)) return 'Tidak ada internet. Coba lagi saat ada sinyal.';
  return 'Gagal sinkron: $e';
}

/// Galat karena internet tidak jalan (bukan karena server menolak).
bool galatJaringan(Object e) {
  final s = e.toString();
  return s.contains('SocketException') ||
      s.contains('ClientException') ||
      s.contains('TimeoutException') ||
      s.contains('Failed host lookup') ||
      s.contains('Connection');
}

const _labelTabel = {
  'jamaah': 'Jamaah',
  'wajah': 'Sampel wajah',
  'sesi': 'Sesi',
  'absensi': 'Absensi',
};

class SinkronPage extends ConsumerStatefulWidget {
  const SinkronPage({super.key});

  @override
  ConsumerState<SinkronPage> createState() => _SinkronPageState();
}

class _SinkronPageState extends ConsumerState<SinkronPage> {
  Future<void> _sinkron() async {
    if (ref.read(infoVersiProvider).value?.wajibUpdate() ?? false) {
      await tampilkanWajibUpdate(context, ref);
      return;
    }
    // Akun bukan admin tidak punya akses ke server. Cek ulang dulu, siapa
    // tahu akun ini baru saja dijadikan pengurus.
    if (ref.read(modeCobaProvider).value ?? false) {
      await ref.read(layananPeranProvider).perbarui();
      if (!mounted) return;
      if (await ref.read(layananPeranProvider).modeCoba()) {
        if (mounted) await tampilkanInfoModeCoba(context);
        return;
      }
    }
    // Unduh otomatis dan tombol ini lewat satu jalur: kalau unduhan
    // otomatis sedang berjalan, tombol menunggu itu selesai lalu mengirim.
    try {
      await ref.read(layananSinkronProvider).sinkron();
      HapticFeedback.mediumImpact();
    } catch (e, st) {
      // Ditampilkan dari status di bawah.
      debugPrint('Sinkron gagal: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ringkasan = ref.watch(ringkasanBerandaProvider).value;
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;
    final status =
        ref.watch(statusSinkronProvider).value ??
        ref.read(layananSinkronProvider).status;
    final jalan = status.berjalan;
    final galat = jalan ? null : status.galat;
    final hasil = jalan || galat != null ? null : status.hasil;
    final selesai = status.selesai;

    return Scaffold(
      appBar: AppBar(title: const Text('Sinkron & upload')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${ringkasan?.belumUpload ?? '-'}',
                          style: teks.headlineMedium,
                        ),
                        const Text('Belum terupload'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          ringkasan?.sinkronTerakhir == null
                              ? 'Belum'
                              : formatJam(ringkasan!.sinkronTerakhir!),
                          style: teks.headlineMedium,
                        ),
                        Text(
                          ringkasan?.sinkronTerakhir == null
                              ? 'Pernah sinkron'
                              : formatTanggalPanjang(
                                  ringkasan!.sinkronTerakhir!,
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: jalan ? null : _sinkron,
            icon: jalan
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            label: Text(
              jalan ? (status.kabar ?? 'Sinkron…') : 'Sinkron sekarang',
              style: const TextStyle(fontSize: 17),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
          ),
          const SizedBox(height: 16),
          if (galat != null)
            Card(
              color: warna.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.cloud_off),
                title: const Text('Sinkron gagal'),
                subtitle: Text(
                  '${pesanGalatSinkron(galat)}\n\nData di HP aman. Tekan '
                  'Sinkron sekarang untuk mencoba lagi.',
                ),
              ),
            ),
          if (status.catatan.isNotEmpty)
            Card(
              color: warna.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Perlu diperhatikan', style: teks.titleSmall),
                    const SizedBox(height: 4),
                    for (final c in status.catatan)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, right: 8),
                        child: Text('• $c'),
                      ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: ref
                            .read(layananSinkronProvider)
                            .bersihkanCatatan,
                        child: const Text('Sudah dibaca'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (hasil != null)
            Card(
              color: warna.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.cloud_done),
                        const SizedBox(width: 8),
                        Text(
                          [
                            hasil.kirim
                                ? 'Sinkron berhasil'
                                : 'Data diperbarui',
                            if (selesai != null) formatJam(selesai),
                          ].join(' · '),
                          style: teks.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Table(
                      columnWidths: const {0: FlexColumnWidth(2)},
                      children: [
                        TableRow(
                          children: [
                            const SizedBox(),
                            if (hasil.kirim)
                              Text('Terkirim', style: teks.labelMedium),
                            Text('Diterima', style: teks.labelMedium),
                          ],
                        ),
                        for (final t in _labelTabel.keys)
                          TableRow(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Text(_labelTabel[t]!),
                              ),
                              if (hasil.kirim)
                                Text('${hasil.terkirim[t] ?? 0}'),
                              Text('${hasil.diterima[t] ?? 0}'),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          const DaftarPerangkat(),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kapan sinkron?', style: teks.titleSmall),
                  const SizedBox(height: 6),
                  const Text(
                    '• Data dari server (jamaah, wajah, absensi dari HP '
                    'lain, versi app) diunduh otomatis selama aplikasi '
                    'terbuka dan ada internet: saat dibuka, saat internet '
                    'tersambung lagi, dan tiap 5 menit.\n'
                    '• Absen dan data baru dari HP ini tersimpan di HP, dan '
                    'baru dikirim ke server saat tombol di atas ditekan.\n'
                    '• Absen tetap bisa tanpa internet.',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Satu orang hanya tercatat sekali per tanggal walau '
                    'di-scan di dua HP; yang dipakai catatan yang lebih dulu '
                    'sampai di server.',
                    style: teks.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
