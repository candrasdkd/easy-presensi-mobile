import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/supabase_client.dart';
import '../features/auth/login_page.dart';
import '../features/auth/pin_setup_page.dart';
import '../features/beranda/beranda_page.dart';
import 'providers.dart';

class AbsensiApp extends StatelessWidget {
  const AbsensiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Absensi Pengajian',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1B7F5A),
        useMaterial3: true,
      ),
      home: SupabaseConfig.siap
          ? const _GerbangAplikasi()
          : const _KonfigurasiBelumAda(),
    );
  }
}

/// Login dulu → atur PIN (sekali) → beranda.
class _GerbangAplikasi extends ConsumerWidget {
  const _GerbangAplikasi();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return session.when(
      loading: () => const _Memuat(),
      error: (e, _) => _Galat(pesan: '$e'),
      data: (s) {
        if (s == null) return const LoginPage();
        final pin = ref.watch(pinSudahDiaturProvider);
        return pin.when(
          loading: () => const _Memuat(),
          error: (e, _) => _Galat(pesan: '$e'),
          data: (sudah) => sudah ? const BerandaPage() : const PinSetupPage(),
        );
      },
    );
  }
}

class _Memuat extends StatelessWidget {
  const _Memuat();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _Galat extends StatelessWidget {
  const _Galat({required this.pesan});
  final String pesan;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Terjadi kesalahan:\n$pesan', textAlign: TextAlign.center),
      ),
    ),
  );
}

class _KonfigurasiBelumAda extends StatelessWidget {
  const _KonfigurasiBelumAda();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Konfigurasi server belum diisi.\n\n'
          'Jalankan aplikasi dengan:\n'
          'flutter run --dart-define-from-file=env.json',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}
