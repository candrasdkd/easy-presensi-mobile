import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const _k = <int>[
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, //
  0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
  0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
  0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
  0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
  0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
  0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
  0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
  0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
];

const _awal = <int>[
  0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, //
  0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
];

const _m = 0xffffffff;

/// Satu putaran SHA-256 (FIPS 180-4): blok di `w[0..15]` dicampur ke [h].
void _kompres(Uint32List h, Uint32List w, Uint32List k) {
  for (var i = 16; i < 64; i++) {
    final x = w[i - 15];
    final y = w[i - 2];
    final s0 = ((x >> 7) | (x << 25)) ^ ((x >> 18) | (x << 14)) ^ (x >> 3);
    final s1 = ((y >> 17) | (y << 15)) ^ ((y >> 19) | (y << 13)) ^ (y >> 10);
    w[i] = w[i - 16] + (s0 & _m) + w[i - 7] + (s1 & _m);
  }
  var a = h[0], b = h[1], c = h[2], d = h[3];
  var e = h[4], f = h[5], g = h[6], j = h[7];
  for (var i = 0; i < 64; i++) {
    final s1 =
        (((e >> 6) | (e << 26)) ^
            ((e >> 11) | (e << 21)) ^
            ((e >> 25) | (e << 7))) &
        _m;
    final t1 = j + s1 + ((e & f) ^ (~e & _m & g)) + k[i] + w[i];
    final s0 =
        (((a >> 2) | (a << 30)) ^
            ((a >> 13) | (a << 19)) ^
            ((a >> 22) | (a << 10))) &
        _m;
    final t2 = s0 + ((a & b) ^ (a & c) ^ (b & c));
    j = g;
    g = f;
    f = e;
    e = (d + t1) & _m;
    d = c;
    c = b;
    b = a;
    a = (t1 + t2) & _m;
  }
  h[0] += a;
  h[1] += b;
  h[2] += c;
  h[3] += d;
  h[4] += e;
  h[5] += f;
  h[6] += g;
  h[7] += j;
}

/// PBKDF2-HMAC-SHA256 (RFC 8018).
///
/// Putaran pertama memakai `package:crypto`. Sisanya dihitung langsung di
/// atas [Uint32List]: awalan kunci HMAC cukup dihitung sekali dan tidak ada
/// objek baru per putaran, sehingga jauh lebih cepat dengan hasil yang sama
/// persis (dicocokkan dengan `package:crypto` di `database_test.dart`).
Uint8List pbkdf2Sha256(
  List<int> sandi,
  List<int> salt,
  int iterasi, [
  int panjang = 32,
]) {
  final k = Uint32List.fromList(_k);
  final w = Uint32List(64);
  final kunci = Uint8List(64)
    ..setAll(0, sandi.length > 64 ? sha256.convert(sandi).bytes : sandi);

  Uint32List awalan(int isi) {
    for (var i = 0; i < 16; i++) {
      w[i] =
          ((kunci[4 * i] ^ isi) << 24) |
          ((kunci[4 * i + 1] ^ isi) << 16) |
          ((kunci[4 * i + 2] ^ isi) << 8) |
          (kunci[4 * i + 3] ^ isi);
    }
    final h = Uint32List.fromList(_awal);
    _kompres(h, w, k);
    return h;
  }

  final dalam = awalan(0x36);
  final luar = awalan(0x5c);
  final h = Uint32List(8);

  // Pesan 32 byte setelah blok awalan 64 byte: total 768 bit.
  void satu(Uint32List mulai, Uint32List pesan) {
    w.setRange(0, 8, pesan);
    w[8] = 0x80000000;
    w.fillRange(9, 15, 0);
    w[15] = 768;
    h.setAll(0, mulai);
    _kompres(h, w, k);
  }

  final hmac = Hmac(sha256, sandi);
  final hasil = BytesBuilder();
  for (var blok = 1; hasil.length < panjang; blok++) {
    final awal = Uint8List.fromList(
      hmac.convert([
        ...salt,
        (blok >> 24) & 0xff,
        (blok >> 16) & 0xff,
        (blok >> 8) & 0xff,
        blok & 0xff,
      ]).bytes,
    );
    final bd = ByteData.sublistView(awal);
    final u = Uint32List(8);
    for (var i = 0; i < 8; i++) {
      u[i] = bd.getUint32(4 * i);
    }
    final t = Uint32List.fromList(u);
    for (var i = 1; i < iterasi; i++) {
      satu(dalam, u);
      u.setAll(0, h);
      satu(luar, u);
      u.setAll(0, h);
      for (var j = 0; j < 8; j++) {
        t[j] ^= u[j];
      }
    }
    final keluar = ByteData(32);
    for (var i = 0; i < 8; i++) {
      keluar.setUint32(4 * i, t[i]);
    }
    hasil.add(keluar.buffer.asUint8List());
  }
  return Uint8List.sublistView(hasil.takeBytes(), 0, panjang);
}
