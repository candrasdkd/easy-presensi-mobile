import 'dart:typed_data';

import 'package:absensi_pengajian/app/providers.dart';
import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/face/face_embedder.dart';
import 'package:absensi_pengajian/core/face/face_matcher.dart';
import 'package:absensi_pengajian/core/face/face_scan_controller.dart';
import 'package:absensi_pengajian/features/jamaah/jamaah_form_page.dart';
import 'package:absensi_pengajian/features/wajah/daftar_wajah_page.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'bantu/roboto.dart';

const _versi = FaceEmbedder.versiModel;

/// Sidik dengan kemiripan [s] terhadap sumbu 0, sisanya di sumbu [sumbu].
Float32List _sidik(double s, [int sumbu = 1]) => normalisasiL2([
  for (var i = 0; i < 192; i++)
    i == 0 ? s : (i == sumbu ? (1 - s * s).abs() : 0),
]);

final _foto = Uint8List.fromList(img.encodeJpg(img.Image(width: 4, height: 4)));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  setUpAll(muatRoboto);
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<String> jamaah() async {
    final id = await db.simpanJamaah(nama: 'Ahmad', setujuBiometrik: true);
    await db.gantiWajah(id, [_sidik(1)], versiModel: _versi);
    return id;
  }

  test('tambahWajah menyimpan di samping sampel lama', () async {
    final id = await jamaah();
    await db.tambahWajah(id, [_sidik(0.5), _sidik(0.4)], versiModel: _versi);

    final w = await db.wajahAktif(id);
    expect(w, hasLength(3));
    expect(w.every((x) => x.sumber == 'daftar' && x.statusUpload == 0), isTrue);

    // Dikenali di kedua tempat.
    final sampel = await db.semuaSampelWajah(versiModel: _versi);
    for (final s in [_sidik(1), _sidik(0.45)]) {
      expect(const FaceMatcher().cocokkan(s, sampel).status, StatusCocok.hadir);
    }
  });

  test('lebih dari batas: yang paling lama dibuang, otomatis tetap', () async {
    final id = await jamaah();
    await db.belajarSampelWajah(id, _sidik(0.6, 9), versiModel: _versi);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    await db.tambahWajah(
      id,
      [for (var i = 2; i < 5; i++) _sidik(0.1, i)],
      versiModel: _versi,
      maks: 3,
    );

    final w = await db.wajahAktif(id);
    expect(w.where((x) => x.sumber == 'daftar'), hasLength(3));
    expect(w.where((x) => x.sumber == 'otomatis'), hasLength(1));
    final dibuang = (await db.select(db.wajah).get()).where((x) => x.deleted);
    expect(dibuang.single.embedding, isEmpty);
    expect(dibuang.single.statusUpload, 0);
  });

  group('formulir jamaah', () {
    Future<void> tunggu(WidgetTester t) async {
      for (var i = 0; i < 12; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    Future<String> buka(WidgetTester t) async {
      t.view
        ..physicalSize = const Size(320, 1600)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      // Kamera & ML Kit tidak ada di tes.
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('google_mlkit_face_detector'),
        (_) async => null,
      );
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/camera'),
        (_) async => throw PlatformException(code: 'tanpa_kamera'),
      );
      final id = (await t.runAsync(jamaah))!;
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            home: Builder(
              builder: (c) => TextButton(
                onPressed: () => Navigator.of(c).push(
                  MaterialPageRoute<void>(
                    builder: (_) => JamaahFormPage(idJamaah: id),
                  ),
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('buka'));
      await tunggu(t);
      return id;
    }

    /// Tekan [tombol], lalu selesaikan halaman kamera dengan [sidik].
    Future<void> scan(WidgetTester t, String tombol, Float32List sidik) async {
      await t.ensureVisible(find.text(tombol));
      await t.tap(find.text(tombol));
      await tunggu(t);
      Navigator.of(
        t.element(find.byType(DaftarWajahPage)),
      ).pop([SidikWajah(embedding: sidik, pratinjauJpg: _foto, durasiMs: 1)]);
      await tunggu(t);
    }

    Future<List<WajahRow>> simpan(WidgetTester t, String id) async {
      await t.tap(find.text('Simpan'));
      await tunggu(t);
      return (await t.runAsync(() => db.wajahAktif(id)))!;
    }

    testWidgets('Tambah wajah: yang lama tetap ada', (t) async {
      final id = await buka(t);
      await scan(t, 'Tambah wajah', _sidik(0.7));
      expect(find.textContaining('Pastikan ini'), findsNothing);
      expect(find.textContaining('ditambahkan ke wajah lama'), findsOneWidget);
      expect(await simpan(t, id), hasLength(2));
    });

    testWidgets('Daftar ulang: yang lama diganti', (t) async {
      final id = await buka(t);
      await scan(t, 'Daftar ulang dari awal', _sidik(0.7));
      expect(find.textContaining('menggantikan semua'), findsOneWidget);
      expect(await simpan(t, id), hasLength(1));
    });

    testWidgets('Tambah wajah orang lain: diperingatkan dulu', (t) async {
      final id = await buka(t);
      await scan(t, 'Tambah wajah', _sidik(0.1));
      expect(find.text('Pastikan ini Ahmad'), findsOneWidget);
      await t.tap(find.text('Batalkan'));
      await tunggu(t);
      expect(find.text('Tambah wajah'), findsOneWidget);
      expect(await simpan(t, id), hasLength(1));
    });

    testWidgets('batal tambah, hapus, lalu daftar: yang lama hilang', (
      t,
    ) async {
      final id = await buka(t);
      await scan(t, 'Tambah wajah', _sidik(0.7));
      for (var i = 0; i < 2; i++) {
        await t.tap(find.byTooltip('Hapus data wajah'));
        await t.pump();
      }
      await scan(t, 'Daftarkan wajah', _sidik(0.7));
      expect(await simpan(t, id), hasLength(1));
    });
  });
}
