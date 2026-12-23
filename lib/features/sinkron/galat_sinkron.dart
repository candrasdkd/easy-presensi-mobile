import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/sinkron/server_sinkron.dart';

/// Penjelasan galat untuk pengurus: apa yang terjadi dan harus berbuat apa.
String pesanGalatSinkron(Object e) {
  if (e is BentrokUnik) {
    return 'Ada jamaah yang kode atau ID sensusnya sama dengan jamaah lain '
        'di server. Coba lagi sebentar lagi; kalau masih gagal, periksa kode '
        'jamaah yang baru ditambahkan.';
  }
  if (e is PostgrestException) {
    if (e.code == '42501') {
      return 'Akun ini belum diizinkan mengirim data. Minta pengelola server '
          'menjadikannya admin.';
    }
    if (e.code == 'PGRST204' ||
        e.code == '42703' ||
        e.message.contains('updated_at')) {
      return 'Server belum siap menerima data ini. Minta pengelola server '
          'menjalankan file SQL terbaru.';
    }
    return 'Server menolak data: ${e.message}';
  }
  if (e is AuthException) {
    return 'Login sudah kedaluwarsa. Keluar lalu login lagi.';
  }
  if (galatJaringan(e)) return 'Tidak ada internet. Coba lagi saat ada sinyal.';
  return 'Ada masalah: $e';
}

/// Galat karena internet tidak jalan (bukan karena server menolak).
bool galatJaringan(Object e) {
  final s = e.toString();
  return s.contains('SocketException') ||
      s.contains('ClientException') ||
      s.contains('TimeoutException') ||
      s.contains('Failed host lookup') ||
      s.contains('Connection');
}
