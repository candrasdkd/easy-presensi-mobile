import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cocokkan_wajah_page.dart';
import '../../core/face/face_scan_controller.dart';
import '../wajah/daftar_wajah_page.dart';
import 'data_uji.dart';

/// Halaman awal uji scan wajah: isi nama & pengaturan dulu,
/// lalu masuk ke kamera layar penuh.
class UjiScanPage extends ConsumerStatefulWidget {
  const UjiScanPage({super.key});

  @override
  ConsumerState<UjiScanPage> createState() => _UjiScanPageState();
}

class _UjiScanPageState extends ConsumerState<UjiScanPage> {
  final _nama = TextEditingController();

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _daftarkan() async {
    final nama = _nama.text.trim();
    if (nama.isEmpty) return;
    FocusScope.of(context).unfocus();
    final sidik = await Navigator.of(context).push<List<SidikWajah>>(
      MaterialPageRoute(
        builder: (_) => DaftarWajahPage(
          nama: nama,
          wajibKedip: ref.read(pengaturanUjiProvider).wajibKedip,
        ),
      ),
    );
    if (sidik != null && sidik.isNotEmpty && mounted) {
      ref.read(sampelUjiProvider.notifier).ganti(nama, [
        for (final s in sidik)
          SampelUji(
            nama: nama,
            embedding: s.embedding,
            pratinjau: s.pratinjauJpg,
          ),
      ]);
      _nama.clear();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Wajah $nama terdaftar')));
    }
  }

  void _cocokkan() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const CocokkanWajahPage()));

  @override
  Widget build(BuildContext context) {
    final sampel = ref.watch(sampelUjiProvider);
    final perNama = sampel.perNama;
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Uji scan wajah')),
      body: ListView(
        // Android 15+ menggambar di bawah bar navigasi: beri ruang ekstra.
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Card(
            color: warna.secondaryContainer,
            child: const ListTile(
              leading: Icon(Icons.science_outlined),
              title: Text('Mode uji coba'),
              subtitle: Text(
                'Untuk mencoba scan dan menyetel ambang. Data hanya tersimpan '
                'sementara dan hilang saat aplikasi ditutup.',
              ),
            ),
          ),
          const SizedBox(height: 20),

          Text('Daftarkan wajah', style: teks.titleMedium),
          const SizedBox(height: 8),
          ValueListenableBuilder(
            valueListenable: _nama,
            builder: (context, nilai, _) {
              final nama = nilai.text.trim();
              final sudahAda = perNama.containsKey(nama);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nama,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => _daftarkan(),
                    decoration: InputDecoration(
                      labelText: 'Nama',
                      hintText: 'mis. Ahmad Fauzi',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.person_outline),
                      helperText: sudahAda
                          ? 'Nama ini sudah terdaftar; sampel lama akan diganti'
                          : 'Kamera akan memandu: lurus, toleh kiri, toleh kanan',
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: nama.isEmpty ? null : _daftarkan,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Mulai daftarkan'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 28),

          Text('Cocokkan wajah', style: teks.titleMedium),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: sampel.isEmpty ? null : _cocokkan,
            icon: const Icon(Icons.face_retouching_natural),
            label: Text(
              sampel.isEmpty
                  ? 'Daftarkan minimal 1 wajah dulu'
                  : 'Mulai cocokkan',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          const SizedBox(height: 28),

          Row(
            children: [
              Expanded(
                child: Text(
                  'Wajah terdaftar (${perNama.length})',
                  style: teks.titleMedium,
                ),
              ),
              if (perNama.isNotEmpty)
                TextButton(
                  onPressed: () => _konfirmasiHapusSemua(context),
                  child: const Text('Hapus semua'),
                ),
            ],
          ),
          if (perNama.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Belum ada wajah terdaftar.',
                style: teks.bodyMedium?.copyWith(color: warna.outline),
              ),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final e in perNama.entries)
                    ListTile(
                      leading: CircleAvatar(
                        backgroundImage: MemoryImage(e.value.first.pratinjau),
                      ),
                      title: Text(e.key),
                      subtitle: Text('${e.value.length} sampel'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Hapus',
                        onPressed: () =>
                            ref.read(sampelUjiProvider.notifier).hapus(e.key),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 28),

          Text('Pengaturan', style: teks.titleMedium),
          const SizedBox(height: 8),
          const _KartuPengaturan(),
        ],
      ),
    );
  }

  Future<void> _konfirmasiHapusSemua(BuildContext context) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus semua wajah uji?'),
        content: const Text('Semua sampel uji di memori akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya == true) ref.read(sampelUjiProvider.notifier).hapusSemua();
  }
}

class _KartuPengaturan extends ConsumerWidget {
  const _KartuPengaturan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final atur = ref.watch(pengaturanUjiProvider);
    final ubah = ref.read(pengaturanUjiProvider.notifier).ubah;
    final teks = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: const Text('Wajib kedip'),
              subtitle: const Text('Mencegah absen memakai foto'),
              value: atur.wajibKedip,
              onChanged: (v) => ubah((p) => p.copyWith(wajibKedip: v)),
            ),
            SwitchListTile(
              title: const Text('Tampilkan skor detail'),
              subtitle: const Text('Skor 3 kandidat teratas & waktu proses'),
              value: atur.tampilkanDetail,
              onChanged: (v) => ubah((p) => p.copyWith(tampilkanDetail: v)),
            ),
            const Divider(),
            _Penggeser(
              judul: 'Ambang kemiripan',
              keterangan:
                  'Skor minimal supaya dianggap orang yang sama. '
                  'Naikkan kalau sering salah orang, turunkan kalau sering '
                  'tidak dikenali.',
              nilai: atur.ambang,
              min: 0.30,
              maks: 0.95,
              onChanged: (v) => ubah((p) => p.copyWith(ambang: v)),
            ),
            _Penggeser(
              judul: 'Selisih minimal',
              keterangan:
                  'Kandidat pertama harus unggul sejauh ini dari yang '
                  'kedua. Mencegah tertukar dengan orang yang mirip.',
              nilai: atur.selisih,
              min: 0,
              maks: 0.30,
              onChanged: (v) => ubah((p) => p.copyWith(selisih: v)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Perubahan langsung berlaku, termasuk pada hasil scan yang '
                'sedang tampil.',
                style: teks.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Penggeser extends StatelessWidget {
  const _Penggeser({
    required this.judul,
    required this.keterangan,
    required this.nilai,
    required this.min,
    required this.maks,
    required this.onChanged,
  });

  final String judul;
  final String keterangan;
  final double nilai;
  final double min;
  final double maks;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(judul, style: teks.titleSmall)),
              Text(nilai.toStringAsFixed(2), style: teks.titleSmall),
            ],
          ),
          Text(keterangan, style: teks.bodySmall),
          Slider(
            value: nilai,
            min: min,
            max: maks,
            divisions: ((maks - min) * 100).round(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
