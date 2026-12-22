import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../db/app_database.dart';

const panjangPin = 6;

String hashPin(String pin, String salt) =>
    sha256.convert(utf8.encode('$salt:$pin')).toString();

String buatSalt() {
  final r = Random.secure();
  return base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
}

bool formatPinValid(String pin) =>
    pin.length == panjangPin && RegExp(r'^\d+$').hasMatch(pin);

/// PIN admin lokal. Melindungi tutup sesi, menu jamaah, dan pengaturan.
/// Disimpan sebagai hash + salt, tidak pernah dalam bentuk asli.
class PinService {
  PinService(this._db);
  final AppDatabase _db;

  Future<bool> sudahDiatur() async =>
      await _db.bacaPengaturan(KunciPengaturan.pinHash) != null;

  Future<void> atur(String pin) async {
    if (!formatPinValid(pin)) {
      throw ArgumentError('PIN harus $panjangPin digit angka');
    }
    final salt = buatSalt();
    await _db.simpanPengaturan(KunciPengaturan.pinSalt, salt);
    await _db.simpanPengaturan(KunciPengaturan.pinHash, hashPin(pin, salt));
  }

  Future<bool> cocok(String pin) async {
    final salt = await _db.bacaPengaturan(KunciPengaturan.pinSalt);
    final hash = await _db.bacaPengaturan(KunciPengaturan.pinHash);
    if (salt == null || hash == null) return false;
    return hashPin(pin, salt) == hash;
  }
}
