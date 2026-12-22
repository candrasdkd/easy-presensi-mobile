import 'dart:async';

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
  DateTime? _kunciSampai;
  Timer? _detik;

  @override
  void initState() {
    super.initState();
    ref.read(pinServiceProvider).terkunciSampai().then((s) {
      if (s != null && mounted) setState(() => _kunci(s));
    });
  }

  @override
  void dispose() {
    _pin.dispose();
    _detik?.cancel();
    super.dispose();
  }

  bool get _terkunci =>
      _kunciSampai != null && DateTime.now().isBefore(_kunciSampai!);

  void _kunci(DateTime sampai) {
    _kunciSampai = sampai;
    _galat = null;
    _detik?.cancel();
    _detik = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!_terkunci) t.cancel();
      if (mounted) setState(() {});
    });
  }

  Future<void> _periksa(String pin) async {
    if (_memeriksa || _terkunci || !formatPinValid(pin)) return;
    setState(() => _memeriksa = true);
    final hasil = await ref.read(pinServiceProvider).periksa(pin);
    if (!mounted) return;
    if (hasil is PinBenar) {
      Navigator.pop(context, true);
      return;
    }
    HapticFeedback.heavyImpact();
    _pin.clear();
    setState(() {
      _memeriksa = false;
      switch (hasil) {
        case PinTerkunci(:final sampai):
          _kunci(sampai);
        case PinSalah(:final sisa):
          _galat = 'PIN salah ($sisa kesempatan lagi)';
        case PinBenar():
          break;
      }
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
            enabled: !_memeriksa && !_terkunci,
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
              errorText: _terkunci
                  ? 'Terlalu banyak salah. Coba lagi dalam '
                        '${_kunciSampai!.difference(DateTime.now()).inSeconds + 1} detik'
                  : _galat,
              errorMaxLines: 2,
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
