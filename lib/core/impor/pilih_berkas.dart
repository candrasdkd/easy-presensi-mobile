import 'package:flutter/services.dart';

class BerkasDipilih {
  const BerkasDipilih(this.nama, this.isi);
  final String nama;
  final Uint8List isi;
}

const _kanal = MethodChannel('absensi/berkas');

/// Membuka pemilih file bawaan Android. Null = dibatalkan.
/// (Diimplementasikan di MainActivity.kt, tanpa plugin tambahan.)
Future<BerkasDipilih?> pilihBerkas() async {
  final m = await _kanal.invokeMapMethod<String, Object?>('pilih');
  if (m == null) return null;
  return BerkasDipilih(m['nama']! as String, m['isi']! as Uint8List);
}

/// Membuka lembar "Bagikan" Android untuk file [isi] (WhatsApp, Drive, dll).
Future<void> bagikanBerkas(String nama, Uint8List isi, String mime) => _kanal
    .invokeMethod<void>('bagikan', {'nama': nama, 'isi': isi, 'mime': mime});
