// Mode DEMO untuk screenshot Play Store. BUKAN bagian dari rilis.
//
//   fvm flutter run -t lib/main_demo.dart --dart-define-from-file=env.json
//
// Melewati login & PIN, memakai database terpisah ('demo_screenshot') berisi
// jamaah FIKTIF, sehingga tidak ada data jamaah asli yang tampil.
import 'dart:math';
import 'dart:typed_data';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/providers.dart';
import 'core/db/app_database.dart';
import 'core/db/jamaah_db.dart';
import 'core/db/sesi_db.dart';
import 'core/face/face_embedder.dart';
import 'core/peran.dart';
import 'core/security/pin.dart';
import 'core/supabase_client.dart';
import 'core/versi/versi.dart';
import 'features/beranda/beranda_page.dart';

const _nama = [
  ('Ahmad Fauzi', 'Fauzi', 'L'),
  ('Siti Aminah', 'Aminah', 'P'),
  ('Budi Santoso', 'Budi', 'L'),
  ('Rina Wulandari', 'Rina', 'P'),
  ('Hasan Basri', 'Hasan', 'L'),
  ('Dewi Lestari', 'Dewi', 'P'),
  ('Yusuf Hakim', 'Yusuf', 'L'),
  ('Lina Marlina', 'Lina', 'P'),
  ('Rizki Ramadhan', 'Rizki', 'L'),
  ('Nur Aisyah', 'Aisyah', 'P'),
  ('Agus Salim', 'Agus', 'L'),
  ('Fitri Handayani', 'Fitri', 'P'),
  ('Iqbal Maulana', 'Iqbal', 'L'),
  ('Zahra Putri', 'Zahra', 'P'),
  ('Dimas Pratama', 'Dimas', 'L'),
  ('Salma Nabila', 'Salma', 'P'),
  ('Fajar Nugroho', 'Fajar', 'L'),
  ('Hana Safitri', 'Hana', 'P'),
  ('Ilham Akbar', 'Ilham', 'L'),
  ('Maya Sari', 'Maya', 'P'),
  ('Rafi Ahmad', 'Rafi', 'L'),
  ('Nisa Rahma', 'Nisa', 'P'),
  ('Taufik Hidayat', 'Taufik', 'L'),
  ('Wulan Dari', 'Wulan', 'P'),
];
const _kelompok = ['Kelompok 1', 'Kelompok 2', 'Kelompok 3'];
const _jenjang = ['Remaja', 'Dewasa', 'Pra-nikah'];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initSupabase();
  final db = AppDatabase(driftDatabase(name: 'demo_screenshot'));
  await _isi(db);
  // --dart-define=DEMO_PENGUJI=true → tampil sebagai akun penguji (mode coba).
  await db.simpanPengaturan(
    'peran_${_sesiPalsu.user.id}',
    const bool.fromEnvironment('DEMO_PENGUJI')
        ? LayananPeran.penguji
        : LayananPeran.admin,
  );
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sessionProvider.overrideWith((_) => Stream.value(_sesiPalsu)),
        cekVersiAwalProvider.overrideWith((_) async {}),
      ],
      child: MaterialApp(
        title: 'Absensi Pengajian',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF1B7F5A),
          useMaterial3: true,
        ),
        home: const BerandaPage(),
      ),
    ),
  );
}

final _sesiPalsu = Session(
  accessToken: 'demo',
  tokenType: 'bearer',
  user: const User(
    id: '00000000-0000-0000-0000-000000000000',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-01-01T00:00:00Z',
    email: 'pengurus@contoh.id',
  ),
);

Future<void> _isi(AppDatabase db) async {
  if ((await db.jumlahJamaahDanWajah()).$1 > 0) return;
  final acak = Random(7);
  await PinService(db).atur('123456');

  final id = <String>[];
  for (var i = 0; i < _nama.length; i++) {
    final (n, p, jk) = _nama[i];
    final j = await db.simpanJamaah(
      nama: n,
      namaPanggilan: p,
      jenisKelamin: jk,
      kelompok: _kelompok[i % 3],
      jenjang: _jenjang[(i ~/ 3) % 3],
      setujuBiometrik: i < 21,
    );
    id.add(j);
    if (i < 21) {
      await db.gantiWajah(j, [
        for (var k = 0; k < 5; k++) _sidikAcak(acak),
      ], versiModel: FaceEmbedder.versiModel);
    }
  }

  // Pengajian mingguan 8 pekan terakhir + hari ini (sesi masih buka).
  final sekarang = DateTime.now();
  final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
  for (var minggu = 8; minggu >= 1; minggu--) {
    final tgl = hariIni.subtract(Duration(days: 7 * minggu));
    final s = await db.bukaSesi(waktu: tgl.add(const Duration(hours: 19)));
    for (var i = 0; i < id.length; i++) {
      if (acak.nextDouble() > 0.62 + acak.nextDouble() * 0.3) continue;
      await db.absen(
        s,
        id[i],
        cara: i < 21 && acak.nextDouble() < 0.9 ? 'wajah' : 'manual',
        skor: 0.8 + acak.nextDouble() * 0.15,
        waktu: tgl.add(Duration(hours: 19, minutes: 2 + acak.nextInt(25))),
      );
    }
    await db.tutupSesi(s.id, waktu: tgl.add(const Duration(hours: 21)));
  }
  final s = await db.bukaSesi(
    waktu: sekarang.subtract(const Duration(minutes: 40)),
  );
  final urut = [...id]..shuffle(acak);
  for (var k = 0; k < 17; k++) {
    final i = id.indexOf(urut[k]);
    await db.absen(
      s,
      urut[k],
      cara: i < 21 && k != 5 && k != 11 ? 'wajah' : 'manual',
      skor: 0.82 + acak.nextDouble() * 0.12,
      waktu: sekarang.subtract(Duration(minutes: 35 - k * 2)),
    );
  }

  // Tampil seperti HP yang sudah sinkron.
  await db.customStatement('update jamaah set status_upload = 1');
  await db.customStatement('update wajah set status_upload = 1');
  await db.customStatement('update sesi set status_upload = 1');
  await db.customStatement('update absensi set status_upload = 1');
  await db.simpanPengaturan(
    KunciPengaturan.lastSyncAt,
    sekarang.subtract(const Duration(minutes: 50)).toUtc().toIso8601String(),
  );
  await db.simpanPengaturan(
    'info_versi',
    '{"versi_terbaru":"$versiRilis","versi_minimal":"1.0.0"}',
  );
}

Float32List _sidikAcak(Random r) {
  final v = Float32List(192);
  var n = 0.0;
  for (var i = 0; i < v.length; i++) {
    v[i] = r.nextDouble() - 0.5;
    n += v[i] * v[i];
  }
  final s = 1 / sqrt(n);
  for (var i = 0; i < v.length; i++) {
    v[i] *= s;
  }
  return v;
}
