import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/app_database.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/layar.dart';
import '../../core/security/pin.dart';
import '../../core/suara.dart';
import '../../core/supabase_client.dart';
import '../../core/versi/versi.dart';
import '../easysabil/easysabil_ui.dart';
import '../sinkron/sinkron_page.dart';
import '../uji_scan/uji_scan_page.dart';
import '../versi/versi_ui.dart';

/// Nilai pengaturan scan yang bisa diubah dari halaman ini.
class _NilaiScan {
  const _NilaiScan(this.ambang, this.batasIdle);
  final double ambang;
  final int batasIdle;
}

final _nilaiScanProvider = StreamProvider<_NilaiScan>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .pantauTabel({db.pengaturan})
      .asyncMap(
        (_) async =>
            _NilaiScan(await db.ambangSkor(), await db.batasIdleDetik()),
      );
});

final _versiProvider = FutureProvider<String?>((_) => versiAplikasi());

const _pilihanIdle = [15, 30, 60, 120, 0];

String _teksIdle(int d) => switch (d) {
  0 => 'Tidak pernah',
  < 60 => '$d detik',
  _ => '${d ~/ 60} menit',
};

class PengaturanPage extends ConsumerWidget {
  const PengaturanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(databaseProvider);
    final kedip = ref.watch(wajibKedipProvider).value ?? false;
    final suara = ref.watch(suaraAbsenProvider).value ?? true;
    final scan = ref.watch(_nilaiScanProvider).value;
    final ringkas = ref.watch(ringkasanBerandaProvider).value;
    final jamaah = ref.watch(_jamaahProvider).value;
    final versi = ref.watch(_versiProvider).value;
    final emailEs = ref.watch(emailEasySabilProvider).value;
    final email = supabase.auth.currentUser?.email ?? '-';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverAppBar.medium(title: Text('Pengaturan')),
          SliverList.list(
            children: [
              const _Judul('Scan wajah'),
              _Kartu(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.remove_red_eye_outlined),
                    title: const Text('Wajib kedip'),
                    subtitle: const Text(
                      'Jamaah harus berkedip dulu, supaya foto di HP '
                      'tidak bisa dipakai absen. Scan jadi sedikit lebih lama.',
                    ),
                    value: kedip,
                    onChanged: db.aturWajibKedip,
                  ),
                  const Divider(height: 1, indent: 56),
                  SwitchListTile(
                    secondary: const Icon(Icons.volume_up_outlined),
                    title: const Text('Suara saat absen'),
                    subtitle: const Text(
                      'Nada berbeda untuk berhasil dan gagal. Atur besarnya '
                      'dengan tombol volume HP.',
                    ),
                    value: suara,
                    onChanged: (v) {
                      db.aturSuaraAbsen(v);
                      if (v) putarSuara(SuaraAbsen.berhasil);
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  if (scan != null) _AturAmbang(ambang: scan.ambang),
                  const Divider(height: 1, indent: 56),
                  if (scan != null) _AturIdle(detik: scan.batasIdle),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.science_outlined),
                    title: const Text('Uji scan wajah'),
                    subtitle: const Text(
                      'Lihat skor kemiripan untuk menentukan ketelitian',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const UjiScanPage()),
                    ),
                  ),
                ],
              ),
              const _Judul('Keamanan'),
              _Kartu(
                children: [
                  ListTile(
                    leading: const Icon(Icons.pin_outlined),
                    title: const Text('Ganti PIN admin'),
                    subtitle: const Text('PIN hanya tersimpan di HP ini'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _gantiPin(context, ref),
                  ),
                ],
              ),
              const _Judul('Data di HP ini'),
              _Kartu(
                children: [
                  ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text('Jamaah'),
                    subtitle: Text(
                      jamaah == null
                          ? '…'
                          : '${jamaah.$1} jamaah aktif · '
                                '${jamaah.$2} sudah daftar wajah',
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.cloud_upload_outlined),
                    title: const Text('Kirim data'),
                    subtitle: Text(
                      ringkas == null
                          ? '…'
                          : ringkas.belum.total == 0
                          ? 'Semua sudah terkirim'
                          : '${ringkas.belum.total} belum dikirim · '
                                '${ringkas.belum.teks}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SinkronPage()),
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.smartphone),
                    title: const Text('ID HP'),
                    subtitle: Text(
                      ringkas?.idHp ?? '…',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    trailing: const Icon(Icons.copy, size: 20),
                    onTap: ringkas == null
                        ? null
                        : () {
                            Clipboard.setData(
                              ClipboardData(text: ringkas.idHp),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('ID HP disalin')),
                            );
                          },
                  ),
                ],
              ),
              const _Judul('EasySabil'),
              _Kartu(
                children: [
                  if (emailEs == null)
                    ListTile(
                      leading: const Icon(Icons.link),
                      title: const Text('Hubungkan akun EasySabil'),
                      subtitle: const Text(
                        'Supaya kehadiran bisa dikirim ke absensi EasySabil '
                        'dari menu Laporan',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => loginEasySabil(context, ref),
                    )
                  else ...[
                    ListTile(
                      leading: const Icon(Icons.link),
                      title: const Text('Terhubung ke EasySabil'),
                      subtitle: Text(emailEs),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.link_off),
                      title: const Text('Putuskan EasySabil'),
                      onTap: () async {
                        await ref.read(layananEasySabilProvider).keluar();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('EasySabil diputuskan dari HP ini'),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
              const _Judul('Akun'),
              _Kartu(
                children: [
                  ListTile(
                    leading: const Icon(Icons.account_circle_outlined),
                    title: const Text('Masuk sebagai'),
                    subtitle: Text(email),
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: Icon(
                      Icons.logout,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      'Keluar',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    subtitle: const Text(
                      'Data absensi di HP tetap aman dan tidak terhapus',
                    ),
                    onTap: () => _keluar(context, ringkas?.belum.total ?? 0),
                  ),
                ],
              ),
              const _Judul('Tentang'),
              _Kartu(
                children: [
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('Absensi Pengajian'),
                    subtitle: Text(
                      'Versi $versiRilis${versi != null && versi != versiRilis ? ' ($versi)' : ''}',
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  const ListTile(
                    leading: Icon(Icons.privacy_tip_outlined),
                    title: Text('Privasi'),
                    subtitle: Text(
                      'Yang disimpan hanya angka sidik wajah, bukan foto. '
                      'Data jamaah hanya bisa diakses admin yang login.',
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: KartuVersi(),
              ),
              SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _keluar(BuildContext context, int belum) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.logout),
        title: const Text('Keluar dari akun?'),
        content: Text(
          belum > 0
              ? 'Masih ada $belum data yang belum dikirim. Data itu tetap '
                    'tersimpan di HP dan bisa dikirim setelah login lagi.'
              : 'Untuk memakai aplikasi lagi, perlu login dengan email admin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ya != true) return;
    await supabase.auth.signOut();
    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _gantiPin(BuildContext context, WidgetRef ref) async {
    final baru = await showDialog<String>(
      context: context,
      builder: (_) => const _DialogGantiPin(),
    );
    if (baru == null) return;
    await ref.read(pinServiceProvider).atur(baru);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PIN admin sudah diganti')));
    }
  }
}

final _jamaahProvider = StreamProvider<(int, int)>(
  (ref) => ref
      .watch(databaseProvider)
      .pantauJamaah()
      .map((l) => (l.length, l.where((j) => j.jumlahWajah > 0).length)),
);

class _AturAmbang extends ConsumerStatefulWidget {
  const _AturAmbang({required this.ambang});
  final double ambang;

  @override
  ConsumerState<_AturAmbang> createState() => _AturAmbangState();
}

class _AturAmbangState extends ConsumerState<_AturAmbang> {
  /// Posisi geseran yang belum terbaca lagi dari database.
  double? _geser;

  @override
  void didUpdateWidget(_AturAmbang lama) {
    super.didUpdateWidget(lama);
    if (widget.ambang != lama.ambang) _geser = null;
  }

  String _label(double v) => v < 0.70
      ? 'Longgar'
      : v < 0.80
      ? 'Normal'
      : 'Ketat';

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    final v = _geser ?? widget.ambang;
    final bawaan = (v - BawaanPengaturan.ambangSkor).abs() < 0.001;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune, color: w.onSurfaceVariant),
              const SizedBox(width: 16),
              Expanded(child: Text('Ketelitian', style: teks.bodyLarge)),
              Text(
                '${_label(v)} · ${v.toStringAsFixed(2)}',
                style: teks.labelLarge?.copyWith(color: w.primary),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Slider(
                  value: v,
                  min: 0.60,
                  max: 0.90,
                  divisions: 30,
                  label: v.toStringAsFixed(2),
                  onChanged: (x) => setState(() => _geser = x),
                  onChangeEnd: (x) => ref
                      .read(databaseProvider)
                      .simpanPengaturan(
                        KunciPengaturan.ambangSkor,
                        x.toStringAsFixed(2),
                      ),
                ),
                Text(
                  'Makin ketat, makin kecil kemungkinan salah orang, tapi '
                  'jamaah kadang perlu scan ulang. Bawaan 0.75.',
                  style: teks.bodySmall?.copyWith(color: w.onSurfaceVariant),
                ),
                if (!bawaan)
                  TextButton(
                    onPressed: () => ref
                        .read(databaseProvider)
                        .simpanPengaturan(
                          KunciPengaturan.ambangSkor,
                          BawaanPengaturan.ambangSkor.toStringAsFixed(2),
                        ),
                    child: const Text('Kembalikan ke bawaan'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AturIdle extends ConsumerWidget {
  const _AturIdle({required this.detik});
  final int detik;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: const Icon(Icons.bedtime_outlined),
      title: const Text('Kamera istirahat setelah'),
      subtitle: const Text(
        'Tanpa wajah selama waktu ini, layar scan berganti ke tombol '
        '"Klik Untuk Absensi" supaya hemat baterai',
      ),
      trailing: Text(
        _teksIdle(detik),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      onTap: () async {
        final pilih = await showModalBottomSheet<int>(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: RadioGroup<int>(
              groupValue: detik,
              onChanged: (v) => Navigator.pop(c, v),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final d in _pilihanIdle)
                    RadioListTile<int>(value: d, title: Text(_teksIdle(d))),
                ],
              ),
            ),
          ),
        );
        if (pilih == null) return;
        await ref
            .read(databaseProvider)
            .simpanPengaturan(KunciPengaturan.batasIdle, '$pilih');
      },
    );
  }
}

class _DialogGantiPin extends StatefulWidget {
  const _DialogGantiPin();

  @override
  State<_DialogGantiPin> createState() => _DialogGantiPinState();
}

class _DialogGantiPinState extends State<_DialogGantiPin> {
  final _form = GlobalKey<FormState>();
  final _pin = TextEditingController();
  final _ulang = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    _ulang.dispose();
    super.dispose();
  }

  InputDecoration _dekorasi(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
    counterText: '',
  );

  @override
  Widget build(BuildContext context) {
    final angka = [FilteringTextInputFormatter.digitsOnly];
    return AlertDialog(
      title: const Text('PIN admin baru'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _pin,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: panjangPin,
              inputFormatters: angka,
              decoration: _dekorasi('PIN baru ($panjangPin digit)'),
              validator: (v) => formatPinValid(v ?? '')
                  ? null
                  : 'PIN harus $panjangPin digit angka',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ulang,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: panjangPin,
              inputFormatters: angka,
              decoration: _dekorasi('Ulangi PIN baru'),
              validator: (v) => v == _pin.text ? null : 'PIN tidak sama',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, _pin.text);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 20, 16, 8),
    child: Text(
      teks,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Card.filled(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Column(children: children),
    ),
  );
}
