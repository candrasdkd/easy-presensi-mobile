import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/features/beranda/beranda_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bantu/roboto.dart';

void main() {
  setUpAll(muatRoboto);

  String tgl(int hariLalu) =>
      formatTanggal(DateTime.now().subtract(Duration(days: hariLalu)));
  List<(String, int)> data(List<int> hadir) => [
    for (final (i, h) in hadir.indexed) (tgl(7 * (hadir.length - 1 - i)), h),
  ];

  Future<int Function()> pasang(
    WidgetTester t,
    List<(String, int)> riwayat, {
    int total = 158,
    double huruf = 1,
    double lebar = 390,
  }) async {
    t.view.physicalSize = Size(lebar, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var ketuk = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Roboto'),
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: huruf,
          child: Scaffold(
            body: SingleChildScrollView(
              child: KartuRiwayat(
                riwayat: riwayat,
                totalJamaah: total,
                onTap: () => ketuk++,
              ),
            ),
          ),
        ),
      ),
    );
    return () => ketuk;
  }

  testWidgets('kosong: dijelaskan, tidak membuka laporan kosong', (t) async {
    final ketuk = await pasang(t, const []);
    expect(find.text('Belum ada pertemuan'), findsOneWidget);
    expect(find.textContaining('Setelah sesi pertama'), findsOneWidget);
    expect(find.text('Laporan'), findsNothing);
    await t.tap(find.text('Kehadiran terakhir'));
    expect(ketuk(), 0);
  });

  testWidgets('sedikit: daftar, yang terbaru di atas', (t) async {
    final ketuk = await pasang(t, data([3, 1]));
    expect(find.text('Rata-rata 2 orang per pertemuan'), findsOneWidget);
    final baru = t.getTopLeft(find.textContaining('1 dari 158')).dy;
    final lama = t.getTopLeft(find.textContaining('3 dari 158')).dy;
    expect(baru, lessThan(lama));
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
    await t.tap(find.text('Laporan'));
    expect(ketuk(), 1);
  });

  testWidgets('garis: 0 hadir kosong, lebih dari total tidak melewati penuh', (
    t,
  ) async {
    await pasang(t, data([0, 9]), total: 5);
    final nilai = t
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .map((g) => g.value);
    expect(nilai, [1.0, 0.0]);
  });

  testWidgets('mulai 4 pertemuan: grafik batang', (t) async {
    await pasang(t, data([1, 1, 2, 1]));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Rata-rata 1,3 orang per pertemuan'), findsOneWidget);
    await pasang(t, data([120, 98, 131, 116]));
    expect(find.text('Rata-rata 116 orang per pertemuan'), findsOneWidget);
  });

  testWidgets('muat di layar kecil dengan huruf besar', (t) async {
    for (final d in [
      <int>[],
      [1],
      [120, 98, 131],
      [120, 98, 131, 140, 77, 158],
    ]) {
      await pasang(t, data(d), huruf: 2, lebar: 320);
      expect(t.takeException(), isNull, reason: '$d');
    }
  });
}
