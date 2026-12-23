import 'dart:convert';

import 'package:absensi_pengajian/app/app.dart';
import 'package:absensi_pengajian/app/providers.dart';
import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/db/sesi_db.dart';
import 'package:absensi_pengajian/core/security/pin.dart';
import 'package:absensi_pengajian/core/sinkron/layanan_sinkron.dart';
import 'package:absensi_pengajian/core/sinkron/sinkron.dart';
import 'package:absensi_pengajian/features/auth/gerbang_pin.dart';
import 'package:absensi_pengajian/features/auth/login_page.dart';
import 'package:absensi_pengajian/features/beranda/beranda_page.dart';
import 'package:absensi_pengajian/features/laporan/laporan_page.dart';
import 'package:absensi_pengajian/features/pengaturan/pengaturan_page.dart';
import 'package:absensi_pengajian/features/sesi/sesi_page.dart';
import 'package:absensi_pengajian/features/sinkron/sinkron_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bantu/roboto.dart';

const _pin = '135790';

String _jwt(int exp) {
  String b(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${b({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${b({'sub': 'u1', 'exp': exp})}.c2ln';
}

String _loginBaru() {
  final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
  return jsonEncode({
    'access_token': _jwt(exp),
    'expires_in': 3600,
    'expires_at': exp,
    'refresh_token': 'r',
    'token_type': 'bearer',
    'user': {
      'id': 'u1',
      'aud': 'authenticated',
      'email': 'uji@contoh.test',
      'created_at': '2026-01-01T00:00:00Z',
      'app_metadata': <String, Object>{},
      'user_metadata': <String, Object>{},
    },
  });
}

/// Beri waktu database & stream, sambil menggambar ulang.
Future<void> _tunggu(WidgetTester t, [int kali = 15]) async {
  for (var i = 0; i < kali; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late AppDatabase db;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await muatRoboto();
    await Supabase.initialize(
      url: 'http://localhost:1',
      publishableKey: 'x',
      debug: false,
      httpClient: MockClient(
        (r) async => http.Response(
          r.url.path.contains('/auth/v1/token') ? _loginBaru() : '{}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
      ),
    );
  });

  Future<void> masuk(WidgetTester t) => t.runAsync(
    () => Supabase.instance.client.auth.signInWithPassword(
      email: 'uji@contoh.test',
      password: 'x',
    ),
  );

  Future<void> bukaApp(WidgetTester t, {LayananSinkron? layanan}) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    db = AppDatabase(NativeDatabase.memory());
    await t.runAsync(() async {
      await PinService(db).atur(_pin);
      await db.simpanJamaah(nama: 'Ahmad Uji', setujuBiometrik: false);
      await db.simpanJamaah(nama: 'Budi Uji', setujuBiometrik: false);
    });
    await masuk(t);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          if (layanan != null) ...[
            layananSinkronProvider.overrideWithValue(layanan),
            modeCobaProvider.overrideWith((_) => Stream.value(false)),
          ],
        ],
        child: const MaterialApp(home: GerbangAplikasi()),
      ),
    );
    await _tunggu(t);
    expect(find.byType(BerandaPage), findsOneWidget);
  }

  Future<void> tutupApp(WidgetTester t) async {
    Supabase.instance.client.auth.stopAutoRefresh();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 15));
    await t.runAsync(db.close);
  }

  testWidgets('token gagal diperpanjang saat offline: beranda tetap tampil', (
    t,
  ) async {
    await bukaApp(t);
    final beranda = t.element(find.byType(BerandaPage));
    for (var i = 0; i < 3; i++) {
      // ignore: invalid_use_of_internal_member
      Supabase.instance.client.auth.notifyException(
        AuthRetryableFetchException(message: 'Failed host lookup'),
      );
      await _tunggu(t, 5);
      expect(t.element(find.byType(BerandaPage)), same(beranda));
    }
    await tutupApp(t);
  });

  testWidgets('keluar akun lalu login lagi: beranda tampil tanpa galat', (
    t,
  ) async {
    await bukaApp(t);
    for (var i = 0; i < 2; i++) {
      await t.runAsync(() => Supabase.instance.client.auth.signOut());
      await _tunggu(t);
      expect(find.byType(LoginPage), findsOneWidget);
      await masuk(t);
      await _tunggu(t);
      expect(find.byType(BerandaPage), findsOneWidget);
      expect(t.takeException(), isNull);
    }
    await tutupApp(t);
  });

  testWidgets('absen manual minta PIN, dan lagi setelah app ke latar', (
    t,
  ) async {
    await bukaApp(t);
    Future<int?> hadir() =>
        t.runAsync(() => db.jumlahHadir(formatTanggal(DateTime.now())));

    final sesi = await t.runAsync(() => db.bukaSesi());
    final nav = Navigator.of(t.element(find.byType(BerandaPage)));
    nav.push(
      MaterialPageRoute<void>(builder: (_) => SesiPage(idSesi: sesi!.id)),
    );
    await _tunggu(t);

    await t.tap(find.text('Hadir').last);
    await _tunggu(t);
    expect(find.text('Catat hadir'), findsNothing);
    await t.tap(find.text('Batal'));
    await _tunggu(t);
    expect(await hadir(), 0);

    await t.tap(find.text('Hadir').last);
    await _tunggu(t);
    await t.enterText(find.byType(TextField).last, _pin);
    await _tunggu(t, 30);
    expect(await hadir(), 1);

    // Orang berikutnya cukup konfirmasi.
    await t.tap(find.text('Hadir').last);
    await _tunggu(t);
    expect(find.text('Catat hadir'), findsOneWidget);
    await t.tap(find.text('Batal'));
    await _tunggu(t);

    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await _tunggu(t);
    await t.tap(find.text('Hadir').last);
    await _tunggu(t);
    expect(find.text('Catat hadir'), findsNothing);
    expect(find.text('PIN admin'), findsOneWidget);
    expect(await hadir(), 1);
    await tutupApp(t);
  });

  testWidgets('tutup sesi: Nanti tidak mengirim, Kirim sekarang mengirim', (
    t,
  ) async {
    final mode = <bool>[];
    final layanan = LayananSinkron(
      jalankan: ({required kirim, required kabar}) async {
        mode.add(kirim);
        return const HasilSinkron(diterima: {}, terkirim: {});
      },
      boleh: () async => false,
      jaringan: const Stream.empty(),
    );
    await bukaApp(t, layanan: layanan);

    Future<void> tutupSesi() async {
      final sesi = await t.runAsync(() => db.bukaSesi());
      Navigator.of(t.element(find.byType(BerandaPage))).push(
        MaterialPageRoute<void>(builder: (_) => SesiPage(idSesi: sesi!.id)),
      );
      await _tunggu(t);
      await t.tap(find.text('Tutup'));
      await _tunggu(t);
      await t.enterText(find.byType(TextField).last, _pin);
      await _tunggu(t, 30);
      expect(find.text('Sesi ditutup'), findsOneWidget);
    }

    await tutupSesi();
    await t.tap(find.text('Nanti'));
    await _tunggu(t);
    expect(find.byType(SesiPage), findsNothing);
    expect(find.text('3 data belum dikirim'), findsOneWidget);
    expect(mode, isEmpty);

    await tutupSesi();
    await t.tap(find.text('Kirim sekarang'));
    await _tunggu(t);
    expect(find.byType(SinkronPage), findsOneWidget);
    expect(mode, [true], reason: 'dikirim sekali');
    expect(t.takeException(), isNull);

    // Kembali langsung ke beranda, bukan ke sesi yang sudah ditutup.
    Navigator.of(t.element(find.byType(SinkronPage))).pop();
    await _tunggu(t);
    expect(find.byType(SesiPage), findsNothing);
    expect(find.byType(BerandaPage), findsOneWidget);
    await tutupApp(t);
    await layanan.tutup();
  });

  testWidgets('PIN salah: keyboard tetap terbuka, bisa langsung diulang', (
    t,
  ) async {
    await bukaApp(t);
    Navigator.of(t.element(find.byType(BerandaPage))).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const GerbangPin(judul: 'Laporan', child: Text('isi laporan')),
      ),
    );
    await _tunggu(t);
    expect(t.testTextInput.isVisible, isTrue);
    // Lewat keyboard yang sedang terbuka, tanpa mengetuk kolomnya lagi.
    t.testTextInput.enterText('000000');
    await t.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(t.testTextInput.isVisible, isTrue);
    t.testTextInput.enterText('00000');
    await _tunggu(t, 30);
    expect(find.textContaining('PIN salah (4'), findsOneWidget);
    expect(t.testTextInput.isVisible, isTrue);

    t.testTextInput.enterText(_pin);
    await _tunggu(t, 30);
    expect(find.text('isi laporan'), findsOneWidget);
    await tutupApp(t);
  });

  testWidgets(
    'suara absen: bawaan nyala, bisa dimatikan, contoh saat dinyalakan',
    (t) async {
      final diputar = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('absensi/suara'),
        (c) async {
          if (c.method == 'putar') diputar.add(c.arguments as String);
          return null;
        },
      );
      await bukaApp(t);
      Navigator.of(
        t.element(find.byType(BerandaPage)),
      ).push(MaterialPageRoute<void>(builder: (_) => const PengaturanPage()));
      await _tunggu(t);
      final saklar = find.widgetWithText(SwitchListTile, 'Suara saat absen');
      expect(t.widget<SwitchListTile>(saklar).value, isTrue);

      await t.tap(saklar);
      await _tunggu(t);
      expect(await t.runAsync(() => db.suaraAbsen()), isFalse);
      expect(diputar, isEmpty);
      await t.tap(saklar);
      await _tunggu(t);
      expect(await t.runAsync(() => db.suaraAbsen()), isTrue);
      expect(diputar, ['berhasil']);
      await tutupApp(t);
    },
  );

  for (final laporanDulu in [false, true]) {
    testWidgets('ketelitian yang digeser langsung tampil & tersimpan'
        '${laporanDulu ? ', walau Laporan sudah dibuka' : ''}', (t) async {
      await bukaApp(t);
      final nav = Navigator.of(t.element(find.byType(BerandaPage)));
      Future<void> buka(Widget halaman) async {
        nav.push(MaterialPageRoute<void>(builder: (_) => halaman));
        await _tunggu(t);
      }

      if (laporanDulu) {
        await buka(const LaporanPage());
        nav.pop();
        await _tunggu(t);
      }
      await buka(const PengaturanPage());
      expect(find.text('Normal · 0.75'), findsOneWidget);

      await t.drag(find.byType(Slider), const Offset(-60, 0));
      await _tunggu(t);
      final ambang = (await t.runAsync(() => db.ambangSkor()))!;
      expect(ambang, lessThan(0.75));
      expect(find.textContaining(ambang.toStringAsFixed(2)), findsOneWidget);
      await tutupApp(t);
    });
  }
}
