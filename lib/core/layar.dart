import 'package:flutter/services.dart';

const _kanal = MethodChannel('absensi/layar');

/// Menjaga layar tetap menyala selama mode scan absensi.
/// (Diimplementasikan di MainActivity.kt.)
Future<void> layarTetapNyala(bool nyala) async {
  try {
    await _kanal.invokeMethod<void>('nyala', nyala);
  } on MissingPluginException {
    // Di test/desktop tidak ada; abaikan.
  }
}

/// Versi aplikasi terpasang, misal "1.0.0 (1)".
Future<String?> versiAplikasi() async {
  try {
    return await _kanal.invokeMethod<String>('versi');
  } on MissingPluginException {
    return null;
  }
}
