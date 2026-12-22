import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/security/pin.dart';

/// Dialog PIN admin untuk aksi penting (tutup sesi, keluar mode scan).
/// True = PIN benar.
Future<bool> mintaPin(
  BuildContext context,
  WidgetRef ref, {
  required String judul,
  String? keterangan,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _DialogPin(judul: judul, keterangan: keterangan),
    ) ??
    false;

class _DialogPin extends ConsumerStatefulWidget {
  const _DialogPin({required this.judul, this.keterangan});
  final String judul;
  final String? keterangan;

  @override
  ConsumerState<_DialogPin> createState() => _DialogPinState();
}

class _DialogPinState extends ConsumerState<_DialogPin> {
  final _pin = TextEditingController();
  String? _galat;
  bool _memeriksa = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _periksa(String pin) async {
    if (_memeriksa || !formatPinValid(pin)) return;
    setState(() => _memeriksa = true);
    final ok = await ref.read(pinServiceProvider).cocok(pin);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
      return;
    }
    HapticFeedback.heavyImpact();
    _pin.clear();
    setState(() {
      _memeriksa = false;
      _galat = 'PIN salah';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.lock_outline),
      title: Text(widget.judul),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.keterangan != null) ...[
            Text(widget.keterangan!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _pin,
            autofocus: true,
            obscureText: true,
            enabled: !_memeriksa,
            keyboardType: TextInputType.number,
            maxLength: panjangPin,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, letterSpacing: 12),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) {
              if (v.length == panjangPin) _periksa(v);
            },
            decoration: InputDecoration(
              labelText: 'PIN admin',
              counterText: '',
              errorText: _galat,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}
