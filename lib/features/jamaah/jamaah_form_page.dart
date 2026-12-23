import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/app_database.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/face/face_embedder.dart';
import '../../core/face/face_scan_controller.dart';
import '../wajah/baris_pratinjau.dart';
import 'scan_wajah_jamaah.dart';

/// Tambah ([idJamaah] null) atau ubah jamaah, termasuk data wajahnya.
/// Wajah baru baru tersimpan ke database saat "Simpan" ditekan.
class JamaahFormPage extends ConsumerStatefulWidget {
  const JamaahFormPage({super.key, this.idJamaah});
  final String? idJamaah;

  @override
  ConsumerState<JamaahFormPage> createState() => _JamaahFormPageState();
}

class _JamaahFormPageState extends ConsumerState<JamaahFormPage> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _panggilan = TextEditingController();
  final _noHp = TextEditingController();
  final _kode = TextEditingController();
  final _kelompok = TextEditingController();
  final _jenjang = TextEditingController();
  String? _jk;
  bool _setuju = false;

  bool _memuat = true;
  bool _menyimpan = false;
  int _wajahTersimpan = 0;

  /// Sampel hasil pendaftaran saja (tanpa yang dipelajari otomatis).
  int _sampelDaftar = 0;
  List<SidikWajah>? _wajahBaru;

  /// [_wajahBaru] ditambahkan ke wajah lama, bukan menggantikannya.
  bool _tambahan = false;
  bool _hapusWajahLama = false;
  String? _galatKode;

  bool get _ubah => widget.idJamaah != null;
  AppDatabase get _db => ref.read(databaseProvider);

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final id = widget.idJamaah;
    if (id != null) {
      final j = await _db.ambilJamaah(id);
      final w = await _db.wajahAktif(id);
      if (j != null) {
        _nama.text = j.nama;
        _panggilan.text = j.namaPanggilan ?? '';
        _noHp.text = j.noHp ?? '';
        _kode.text = j.kode ?? '';
        _kelompok.text = j.kelompok ?? '';
        _jenjang.text = j.jenjang ?? '';
        _jk = j.jenisKelamin;
        _setuju = j.setujuBiometrik;
        _wajahTersimpan = w.length;
        _sampelDaftar = w.where((x) => x.sumber == 'daftar').length;
      }
    }
    if (mounted) setState(() => _memuat = false);
  }

  @override
  void dispose() {
    _nama.dispose();
    _panggilan.dispose();
    _noHp.dispose();
    _kode.dispose();
    _kelompok.dispose();
    _jenjang.dispose();
    super.dispose();
  }

  /// Jumlah sampel wajah setelah disimpan nanti.
  int get _wajahNanti =>
      _wajahBaru?.length ?? (_hapusWajahLama || !_setuju ? 0 : _wajahTersimpan);

  /// [tambah] = simpan di samping wajah lama (tempat/cahaya lain).
  Future<void> _daftarkanWajah({required bool tambah}) async {
    final nama = _nama.text.trim();
    if (nama.isEmpty) {
      _form.currentState!.validate();
      return;
    }
    FocusScope.of(context).unfocus();
    final hasil = await scanWajahJamaah(
      context,
      _db,
      nama: nama,
      idJamaah: widget.idJamaah,
      tambah: tambah,
    );
    if (hasil == null || !mounted) return;
    setState(() {
      _wajahBaru = hasil;
      _tambahan = tambah;
      _hapusWajahLama = false;
    });
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    if (_ubah && !_setuju && _wajahTersimpan > 0) {
      final ya = await _konfirmasi(
        'Cabut persetujuan?',
        'Tanpa persetujuan, data wajah ${_nama.text.trim()} akan dihapus dan '
            'dia harus diabsen manual.',
        'Hapus wajah',
      );
      if (!ya) return;
    }
    setState(() {
      _menyimpan = true;
      _galatKode = null;
    });
    try {
      final id = await _db.simpanJamaah(
        id: widget.idJamaah,
        nama: _nama.text,
        namaPanggilan: _panggilan.text,
        jenisKelamin: _jk,
        noHp: _noHp.text,
        kode: _kode.text,
        kelompok: _kelompok.text,
        jenjang: _jenjang.text,
        setujuBiometrik: _setuju,
      );
      if (_setuju && _wajahBaru != null) {
        final simpan = _tambahan ? _db.tambahWajah : _db.gantiWajah;
        await simpan(id, [
          for (final s in _wajahBaru!) s.embedding,
        ], versiModel: FaceEmbedder.versiModel);
      } else if (!_setuju || _hapusWajahLama) {
        await _db.hapusWajah(id);
      }
      if (!mounted) return;
      final nama = _nama.text.trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _wajahNanti == 0
                ? '$nama tersimpan (belum ada wajah)'
                : '$nama tersimpan',
          ),
        ),
      );
      Navigator.of(context).pop();
    } on KodeSudahDipakai catch (e) {
      setState(() {
        _menyimpan = false;
        _galatKode = 'Kode ${e.kode} sudah dipakai jamaah lain';
      });
    }
  }

  Future<void> _hapusJamaah() async {
    final ya = await _konfirmasi(
      'Hapus ${_nama.text.trim()}?',
      'Data jamaah dan wajahnya dihapus dari HP ini, lalu dari server saat '
          'data dikirim. Riwayat absensi yang sudah ada tetap tersimpan.',
      'Hapus',
    );
    if (!ya) return;
    await _db.hapusJamaah(widget.idJamaah!);
    if (mounted) Navigator.of(context).pop();
  }

  Future<bool> _konfirmasi(String judul, String isi, String aksi) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(judul),
          content: Text(isi),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(c).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(c, true),
              child: Text(aksi),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_ubah ? 'Ubah jamaah' : 'Tambah jamaah'),
        actions: [
          if (_ubah && !_memuat)
            IconButton(
              tooltip: 'Hapus jamaah',
              icon: const Icon(Icons.delete_outline),
              onPressed: _menyimpan ? null : _hapusJamaah,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _memuat || _menyimpan ? null : _simpan,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: _menyimpan
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Simpan'),
          ),
        ),
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  TextFormField(
                    controller: _nama,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama lengkap *',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Isi nama minimal 2 huruf'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _panggilan,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama panggilan',
                      helperText: 'Ditampilkan saat scan absensi',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Jenis kelamin', style: teks.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    emptySelectionAllowed: true,
                    segments: const [
                      ButtonSegment(value: 'L', label: Text('Laki-laki')),
                      ButtonSegment(value: 'P', label: Text('Perempuan')),
                    ],
                    selected: {?_jk},
                    onSelectionChanged: (s) =>
                        setState(() => _jk = s.isEmpty ? null : s.first),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _kelompok,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Kelompok',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _jenjang,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Jenjang',
                            hintText: 'mis. Dewasa',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _noHp,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'No HP (opsional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _kode,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) {
                      if (_galatKode != null) setState(() => _galatKode = null);
                    },
                    decoration: InputDecoration(
                      labelText: 'Kode / no anggota (opsional)',
                      helperText: 'Untuk mencari cepat & absen manual',
                      errorText: _galatKode,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 24),
                  KartuWajah(
                    setuju: _setuju,
                    onSetuju: (v) => setState(() => _setuju = v),
                    wajahTersimpan: _hapusWajahLama ? 0 : _wajahTersimpan,
                    penuh: _sampelDaftar >= maksSampelDaftar,
                    wajahBaru: _wajahBaru,
                    tambahan: _tambahan,
                    onDaftar: _daftarkanWajah,
                    onHapus: () => setState(() {
                      if (_wajahBaru != null) {
                        _wajahBaru = null;
                        _tambahan = false;
                      } else {
                        _hapusWajahLama = true;
                      }
                    }),
                  ),
                ],
              ),
            ),
    );
  }
}

@visibleForTesting
class KartuWajah extends StatelessWidget {
  const KartuWajah({
    super.key,
    required this.setuju,
    required this.onSetuju,
    required this.wajahTersimpan,
    this.penuh = false,
    required this.wajahBaru,
    this.tambahan = false,
    required this.onDaftar,
    required this.onHapus,
  });

  final bool setuju;
  final ValueChanged<bool> onSetuju;
  final int wajahTersimpan;

  /// Sampel pendaftaran sudah [maksSampelDaftar]: menambah lagi membuang
  /// yang paling lama.
  final bool penuh;
  final List<SidikWajah>? wajahBaru;

  /// [wajahBaru] menambah wajah lama, bukan menggantikannya.
  final bool tambahan;
  final void Function({required bool tambah}) onDaftar;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;
    final adaWajah = wajahBaru != null || wajahTersimpan > 0;
    final bisaTambah = wajahBaru == null && wajahTersimpan > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Data wajah', style: teks.titleMedium),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: setuju,
              onChanged: (v) => onSetuju(v ?? false),
              title: const Text(
                'Jamaah setuju data wajahnya dipakai untuk absensi',
              ),
              subtitle: const Text(
                'Yang disimpan hanya kode angka dari wajah, bukan foto. '
                'Bisa dicabut kapan saja dan datanya langsung dihapus.',
              ),
            ),
            const SizedBox(height: 8),
            if (!setuju)
              Text(
                adaWajah
                    ? 'Data wajah akan dihapus saat disimpan.'
                    : 'Tanpa persetujuan, jamaah ini diabsen manual.',
                style: teks.bodySmall?.copyWith(color: warna.error),
              )
            else ...[
              if (wajahBaru != null) ...[
                BarisPratinjau(
                  [for (final s in wajahBaru!) s.pratinjauJpg],
                  ukuran: 56,
                  jarak: 8,
                  tengah: false,
                ),
                const SizedBox(height: 8),
                Text(
                  '${wajahBaru!.length} sampel baru '
                  '${wajahTersimpan == 0
                      ? '· tersimpan'
                      : tambahan
                      ? 'ditambahkan ke wajah lama'
                      : 'menggantikan semua wajah lama'} '
                  'saat kamu tekan Simpan. Foto ini tidak disimpan.',
                  style: teks.bodySmall,
                ),
              ] else
                Row(
                  children: [
                    Icon(
                      wajahTersimpan > 0
                          ? Icons.check_circle
                          : Icons.info_outline,
                      size: 20,
                      color: wajahTersimpan > 0 ? warna.primary : warna.outline,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        wajahTersimpan > 0
                            ? 'Wajah terdaftar ($wajahTersimpan sampel)'
                            : 'Wajah belum didaftarkan',
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              if (bisaTambah) ...[
                Text(
                  'Sering tidak dikenali di tempat lain? Tambah wajah di '
                  'tempat itu. '
                  '${penuh ? 'Sampel sudah penuh, jadi yang paling lama diganti.' : 'Wajah lama tetap dipakai.'}',
                  style: teks.bodySmall,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () => onDaftar(tambah: true),
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: const Text('Tambah wajah'),
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Row(
                children: [
                  Expanded(
                    child: bisaTambah
                        ? OutlinedButton.icon(
                            onPressed: () => onDaftar(tambah: false),
                            icon: const Icon(Icons.restart_alt),
                            label: const Text('Daftar ulang dari awal'),
                          )
                        : FilledButton.tonalIcon(
                            onPressed: () => onDaftar(tambah: tambahan),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: Text(
                              adaWajah ? 'Scan ulang' : 'Daftarkan wajah',
                            ),
                          ),
                  ),
                  if (adaWajah) ...[
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: 'Hapus data wajah',
                      onPressed: onHapus,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
