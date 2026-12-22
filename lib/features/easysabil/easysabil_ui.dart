import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/easysabil/easysabil.dart';
import '../../core/easysabil/layanan_easysabil.dart';
import '../../core/format.dart';

/// Dialog login pengurus EasySabil. True = berhasil.
Future<bool> loginEasySabil(BuildContext context, WidgetRef ref) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => const _DialogLogin(),
  );
  return ok ?? false;
}

/// Kirim kehadiran [tanggal] ke EasySabil: minta login kalau perlu,
/// konfirmasi, lalu tampilkan hasil per kelompok.
Future<void> kirimKeEasySabil(
  BuildContext context,
  WidgetRef ref,
  String tanggal,
) async {
  final layanan = ref.read(layananEasySabilProvider);
  if (!layanan.terkonfigurasi) {
    _info(context, 'Konfigurasi EasySabil belum ada di aplikasi ini');
    return;
  }
  if (await layanan.akun() == null) {
    if (!context.mounted || !await loginEasySabil(context, ref)) return;
  }
  if (!context.mounted) return;
  final akun = await layanan.akun();
  final terakhir = await layanan.terakhirTerkirim(tanggal);
  if (!context.mounted) return;

  final ya = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.cloud_upload_outlined),
      title: const Text('Kirim ke EasySabil?'),
      content: Text(
        'Kehadiran ${formatTanggalTeks(tanggal)} akan diisi "Hadir" di '
        'absensi EasySabil, per kelompok.\n\n'
        'Status Hadir/Izin/Sakit yang sudah diisi pengurus tidak diubah; '
        'hanya yang kosong atau Alfa yang diisi.\n\n'
        'Sebagai: ${akun?.email ?? '-'}'
        '${terakhir == null ? '' : '\nTerakhir dikirim ${formatJam(terakhir)}, ${formatTanggalPanjang(terakhir)}'}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Kirim'),
        ),
      ],
    ),
  );
  if (ya != true || !context.mounted) return;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Mengirim ke EasySabil…')),
          ],
        ),
      ),
    ),
  );
  RingkasanKirim? hasil;
  String? galat;
  try {
    hasil = await layanan.kirim(tanggal);
  } on GagalEasySabil catch (e) {
    galat = e.pesan;
  } catch (e) {
    galat = 'Gagal mengirim: $e';
  }
  if (!context.mounted) return;
  Navigator.of(context).pop();
  await showDialog<void>(
    context: context,
    builder: (c) => _DialogHasil(hasil: hasil, galat: galat),
  );
}

void _info(BuildContext context, String pesan) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));

class _DialogHasil extends StatelessWidget {
  const _DialogHasil({this.hasil, this.galat});
  final RingkasanKirim? hasil;
  final String? galat;

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final h = hasil;
    final berhasil = galat == null && h != null && !h.adaGalat;
    return AlertDialog(
      icon: Icon(
        berhasil ? Icons.check_circle : Icons.error_outline,
        color: berhasil ? const Color(0xFF059669) : w.error,
      ),
      title: Text(
        galat != null
            ? 'Gagal mengirim'
            : berhasil
            ? 'Terkirim ke EasySabil'
            : 'Sebagian gagal',
      ),
      content: galat != null
          ? Text(galat!)
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (h!.perKelompok.isEmpty)
                    const Text('Tidak ada jamaah hadir yang bisa dikirim.'),
                  for (final k in h.perKelompok)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        k.galat == null ? Icons.check : Icons.close,
                        color: k.galat == null
                            ? const Color(0xFF059669)
                            : w.error,
                      ),
                      title: Text(k.kelompok, style: teks.titleSmall),
                      subtitle: Text(
                        k.galat ??
                            '${k.diisi} diisi Hadir'
                                '${k.dilewati > 0 ? ' · ${k.dilewati} sudah ada' : ''}',
                      ),
                    ),
                  if (h.tanpaIdSensus > 0 || h.tanpaKelompok > 0) ...[
                    const Divider(),
                    Text(
                      '${[if (h.tanpaIdSensus > 0) '${h.tanpaIdSensus} jamaah tidak punya ID sensus', if (h.tanpaKelompok > 0) '${h.tanpaKelompok} jamaah tidak punya kelompok'].join(' dan ')}, jadi tidak dikirim. Impor ulang Excel '
                      'sensus supaya datanya lengkap.',
                      style: teks.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}

class _DialogLogin extends ConsumerStatefulWidget {
  const _DialogLogin();

  @override
  ConsumerState<_DialogLogin> createState() => _DialogLoginState();
}

class _DialogLoginState extends ConsumerState<_DialogLogin> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _proses = false;
  bool _lihat = false;
  String? _galat;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _galat = 'Isi email dan password');
      return;
    }
    setState(() {
      _proses = true;
      _galat = null;
    });
    try {
      final p = await ref
          .read(layananEasySabilProvider)
          .masuk(_email.text, _password.text);
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            p.levelKelompok
                ? 'Terhubung ke EasySabil (${p.kelompok})'
                : 'Terhubung ke EasySabil',
          ),
        ),
      );
    } on GagalEasySabil catch (e) {
      setState(() => _galat = e.pesan);
    } catch (e) {
      setState(() => _galat = 'Tidak bisa terhubung. Cek internet.');
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.link),
      title: const Text('Hubungkan EasySabil'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Login dengan akun pengurus EasySabil. Password tidak '
              'disimpan di HP.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _email,
              enabled: !_proses,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              enabled: !_proses,
              obscureText: !_lihat,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _masuk(),
              decoration: InputDecoration(
                labelText: 'Password',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _lihat = !_lihat),
                  icon: Icon(_lihat ? Icons.visibility_off : Icons.visibility),
                ),
              ),
            ),
            if (_galat != null) ...[
              const SizedBox(height: 12),
              Text(
                _galat!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _proses ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _proses ? null : _masuk,
          child: _proses
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Masuk'),
        ),
      ],
    );
  }
}
