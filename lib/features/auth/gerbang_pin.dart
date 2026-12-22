import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/security/pin.dart';

/// Meminta PIN admin sebelum menampilkan [child].
/// Salah 5 kali berturut-turut = dikunci 30 detik.
class GerbangPin extends ConsumerStatefulWidget {
  const GerbangPin({super.key, required this.judul, required this.child});
  final String judul;
  final Widget child;

  @override
  ConsumerState<GerbangPin> createState() => _GerbangPinState();
}

class _GerbangPinState extends ConsumerState<GerbangPin> {
  static const _batasSalah = 5;
  static const _lamaKunci = Duration(seconds: 30);

  final _pin = TextEditingController();
  bool _terbuka = false;
  bool _memeriksa = false;
  int _salah = 0;
  String? _galat;
  DateTime? _kunciSampai;
  Timer? _detik;

  @override
  void dispose() {
    _pin.dispose();
    _detik?.cancel();
    super.dispose();
  }

  bool get _terkunci =>
      _kunciSampai != null && DateTime.now().isBefore(_kunciSampai!);

  Future<void> _periksa(String pin) async {
    if (_memeriksa || _terkunci || !formatPinValid(pin)) return;
    setState(() => _memeriksa = true);
    final cocok = await ref.read(pinServiceProvider).cocok(pin);
    if (!mounted) return;
    if (cocok) {
      setState(() => _terbuka = true);
      return;
    }
    HapticFeedback.heavyImpact();
    _pin.clear();
    _salah++;
    setState(() {
      _memeriksa = false;
      if (_salah >= _batasSalah) {
        _salah = 0;
        _kunciSampai = DateTime.now().add(_lamaKunci);
        _galat = null;
        _detik = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!_terkunci) t.cancel();
          if (mounted) setState(() {});
        });
      } else {
        _galat = 'PIN salah (${_batasSalah - _salah} kesempatan lagi)';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_terbuka) return widget.child;

    final teks = Theme.of(context).textTheme;
    final sisa = _terkunci
        ? _kunciSampai!.difference(DateTime.now()).inSeconds + 1
        : 0;
    return Scaffold(
      appBar: AppBar(title: Text(widget.judul)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(
                Icons.lock_outline,
                size: 56,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text('Masukkan PIN admin', style: teks.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Menu ini hanya untuk pengurus.',
                style: teks.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 240,
                child: TextField(
                  controller: _pin,
                  autofocus: true,
                  enabled: !_terkunci && !_memeriksa,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: panjangPin,
                  textAlign: TextAlign.center,
                  style: teks.headlineSmall?.copyWith(letterSpacing: 12),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (v) {
                    if (v.length == panjangPin) _periksa(v);
                  },
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    counterText: '',
                    errorText: _terkunci
                        ? 'Terlalu banyak salah. Coba lagi dalam $sisa detik'
                        : _galat,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
