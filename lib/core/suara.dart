import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _kanal = MethodChannel('absensi/suara');

/// Nada hasil scan. (Diputar oleh SuaraAbsen.kt.)
enum SuaraAbsen { berhasil, sudah, gagal }

/// Muat nadanya lebih dulu supaya yang pertama tidak terlambat.
Future<void> siapkanSuara() => _panggil('siapkan');

Future<void> putarSuara(SuaraAbsen suara) => _panggil('putar', suara.name);

/// Suara hanya pelengkap: kalau gagal, absen tetap jalan.
Future<void> _panggil(String metode, [String? isi]) async {
  try {
    await _kanal.invokeMethod<void>(metode, isi);
  } on MissingPluginException {
    // Di test/desktop tidak ada; abaikan.
  } on PlatformException catch (e) {
    debugPrint('Suara gagal diputar: $e');
  }
}
