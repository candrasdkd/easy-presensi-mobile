import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/security/pin.dart';

/// Kolom PIN 6 angka; [penuh] dipanggil begitu angka keenam diketik.
///
/// Selama [memeriksa], ketikan diabaikan tapi kolomnya tidak dimatikan:
/// mematikannya menutup keyboard, layar ikut bergeser, dan setelah PIN salah
/// keyboard harus dibuka lagi dengan mengetuk kolomnya.
class KolomPin extends StatelessWidget {
  const KolomPin({
    super.key,
    required this.controller,
    required this.memeriksa,
    required this.terkunci,
    required this.penuh,
    this.label,
    this.galat,
    this.gaya,
  });

  final TextEditingController controller;
  final bool memeriksa;
  final bool terkunci;
  final ValueChanged<String> penuh;
  final String? label;
  final String? galat;
  final TextStyle? gaya;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      TextField(
        controller: controller,
        autofocus: true,
        obscureText: true,
        enabled: !terkunci,
        keyboardType: TextInputType.number,
        maxLength: panjangPin,
        textAlign: TextAlign.center,
        style: gaya ?? const TextStyle(fontSize: 24, letterSpacing: 12),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          TextInputFormatter.withFunction(
            (lama, baru) => memeriksa ? lama : baru,
          ),
        ],
        onChanged: (v) {
          if (v.length == panjangPin) penuh(v);
        },
        // Tombol selesai di keyboard tidak menutup keyboard.
        onEditingComplete: () {},
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          errorText: galat,
          errorMaxLines: 2,
          border: const OutlineInputBorder(),
        ),
      ),
      // Tempatnya selalu ada supaya dialog tidak bergeser.
      SizedBox(
        height: 4,
        child: memeriksa
            ? const LinearProgressIndicator(semanticsLabel: 'Memeriksa PIN')
            : null,
      ),
    ],
  );
}
