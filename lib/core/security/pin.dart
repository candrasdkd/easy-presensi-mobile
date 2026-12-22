import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../db/app_database.dart';

const panjangPin = 6;

/// Salah sebanyak ini berturut-turut = dikunci [lamaKunciPin].
const batasSalahPin = 5;
const lamaKunciPin = Duration(seconds: 30);

/// Putaran PBKDF2. Disimpan bersama hash, jadi bisa dinaikkan nanti tanpa
/// merusak PIN lama.
const _iterasi = 20000;
const _awalan = 'pbkdf2-sha256';

/// Hasil memeriksa PIN.
sealed class HasilPin {
  const HasilPin();
}

class PinBenar extends HasilPin {
  const PinBenar();
}

class PinSalah extends HasilPin {
  const PinSalah(this.sisa);

  /// Kesempatan yang tersisa sebelum dikunci.
  final int sisa;
}

class PinTerkunci extends HasilPin {
  const PinTerkunci(this.sampai);
  final DateTime sampai;
}

/// PBKDF2-HMAC-SHA256 (RFC 8018).
Uint8List pbkdf2Sha256(
  List<int> sandi,
  List<int> salt,
  int iterasi, [
  int panjang = 32,
]) {
  final hmac = Hmac(sha256, sandi);
  final hasil = BytesBuilder();
  for (var blok = 1; hasil.length < panjang; blok++) {
    var u = hmac.convert([
      ...salt,
      (blok >> 24) & 0xff,
      (blok >> 16) & 0xff,
      (blok >> 8) & 0xff,
      blok & 0xff,
    ]).bytes;
    final t = Uint8List.fromList(u);
    for (var i = 1; i < iterasi; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }
    hasil.add(t);
  }
  return Uint8List.sublistView(hasil.takeBytes(), 0, panjang);
}

/// Hash PIN tersimpan: `pbkdf2-sha256$<iterasi>$<hex>`.
String hashPin(String pin, String salt, {int iterasi = _iterasi}) {
  final kunci = pbkdf2Sha256(utf8.encode(pin), utf8.encode(salt), iterasi);
  final hex = kunci.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '$_awalan\$$iterasi\$$hex';
}

/// [hashPin] di isolate lain supaya layar tidak tersendat. Fungsi top-level
/// supaya closure-nya hanya membawa tiga nilai ini (bukan database).
Future<String> _hashDiLatar(String pin, String salt, int iterasi) =>
    Isolate.run(() => hashPin(pin, salt, iterasi: iterasi));

/// Format sebelum versi ini (SHA-256 satu putaran). Hanya untuk mencocokkan
/// PIN lama, yang lalu disimpan ulang dengan [hashPin].
String hashPinLama(String pin, String salt) =>
    sha256.convert(utf8.encode('$salt:$pin')).toString();

String buatSalt() {
  final r = Random.secure();
  return base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
}

bool formatPinValid(String pin) =>
    pin.length == panjangPin && RegExp(r'^\d+$').hasMatch(pin);

/// Dibandingkan sampai habis supaya lama perbandingan tidak membocorkan isi.
bool _sama(String a, String b) {
  if (a.length != b.length) return false;
  var beda = 0;
  for (var i = 0; i < a.length; i++) {
    beda |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return beda == 0;
}

/// PIN admin lokal. Melindungi keluar mode scan, tutup sesi, menu jamaah,
/// laporan, dan pengaturan. Disimpan sebagai hash PBKDF2 + salt, tidak pernah
/// dalam bentuk asli. Hitungan salah ikut disimpan, jadi tidak hilang saat
/// halaman PIN ditutup lalu dibuka lagi.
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
    final hash = await _hashDiLatar(pin, salt, _iterasi);
    await _db.transaction(() async {
      await _db.simpanPengaturan(KunciPengaturan.pinSalt, salt);
      await _db.simpanPengaturan(KunciPengaturan.pinHash, hash);
      await _lupakanSalah();
    });
  }

  /// Batas waktu kunci kalau sedang dikunci karena terlalu banyak salah.
  Future<DateTime?> terkunciSampai({DateTime? sekarang}) async {
    final ms = int.tryParse(
      await _db.bacaPengaturan(KunciPengaturan.pinKunciSampai) ?? '',
    );
    if (ms == null) return null;
    final sampai = DateTime.fromMillisecondsSinceEpoch(ms);
    return sampai.isAfter(sekarang ?? DateTime.now()) ? sampai : null;
  }

  Future<HasilPin> periksa(String pin, {DateTime? sekarang}) async {
    final kini = sekarang ?? DateTime.now();
    final kunci = await terkunciSampai(sekarang: kini);
    if (kunci != null) return PinTerkunci(kunci);

    if (await _cocok(pin)) {
      await _lupakanSalah();
      return const PinBenar();
    }
    final salah =
        (int.tryParse(
              await _db.bacaPengaturan(KunciPengaturan.pinSalah) ?? '',
            ) ??
            0) +
        1;
    if (salah >= batasSalahPin) {
      final sampai = kini.add(lamaKunciPin);
      await _db.simpanPengaturan(KunciPengaturan.pinSalah, '0');
      await _db.simpanPengaturan(
        KunciPengaturan.pinKunciSampai,
        '${sampai.millisecondsSinceEpoch}',
      );
      return PinTerkunci(sampai);
    }
    await _db.simpanPengaturan(KunciPengaturan.pinSalah, '$salah');
    return PinSalah(batasSalahPin - salah);
  }

  Future<bool> _cocok(String pin) async {
    if (!formatPinValid(pin)) return false;
    final salt = await _db.bacaPengaturan(KunciPengaturan.pinSalt);
    final hash = await _db.bacaPengaturan(KunciPengaturan.pinHash);
    if (salt == null || hash == null) return false;

    final bagian = hash.split(r'$');
    if (bagian.length == 3 && bagian[0] == _awalan) {
      final iterasi = int.tryParse(bagian[1]) ?? _iterasi;
      return _sama(await _hashDiLatar(pin, salt, iterasi), hash);
    }
    // PIN dari versi lama: cocokkan, lalu simpan ulang dengan PBKDF2.
    if (!_sama(hashPinLama(pin, salt), hash)) return false;
    await atur(pin);
    return true;
  }

  Future<void> _lupakanSalah() async {
    await (_db.delete(_db.pengaturan)..where(
          (t) => t.kunci.isIn([
            KunciPengaturan.pinSalah,
            KunciPengaturan.pinKunciSampai,
          ]),
        ))
        .go();
  }
}
