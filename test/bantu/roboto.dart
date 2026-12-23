import 'dart:io';

import 'package:flutter/services.dart';

/// Huruf bawaan test lebih lebar dari Roboto, sehingga teks yang muat di HP
/// jadi terlipat dan dianggap galat tata letak.
Future<void> muatRoboto() async {
  final folder =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final muat = FontLoader('Roboto');
  for (final tebal in ['Regular', 'Medium', 'Bold']) {
    final isi = File('$folder/Roboto-$tebal.ttf').readAsBytesSync();
    muat.addFont(Future.value(ByteData.sublistView(isi)));
  }
  await muat.load();
}
