import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Foto sampel wajah sejajar dalam satu baris. Tiap foto paling besar
/// [ukuran], dan mengecil sendiri kalau tidak muat, supaya 5 pose tetap
/// rapi di HP yang sempit.
class BarisPratinjau extends StatelessWidget {
  const BarisPratinjau(
    this.foto, {
    super.key,
    this.ukuran = 72,
    this.jarak = 12,
    this.tengah = true,
  });

  final List<Uint8List> foto;
  final double ukuran;
  final double jarak;
  final bool tengah;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: tengah
        ? MainAxisAlignment.center
        : MainAxisAlignment.start,
    children: [
      for (var i = 0; i < foto.length; i++) ...[
        if (i > 0) SizedBox(width: jarak),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ukuran),
            child: AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(ukuran / 6),
                child: Image.memory(foto[i], fit: BoxFit.cover),
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
