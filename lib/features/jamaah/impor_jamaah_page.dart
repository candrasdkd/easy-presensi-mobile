import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/impor/baca_tabel.dart';
import '../../core/impor/impor_jamaah.dart';
import '../../core/impor/pilih_berkas.dart';

/// Impor banyak jamaah sekaligus dari file Excel (.xlsx) atau CSV.
/// Alurnya: pilih file → pratinjau (baru / berubah / sama / dilewati) → impor.
class ImporJamaahPage extends ConsumerStatefulWidget {
  const ImporJamaahPage({super.key});

  @override
  ConsumerState<ImporJamaahPage> createState() => _ImporJamaahPageState();
}

class _ImporJamaahPageState extends ConsumerState<ImporJamaahPage> {
  bool _sibuk = false;
  String? _namaFile;
  String? _galat;
  HasilBacaImpor? _hasil;
  PetaJamaah _sudahAda = PetaJamaah.kosong;

  Future<void> _pilihFile() async {
    final BerkasDipilih f;
    try {
      final dipilih = await pilihBerkas();
      if (dipilih == null || !mounted) return;
      f = dipilih;
    } on PlatformException catch (e) {
      debugPrint('Pemilih file gagal: $e');
      setState(() => _galat = 'Gagal membuka file: ${e.message}');
      return;
    }
    setState(() {
      _sibuk = true;
      _galat = null;
      _hasil = null;
      _namaFile = f.nama;
    });
    try {
      final hasil = await bacaJamaahDiIsolate(f.nama, f.isi);
      final peta = await ref.read(databaseProvider).petaJamaahAktif();
      if (!mounted) return;
      setState(() {
        _hasil = hasil;
        _sudahAda = peta;
        _sibuk = false;
        if (hasil.jamaah.isEmpty) _galat = 'Tidak ada data jamaah di file ini';
      });
    } catch (e, st) {
      debugPrint('Impor jamaah gagal: $e\n$st');
      if (!mounted) return;
      setState(() {
        _sibuk = false;
        _galat = switch (e) {
          FormatTidakDikenal() || KolomNamaTidakAda() => e.toString(),
          _ => 'File tidak bisa dibaca: $e',
        };
      });
    }
  }

  Future<void> _impor() async {
    final hasil = _hasil!;
    setState(() => _sibuk = true);
    final r = await ref.read(databaseProvider).imporJamaah(hasil.jamaah);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.check_circle_outline),
        title: const Text('Impor selesai'),
        content: Text(
          [
            '${r.baru} jamaah baru ditambahkan.',
            if (r.diperbarui > 0)
              '${r.diperbarui} jamaah yang sudah ada diperbarui.',
            if (r.sama > 0) '${r.sama} jamaah sudah ada dan tidak berubah.',
            if (r.kodeDiabaikan > 0)
              '${r.kodeDiabaikan} kode tidak diisi karena sudah dipakai jamaah lain.',
            '\nLanjutkan dengan mendaftarkan wajah: buka filter '
                '"Belum ada wajah" lalu ketuk ikon kamera.',
          ].join('\n'),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Oke'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    final siap = hasil != null && hasil.jamaah.isNotEmpty;
    final status = siap
        ? [for (final b in hasil.jamaah) statusBarisImpor(b, _sudahAda)]
        : const <StatusBarisImpor>[];
    final jumlahBaru = status.where((s) => s == StatusBarisImpor.baru).length;
    final jumlahBerubah = status
        .where((s) => s == StatusBarisImpor.berubah)
        .length;
    final adaPerubahan = jumlahBaru + jumlahBerubah > 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Impor dari Excel')),
      bottomNavigationBar: siap
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _sibuk || !adaPerubahan ? null : _impor,
                  icon: const Icon(Icons.download_done),
                  label: Text(
                    !adaPerubahan
                        ? 'Semua sudah ada, tidak ada perubahan'
                        : [
                            if (jumlahBaru > 0) 'Tambah $jumlahBaru',
                            if (jumlahBerubah > 0) 'perbarui $jumlahBerubah',
                          ].join(', '),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            )
          : null,
      body: _sibuk && hasil == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (hasil == null) const _Petunjuk(),
                if (hasil == null &&
                    ref
                            .watch(ringkasanBerandaProvider)
                            .value
                            ?.sinkronTerakhir ==
                        null)
                  Card(
                    color: Theme.of(context).colorScheme.tertiaryContainer,
                    child: const ListTile(
                      leading: Icon(Icons.sync_problem),
                      title: Text('HP ini belum mengambil data server'),
                      subtitle: Text(
                        'Kalau data jamaah sudah pernah diimpor di HP lain, '
                        'ambil dulu dari beranda supaya tidak terdobel.',
                      ),
                    ),
                  ),
                if (_galat != null)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: ListTile(
                      leading: const Icon(Icons.error_outline),
                      title: Text(_galat!),
                    ),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _sibuk ? null : _pilihFile,
                  icon: const Icon(Icons.upload_file),
                  label: Text(hasil == null ? 'Pilih file' : 'Ganti file'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
                if (siap) ...[
                  const SizedBox(height: 16),
                  _Ringkasan(
                    namaFile: _namaFile!,
                    hasil: hasil,
                    sudahAda: _sudahAda,
                  ),
                ],
              ],
            ),
    );
  }
}

class _Petunjuk extends StatelessWidget {
  const _Petunjuk();

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Format file', style: teks.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'File Excel (.xlsx) atau CSV. Baris pertama berisi judul '
              'kolom. Kolom yang dikenali:',
            ),
            const SizedBox(height: 8),
            const Text(
              '• Nama / Nama Asli (wajib)\n'
              '• Gender / Jenis Kelamin (Laki-laki / Perempuan / L / P)\n'
              '• Kelompok\n'
              '• Jenjang\n'
              '• No HP\n'
              '• Kode / No Anggota',
            ),
            const SizedBox(height: 8),
            Text(
              'Nama yang sudah ada di HP tidak ditambah lagi: hanya '
              'diperbarui kalau isinya berubah. '
              'File yang sama aman diimpor ulang.',
              style: teks.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Ringkasan extends StatelessWidget {
  const _Ringkasan({
    required this.namaFile,
    required this.hasil,
    required this.sudahAda,
  });

  final String namaFile;
  final HasilBacaImpor hasil;
  final PetaJamaah sudahAda;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;
    StatusBarisImpor st(BarisJamaah b) => statusBarisImpor(b, sudahAda);
    int hitung(StatusBarisImpor s) =>
        hasil.jamaah.where((b) => st(b) == s).length;
    final baru = hitung(StatusBarisImpor.baru);
    final berubah = hitung(StatusBarisImpor.berubah);
    final sama = hitung(StatusBarisImpor.sama);
    final urut = [...hasil.jamaah]
      ..sort((a, b) => st(a).index.compareTo(st(b).index));
    String label(StatusBarisImpor s) => switch (s) {
      StatusBarisImpor.baru => 'Baru',
      StatusBarisImpor.berubah => 'Berubah',
      StatusBarisImpor.sama => 'Sudah ada',
    };
    Color warnaStatus(StatusBarisImpor s) => switch (s) {
      StatusBarisImpor.baru => warna.primary,
      StatusBarisImpor.berubah => warna.tertiary,
      StatusBarisImpor.sama => warna.outline,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(namaFile, style: teks.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in hasil.kolomDikenali.entries)
              Chip(
                avatar: const Icon(Icons.check, size: 16),
                label: Text('${labelKolom[e.key]} ← ${e.value}'),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _Angka(baru, 'baru', warna.primary),
            _Angka(berubah, 'berubah', warna.tertiary),
            _Angka(sama, 'sudah ada', warna.outline),
            _Angka(hasil.dilewati.length, 'dilewati', warna.error),
          ],
        ),
        if (hasil.dilewati.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('Baris yang dilewati (${hasil.dilewati.length})'),
            children: [
              for (final d in hasil.dilewati)
                ListTile(
                  dense: true,
                  leading: Text('#${d.nomorBaris}'),
                  title: Text(d.alasan),
                ),
            ],
          ),
        const SizedBox(height: 12),
        Text('Pratinjau', style: teks.titleSmall),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final b in urut.take(50))
                ListTile(
                  dense: true,
                  title: Text(b.nama),
                  subtitle: Text(
                    [
                      if (b.jenisKelamin != null)
                        b.jenisKelamin == 'L' ? 'Laki-laki' : 'Perempuan',
                      ?b.jenjang,
                      ?b.kelompok,
                    ].join(' · '),
                  ),
                  trailing: Text(
                    label(st(b)),
                    style: teks.labelSmall?.copyWith(color: warnaStatus(st(b))),
                  ),
                ),
              if (hasil.jamaah.length > 50)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '…dan ${hasil.jamaah.length - 50} lainnya',
                    style: teks.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka(this.nilai, this.label, this.warna);
  final int nilai;
  final String label;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            '$nilai',
            style: teks.headlineMedium?.copyWith(
              color: warna,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(label, style: teks.bodySmall),
        ],
      ),
    );
  }
}
