import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/db/laporan_db.dart';
import 'package:absensi_pengajian/core/db/sesi_db.dart';
import 'package:absensi_pengajian/core/format.dart';
import 'package:absensi_pengajian/features/laporan/laporan_page.dart';
import 'package:absensi_pengajian/features/laporan/rincian_laporan.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bantu/roboto.dart';

const _nama = ['Ahmad', 'Budi', 'Citra', 'Dewi', 'Eko'];

/// Nov 2026: 1 pertemuan, 2 hadir. Des 2026: 4 pertemuan; Ahmad selalu
/// hadir, Budi 2x, Citra 1x, Dewi dan Eko tidak pernah.
Future<Map<(int, int), RekapBulan>> _siapkan() async {
  final db = AppDatabase(NativeDatabase.memory());
  final id = {
    for (final (i, n) in _nama.indexed)
      n: await db.simpanJamaah(
        nama: n,
        setujuBiometrik: true,
        jenjang: i < 3 ? 'Dewasa' : 'Remaja',
      ),
  };
  Future<void> pertemuan(DateTime t, List<String> hadir) async {
    final s = await db.bukaSesi(waktu: t);
    for (final n in hadir) {
      await db.absen(s, id[n]!, cara: n == 'Ahmad' ? 'wajah' : 'manual');
    }
    await db.tutupSesi(s.id, waktu: t.add(const Duration(hours: 2)));
  }

  await pertemuan(DateTime(2026, 11, 28, 19), ['Ahmad', 'Dewi']);
  await pertemuan(DateTime(2026, 12, 1, 19), ['Ahmad', 'Budi', 'Citra']);
  await pertemuan(DateTime(2026, 12, 8, 19), ['Ahmad', 'Budi']);
  await pertemuan(DateTime(2026, 12, 15, 19), ['Ahmad']);
  await pertemuan(DateTime(2026, 12, 16, 19), ['Ahmad']);
  final hasil = {
    for (final b in const [(2026, 10), (2026, 11), (2026, 12)])
      b: await db.rekapBulan(b.$1, b.$2),
  };
  await db.close();
  return hasil;
}

void main() {
  late Map<(int, int), RekapBulan> data;
  setUpAll(() async {
    await muatRoboto();
    data = await _siapkan();
  });

  Future<void> buka(
    WidgetTester t, {
    List<(int, int)> tersedia = const [(2026, 12), (2026, 11)],
    double lebar = 390,
    double huruf = 1,
  }) async {
    t.view.physicalSize = Size(lebar, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          bulanTersediaProvider.overrideWith((_) => Stream.value(tersedia)),
          rekapBulanProvider.overrideWith(
            (_, b) => Stream.value(
              (tersedia.contains(b) ? data[b] : null) ??
                  RekapBulan(
                    tahun: b.$1,
                    bulan: b.$2,
                    pertemuan: const [],
                    jamaah: const [],
                  ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: ThemeData(fontFamily: 'Roboto'),
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: huruf,
            child: const LaporanPage(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  List<String> namaTampil(WidgetTester t) {
    final letak = {
      for (final n in _nama)
        if (find.text(n).evaluate().isNotEmpty)
          n: t.getTopLeft(find.text(n)).dy,
    };
    return letak.keys.toList()..sort((a, b) => letak[a]!.compareTo(letak[b]!));
  }

  test('kelompok kerajinan', () {
    final r = data[(2026, 12)]!;
    expect(
      {for (final b in r.jamaah) b.jamaah.nama: r.kerajinan(b)},
      {
        'Ahmad': Kerajinan.rajin,
        'Budi': Kerajinan.kadang,
        'Citra': Kerajinan.jarang,
        'Dewi': Kerajinan.belum,
        'Eko': Kerajinan.belum,
      },
    );
  });

  test('rata-rata memakai koma, dibulatkan kalau banyak', () {
    expect([1.0, 1.75, 116.3].map(formatRata), ['1', '1,8', '116']);
  });

  testWidgets('ringkasan lalu pertemuan, yang terbaru di atas', (t) async {
    await buka(t);
    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.textContaining('1,8 dari 5'), findsOneWidget);
    expect(find.text('Dihitung dari 4 pertemuan'), findsOneWidget);
    expect(
      t.getTopLeft(find.textContaining('3 dari 5')).dy,
      greaterThan(t.getTopLeft(find.textContaining('2 dari 5')).dy),
    );
  });

  testWidgets('rincian pertemuan: yang hadir dan yang tidak', (t) async {
    await buka(t);
    await t.ensureVisible(find.textContaining('2 dari 5'));
    await t.tap(find.textContaining('2 dari 5'));
    await t.pumpAndSettle();
    expect(find.text('Hadir (2)'), findsOneWidget);
    expect(namaTampil(t), ['Ahmad', 'Budi']);
    expect(find.text('Kirim ke EasySabil'), findsOneWidget);

    await t.tap(find.text('Tidak hadir (3)'));
    await t.pumpAndSettle();
    expect(namaTampil(t), ['Citra', 'Dewi', 'Eko']);
  });

  testWidgets('jamaah: kelompok, urutan, jenjang, dan pencarian', (t) async {
    await buka(t);
    await t.tap(find.text('Jamaah'));
    await t.pumpAndSettle();
    expect(namaTampil(t), _nama);

    await t.tap(find.text('Paling sering hadir'));
    await t.pumpAndSettle();
    await t.tap(find.text('Paling jarang hadir'));
    await t.pumpAndSettle();
    expect(namaTampil(t), ['Dewi', 'Eko', 'Citra', 'Budi', 'Ahmad']);

    await t.tap(find.text('Kadang 1'));
    await t.pumpAndSettle();
    expect(namaTampil(t), ['Budi']);
    expect(find.text('1 jamaah · hadir 50–74%'), findsOneWidget);
    await t.tap(find.text('Semua 5'));
    await t.pumpAndSettle();

    await t.tap(find.text('Semua jenjang'));
    await t.pumpAndSettle();
    await t.tap(find.text('Remaja').last);
    await t.pumpAndSettle();
    expect(namaTampil(t), ['Dewi', 'Eko']);
    // Kelompok tanpa isi tidak ditampilkan.
    expect(find.textContaining('Rajin'), findsNothing);

    await t.enterText(find.byType(TextField), 'ek');
    await t.pumpAndSettle();
    expect(namaTampil(t), ['Eko']);
    await t.enterText(find.byType(TextField), 'zz');
    await t.pumpAndSettle();
    expect(find.text('Tidak ada jamaah yang cocok'), findsOneWidget);
    await t.tap(find.byTooltip('Hapus pencarian'));
    await t.pumpAndSettle();
    expect(namaTampil(t), ['Dewi', 'Eko']);
  });

  testWidgets('rincian jamaah: hadir atau tidak di tiap tanggal', (t) async {
    await buka(t);
    await t.tap(find.text('Jamaah'));
    await t.pumpAndSettle();
    await t.tap(find.text('Budi'));
    await t.pumpAndSettle();
    expect(
      find.text('Hadir 2 dari 4 pertemuan di Desember 2026'),
      findsOneWidget,
    );
    final lembar = find.byType(RincianJamaah);
    expect(
      find.descendant(of: lembar, matching: find.text('Tidak hadir')),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: lembar, matching: find.text('Diabsen manual')),
      findsNWidgets(2),
    );
  });

  testWidgets('bulan: berhenti di ujung, kosong punya jalan kembali', (
    t,
  ) async {
    await buka(t, tersedia: const [(2026, 12), (2026, 11), (2026, 9)]);
    IconButton tombol(String s) => t.widget(
      find
          .ancestor(of: find.byTooltip(s), matching: find.byType(IconButton))
          .first,
    );
    await t.tap(find.byTooltip('Bulan sebelumnya'));
    await t.pumpAndSettle();
    expect(find.text('Baru 1 pertemuan'), findsOneWidget);
    await t.tap(find.text('Jamaah'));
    await t.pumpAndSettle();
    expect(find.text('Hadir 2'), findsOneWidget);
    expect(find.text('Belum hadir 3'), findsOneWidget);

    await t.tap(find.byTooltip('Bulan sebelumnya'));
    await t.pumpAndSettle();
    expect(find.text('Tidak ada pertemuan di bulan ini'), findsOneWidget);
    expect(find.text('Bagikan Excel'), findsNothing);
    await t.tap(find.byTooltip('Bulan sebelumnya'));
    await t.pumpAndSettle();
    expect(tombol('Bulan sebelumnya').onPressed, isNull);
    await t.tap(find.text('Lihat Desember 2026'));
    await t.pumpAndSettle();
    expect(find.text('Dihitung dari 4 pertemuan'), findsOneWidget);
  });

  testWidgets('belum pernah ada pertemuan', (t) async {
    await buka(t, tersedia: const []);
    expect(find.textContaining('Belum ada pertemuan'), findsOneWidget);
    expect(find.textContaining('Lihat '), findsNothing);
  });

  testWidgets('muat di layar kecil dengan huruf besar', (t) async {
    await buka(t, lebar: 320, huruf: 2);
    expect(t.takeException(), isNull);
    await t.tap(find.text('Jamaah'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
