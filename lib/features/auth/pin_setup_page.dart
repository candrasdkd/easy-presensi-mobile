import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/security/pin.dart';

/// Atur PIN admin lokal, sekali setelah login pertama di HP ini.
class PinSetupPage extends ConsumerStatefulWidget {
  const PinSetupPage({super.key});

  @override
  ConsumerState<PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends ConsumerState<PinSetupPage> {
  final _form = GlobalKey<FormState>();
  final _pin = TextEditingController();
  final _ulang = TextEditingController();
  bool _proses = false;

  @override
  void dispose() {
    _pin.dispose();
    _ulang.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _proses = true);
    await ref.read(pinServiceProvider).atur(_pin.text);
    ref.invalidate(pinSudahDiaturProvider);
  }

  InputDecoration _dekorasi(String label) => InputDecoration(
    labelText: label,
    border: const OutlineInputBorder(),
    counterText: '',
  );

  @override
  Widget build(BuildContext context) {
    final angka = [FilteringTextInputFormatter.digitsOnly];
    return Scaffold(
      appBar: AppBar(title: const Text('Atur PIN admin')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'PIN dipakai untuk menutup sesi, mengubah data jamaah, '
                  'dan membuka pengaturan di HP ini. PIN tidak dikirim ke server.',
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: angka,
                  maxLength: panjangPin,
                  decoration: _dekorasi('PIN ($panjangPin digit)'),
                  validator: (v) => formatPinValid(v ?? '')
                      ? null
                      : 'PIN harus $panjangPin digit angka',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _ulang,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: angka,
                  maxLength: panjangPin,
                  decoration: _dekorasi('Ulangi PIN'),
                  validator: (v) => v == _pin.text ? null : 'PIN tidak sama',
                  onFieldSubmitted: (_) => _simpan(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _proses ? null : _simpan,
                  child: const Text('Simpan PIN'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
