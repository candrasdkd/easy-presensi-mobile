import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sinkron/layanan_sinkron.dart';
import '../core/supabase_client.dart';
import '../features/auth/login_page.dart';
import '../features/auth/pin_setup_page.dart';
import '../features/beranda/beranda_page.dart';
import '../features/versi/versi_ui.dart';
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
          ? const GerbangAplikasi()
          : const _KonfigurasiBelumAda(),
    );
  }
}

/// Login dulu → atur PIN (sekali) → beranda.
class GerbangAplikasi extends ConsumerWidget {
  const GerbangAplikasi({super.key});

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
          data: (sudah) => sudah
              ? const _SinkronOtomatis(
                  child: PengingatUpdate(child: BerandaPage()),
                )
              : const PinSetupPage(),
        );
      },
    );
  }
}

/// Unduh data server otomatis selama sudah login dan app tampil di layar.
/// Berhenti saat keluar akun (widget ini dibuang) dan saat app ke latar.
class _SinkronOtomatis extends ConsumerStatefulWidget {
  const _SinkronOtomatis({required this.child});
  final Widget child;

  @override
  ConsumerState<_SinkronOtomatis> createState() => _SinkronOtomatisState();
}

class _SinkronOtomatisState extends ConsumerState<_SinkronOtomatis> {
  late final LayananSinkron _layanan;
  late final AppLifecycleListener _siklus;

  @override
  void initState() {
    super.initState();
    _layanan = ref.read(layananSinkronProvider)..mulai();
    _siklus = AppLifecycleListener(
      onHide: _layanan.keLatar,
      onShow: _layanan.kembali,
    );
  }

  @override
  void dispose() {
    _siklus.dispose();
    _layanan.berhenti();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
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
