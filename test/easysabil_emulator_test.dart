// Uji ujung-ke-ujung terhadap emulator Firebase dengan aturan Firestore asli
// EasySabil. Hanya jalan kalau FIRESTORE_EMULATOR=1, misalnya:
//   firebase emulators:exec --only auth,firestore --project demo-absensi \
//     "FIRESTORE_EMULATOR=1 fvm flutter test test/easysabil_emulator_test.dart"
import 'dart:convert';
import 'dart:io';

import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/db/sesi_db.dart';
import 'package:absensi_pengajian/core/easysabil/easysabil.dart';
import 'package:absensi_pengajian/core/easysabil/layanan_easysabil.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

const proyek = 'demo-absensi';
final alamat = AlamatFirebase.emulator(proyek);
const pemilik = {'Authorization': 'Bearer owner'};

Future<String> buatAkun(String email) async {
  final r = await http.post(
    Uri.parse('${alamat.auth}/v1/accounts:signUp?key=x'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'email': email,
      'password': 'rahasia123',
      'returnSecureToken': true,
    }),
  );
  return (jsonDecode(r.body) as Map)['localId'] as String;
}

Map<String, dynamic> nilai(Object? v) => switch (v) {
  final String s => {'stringValue': s},
  final int i => {'integerValue': '$i'},
  final bool b => {'booleanValue': b},
  final Map<String, Object?> m => {
    'mapValue': {
      'fields': {for (final e in m.entries) e.key: nilai(e.value)},
    },
  },
  _ => {'nullValue': null},
};

Future<void> tulis(String path, Map<String, Object?> data) async {
  final r = await http.patch(
    Uri.parse('${alamat.dokumen}/$path'),
    headers: {...pemilik, 'Content-Type': 'application/json'},
    body: jsonEncode({
      'fields': {for (final e in data.entries) e.key: nilai(e.value)},
    }),
  );
  expect(r.statusCode, 200, reason: r.body);
}

Future<Map<String, dynamic>?> baca(String path) async {
  final r = await http.get(
    Uri.parse('${alamat.dokumen}/$path'),
    headers: pemilik,
  );
  if (r.statusCode == 404) return null;
  return (jsonDecode(r.body) as Map<String, dynamic>)['fields'];
}

Map<String, String> status(Map<String, dynamic> f) => {
  for (final e
      in ((f['records']['mapValue']['fields']) as Map<String, dynamic>).entries)
    e.key: e.value['mapValue']['fields']['status']['stringValue'] as String,
};

void main() {
  final aktif = Platform.environment['FIRESTORE_EMULATOR'] == '1';

  test(
    'kirim ke EasySabil mengikuti aturan Firestore asli',
    () async {
      // --- Pengurus EasySabil.
      final uidKel = await buatAkun('kelompok1@contoh.id');
      final uidDesa = await buatAkun('desa@contoh.id');
      final uidMati = await buatAkun('belum@contoh.id');
      await tulis('users/$uidKel', {
        'uid': uidKel,
        'email': 'kelompok1@contoh.id',
        'status': 3,
        'kelompok': 'Kelompok 1',
        'isActive': true,
      });
      await tulis('users/$uidDesa', {
        'uid': uidDesa,
        'email': 'desa@contoh.id',
        'status': 2,
        'kelompok': 'Kelompok 1',
        'isActive': true,
      });
      await tulis('users/$uidMati', {
        'uid': uidMati,
        'email': 'belum@contoh.id',
        'status': 3,
        'kelompok': 'Kelompok 1',
        'isActive': false,
      });

      // --- Sesi yang sudah diisi manual di web.
      const tgl = '2026-12-20';
      const uA = 'a1b2c3d4-0000-4000-8000-00000000000a';
      const uB = 'a1b2c3d4-0000-4000-8000-00000000000b';
      const uC = 'a1b2c3d4-0000-4000-8000-00000000000c';
      const uD = 'a1b2c3d4-0000-4000-8000-00000000000d';
      await tulis('attendance_sessions/${tgl}__kelompok-1', {
        'date': tgl,
        'kelompok': 'Kelompok 1',
        'day_label': 'Minggu',
        'created_by': 'web',
        'records': {
          uA: {'status': 'I', 'note': 'ke luar kota', 'time': '18:00'},
          uB: {'status': 'A', 'time': '18:05'},
        },
      });

      // --- Data di HP absensi.
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      Future<String> j(String nama, String? id, String? kel) async {
        final x = await db.simpanJamaah(
          nama: nama,
          kelompok: kel,
          setujuBiometrik: true,
        );
        if (id != null) {
          await (db.update(db.jamaah)..where((t) => t.id.equals(x))).write(
            JamaahCompanion(idSensus: Value(id)),
          );
        }
        return x;
      }

      final s = await db.bukaSesi(waktu: DateTime(2026, 12, 20, 19));
      for (final x in [
        await j('Ahmad', uA, 'Kelompok 1'),
        await j('Budi', uB, 'Kelompok 1'),
        await j('Citra', uC, 'Kelompok 1'),
        await j('Dodi', uD, 'Kelompok 2'),
        await j('Eko', null, 'Kelompok 1'),
      ]) {
        await db.absen(
          s,
          x,
          cara: 'manual',
          waktu: DateTime(2026, 12, 20, 19, 7),
        );
      }

      final layanan = LayananEasySabil(
        db,
        alamat: alamat,
        token: TokenMemori(),
      );

      // Akun belum disetujui ditolak saat login.
      await expectLater(
        layanan.masuk('belum@contoh.id', 'rahasia123'),
        throwsA(isA<GagalEasySabil>()),
      );
      expect(await layanan.akun(), isNull);

      // Password salah.
      await expectLater(
        layanan.masuk('kelompok1@contoh.id', 'salah'),
        throwsA(
          isA<GagalEasySabil>().having(
            (e) => e.pesan,
            'pesan',
            contains('salah'),
          ),
        ),
      );

      // --- Pengurus level kelompok: hanya kelompoknya sendiri.
      await layanan.masuk('kelompok1@contoh.id', 'rahasia123');
      final r1 = await layanan.kirim(tgl);
      final k1 = r1.perKelompok.firstWhere((k) => k.kelompok == 'Kelompok 1');
      final k2 = r1.perKelompok.firstWhere((k) => k.kelompok == 'Kelompok 2');
      expect((k1.diisi, k1.dilewati, k1.galat), (2, 1, null));
      expect(k2.galat, contains('izin'));
      expect(r1.tanpaIdSensus, 1);

      final sesi1 = (await baca('attendance_sessions/${tgl}__kelompok-1'))!;
      expect(status(sesi1), {uA: 'I', uB: 'H', uC: 'H'});
      final recA =
          sesi1['records']['mapValue']['fields'][uA]['mapValue']['fields'];
      expect(recA['note']['stringValue'], 'ke luar kota');
      expect(
        sesi1['records']['mapValue']['fields'][uC]['mapValue']['fields']['time']['stringValue'],
        '19:07',
      );
      expect(sesi1['created_by']['stringValue'], 'web');
      expect(sesi1['updated_by']['stringValue'], uidKel);
      expect(sesi1['updated_at'], isNotNull);
      expect(await baca('attendance_sessions/${tgl}__kelompok-2'), isNull);

      // --- Pengurus level desa: kelompok 2 dibuat, kelompok 1 tidak berubah.
      await layanan.keluar();
      await layanan.masuk('desa@contoh.id', 'rahasia123');
      final r2 = await layanan.kirim(tgl);
      final k1b = r2.perKelompok.firstWhere((k) => k.kelompok == 'Kelompok 1');
      final k2b = r2.perKelompok.firstWhere((k) => k.kelompok == 'Kelompok 2');
      expect((k1b.diisi, k1b.dilewati, k1b.galat), (0, 3, null));
      expect((k2b.diisi, k2b.galat), (1, null));
      final sesi2 = (await baca('attendance_sessions/${tgl}__kelompok-2'))!;
      expect(status(sesi2), {uD: 'H'});
      expect(sesi2['day_label']['stringValue'], 'Minggu');
      expect(sesi2['created_by']['stringValue'], uidDesa);
      expect(sesi2['created_at'], isNotNull);
      expect(await layanan.terakhirTerkirim(tgl), isNotNull);

      // Kirim ulang aman (tidak mengubah apa pun).
      final r3 = await layanan.kirim(tgl);
      expect(r3.diisi, 0);

      // Jejak audit tercatat atas nama pengurus yang mengirim.
      final audit = await http.post(
        Uri.parse('${alamat.dokumen}:runQuery'),
        headers: {...pemilik, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'structuredQuery': {
            'from': [
              {'collectionId': 'audit_logs'},
            ],
          },
        }),
      );
      final baris = (jsonDecode(audit.body) as List)
          .where((x) => x['document'] != null)
          .map((x) => x['document']['fields'])
          .toList();
      expect(baris, hasLength(2));
      expect(baris.map((f) => f['actor_uid']['stringValue']).toSet(), {
        uidKel,
        uidDesa,
      });
    },
    skip: aktif ? false : 'Butuh emulator Firebase (FIRESTORE_EMULATOR=1)',
  );
}
