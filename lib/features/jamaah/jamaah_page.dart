import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/ui/komponen.dart';
import 'impor_jamaah_page.dart';
import 'jamaah_form_page.dart';
import 'scan_wajah_jamaah.dart';

final daftarJamaahProvider = StreamProvider<List<JamaahDenganWajah>>(
  (ref) => ref.watch(databaseProvider).pantauJamaah(),
);

enum _Wajah { semua, belum, sudah }

/// Daftar jamaah di HP ini: cari, saring, impor Excel, scan wajah cepat.
class JamaahPage extends ConsumerStatefulWidget {
  const JamaahPage({super.key});

  @override
  ConsumerState<JamaahPage> createState() => _JamaahPageState();
}

class _JamaahPageState extends ConsumerState<JamaahPage> {
  String _cari = '';
  _Wajah _wajah = _Wajah.semua;
  String? _jenjang;
  List<JamaahDenganWajah> _tampil = const [];

  void _buka([String? id]) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => JamaahFormPage(idJamaah: id)));

  void _impor() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const ImporJamaahPage()));

  /// Scan wajah jamaah [j], lalu tawarkan lanjut ke jamaah berikutnya
  /// (di daftar yang sedang tampil) yang belum punya wajah.
  Future<void> _scanCepat(JamaahDenganWajah j) async {
    final urutan = _tampil;
    final ok = await scanCepatJamaah(
      context,
      ref.read(databaseProvider),
      j.jamaah,
    );
    if (!ok || !mounted) return;

    final i = urutan.indexWhere((x) => x.jamaah.id == j.jamaah.id);
    final berikut = urutan
        .skip(i + 1)
        .where((x) => x.jumlahWajah == 0)
        .firstOrNull;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Wajah ${j.jamaah.namaTampil} tersimpan'),
        duration: const Duration(seconds: 6),
        action: berikut == null
            ? null
            : SnackBarAction(
                label: 'Lanjut: ${_namaPendek(berikut.jamaah.namaTampil)}',
                onPressed: () => _scanCepat(berikut),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(daftarJamaahProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _buka,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat: $e')),
        data: (data) {
          final appBar = SliverAppBar.medium(
            title: const Text('Jamaah'),
            actions: [
              IconButton(
                tooltip: 'Impor dari Excel',
                icon: const Icon(Icons.upload_file),
                onPressed: _impor,
              ),
            ],
          );
          if (data.isEmpty) {
            return CustomScrollView(
              slivers: [
                appBar,
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _Kosong(onImpor: _impor, onTambah: _buka),
                ),
              ],
            );
          }

          final semua = [...data]
            ..sort((a, b) => a.jamaah.kunciUrut.compareTo(b.jamaah.kunciUrut));
          final sudah = semua.where((j) => j.jumlahWajah > 0).length;
          final belum = semua.length - sudah;
          final daftarJenjang = {
            for (final j in semua) ?j.jamaah.jenjang,
          }.toList()..sort();
          final q = _cari.toLowerCase();
          _tampil = semua.where((j) {
            if (_wajah == _Wajah.belum && j.jumlahWajah > 0) return false;
            if (_wajah == _Wajah.sudah && j.jumlahWajah == 0) return false;
            if (_jenjang != null && j.jamaah.jenjang != _jenjang) return false;
            if (q.isEmpty) return true;
            return [
              j.jamaah.nama,
              j.jamaah.namaPanggilan,
              j.jamaah.kode,
              j.jamaah.kelompok,
            ].any((s) => s?.toLowerCase().contains(q) ?? false);
          }).toList();
          final item = kelompokkanPerHuruf(_tampil, (j) => j.jamaah.hurufAwal);
          final berikutBelum =
              (_tampil.where((j) => j.jumlahWajah == 0).firstOrNull) ??
              semua.where((j) => j.jumlahWajah == 0).firstOrNull;

          return CustomScrollView(
            slivers: [
              appBar,
              SliverToBoxAdapter(
                child: _KartuRingkas(
                  total: semua.length,
                  sudah: sudah,
                  laki: semua.where((j) => j.jamaah.jenisKelamin == 'L').length,
                  perempuan: semua
                      .where((j) => j.jamaah.jenisKelamin == 'P')
                      .length,
                  onLanjut: berikutBelum == null
                      ? null
                      : () => _scanCepat(berikutBelum),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: HeaderTetap(
                  tinggi: 116,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: SearchBar(
                          hintText: 'Cari nama, kelompok, kode',
                          leading: const Icon(Icons.search),
                          elevation: const WidgetStatePropertyAll(0),
                          constraints: const BoxConstraints(minHeight: 48),
                          onChanged: (v) => setState(() => _cari = v.trim()),
                        ),
                      ),
                      SizedBox(
                        height: 56,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            _chip(
                              'Belum wajah · $belum',
                              _wajah == _Wajah.belum,
                              (v) => _wajah = v ? _Wajah.belum : _Wajah.semua,
                              icon: Icons.no_photography_outlined,
                            ),
                            _chip(
                              'Sudah wajah · $sudah',
                              _wajah == _Wajah.sudah,
                              (v) => _wajah = v ? _Wajah.sudah : _Wajah.semua,
                              icon: Icons.face_retouching_natural,
                            ),
                            if (daftarJenjang.isNotEmpty)
                              const VerticalDivider(
                                indent: 14,
                                endIndent: 14,
                                width: 16,
                              ),
                            for (final jj in daftarJenjang)
                              _chip(
                                jj,
                                _jenjang == jj,
                                (v) => _jenjang = v ? jj : null,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_tampil.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: PesanKosong(
                    icon: Icons.search_off,
                    teks: 'Tidak ada yang cocok',
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: Text(
                      _tampil.length == semua.length
                          ? '${semua.length} jamaah'
                          : '${_tampil.length} dari ${semua.length} jamaah',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ),
                SliverList.builder(
                  itemCount: item.length,
                  itemBuilder: (_, i) => switch (item[i]) {
                    final String h => JudulHuruf(h),
                    final JamaahDenganWajah j => _Baris(
                      data: j,
                      onTap: () => _buka(j.jamaah.id),
                      onScan: () => _scanCepat(j),
                    ),
                    _ => const SizedBox.shrink(),
                  },
                ),
              ],
              SliverPadding(
                padding: EdgeInsets.only(
                  bottom: 96 + MediaQuery.paddingOf(context).bottom,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(
    String label,
    bool pilih,
    void Function(bool) ubah, {
    IconData? icon,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Center(
      child: FilterChip(
        avatar: icon == null || pilih ? null : Icon(icon, size: 18),
        label: Text(label),
        selected: pilih,
        onSelected: (v) => setState(() => ubah(v)),
      ),
    ),
  );
}

class _KartuRingkas extends StatelessWidget {
  const _KartuRingkas({
    required this.total,
    required this.sudah,
    required this.laki,
    required this.perempuan,
    required this.onLanjut,
  });

  final int total;
  final int sudah;
  final int laki;
  final int perempuan;
  final VoidCallback? onLanjut;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final persen = total == 0 ? 0 : (sudah * 100 / total).round();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Card.filled(
        color: w.surfaceContainerLow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CincinProgres(
                    nilai: total == 0 ? 0 : sudah / total,
                    ukuran: 72,
                    tebal: 8,
                    tengah: Text(
                      '$persen%',
                      style: teks.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '$sudah',
                                style: teks.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(
                                text: ' / $total',
                                style: teks.titleMedium,
                              ),
                            ],
                          ),
                        ),
                        Text('wajah sudah terdaftar', style: teks.bodyMedium),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Pil(
                              'L $laki',
                              warna: w.secondaryContainer,
                              warnaTeks: w.onSecondaryContainer,
                            ),
                            Pil(
                              'P $perempuan',
                              warna: w.tertiaryContainer,
                              warnaTeks: w.onTertiaryContainer,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (onLanjut != null) ...[
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  onPressed: onLanjut,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text('Lanjut daftar wajah · ${total - sudah} lagi'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.data, required this.onTap, required this.onScan});
  final JamaahDenganWajah data;
  final VoidCallback onTap;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final j = data.jamaah;
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final adaWajah = data.jumlahWajah > 0;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
        child: Row(
          children: [
            AvatarJamaah(
              jamaah: j,
              lencana: adaWajah
                  ? LencanaBulat(
                      icon: Icons.check,
                      warna: w.primary,
                      warnaIkon: w.onPrimary,
                    )
                  : null,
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
                  if (j.jenjang != null || j.kelompok != null || j.kode != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (j.jenjang != null) Pil(j.jenjang!),
                          if (j.kelompok != null) Pil(j.kelompok!),
                          if (j.kode != null) Pil('#${j.kode}'),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            adaWajah
                ? Icon(Icons.chevron_right, color: w.outline)
                : IconButton.filledTonal(
                    tooltip: 'Scan wajah sekarang',
                    onPressed: onScan,
                    icon: const Icon(Icons.camera_alt_outlined),
                  ),
          ],
        ),
      ),
    );
  }
}

/// Nama pendek untuk tombol: kata pertama setelah gelar.
String _namaPendek(String nama) => tanpaGelar(nama).split(RegExp(r'\s+')).first;

class _Kosong extends StatelessWidget {
  const _Kosong({required this.onImpor, required this.onTambah});
  final VoidCallback onImpor;
  final VoidCallback onTambah;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.groups_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text('Belum ada jamaah', style: teks.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Impor data dari Excel sekaligus, lalu daftarkan wajah '
              'satu per satu.',
              textAlign: TextAlign.center,
              style: teks.bodyMedium,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onImpor,
              icon: const Icon(Icons.upload_file),
              label: const Text('Impor dari Excel'),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: onTambah, child: const Text('Tambah manual')),
          ],
        ),
      ),
    );
  }
}
