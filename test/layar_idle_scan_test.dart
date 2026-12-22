import 'package:absensi_pengajian/features/sesi/absensi_scan_page.dart';
import 'package:absensi_pengajian/features/sinkron/penanda_sinkron.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pasang(WidgetTester tester) => tester.pumpWidget(
    ProviderScope(
      overrides: [penandaSinkronProvider.overrideWith((ref) => null)],
      child: MaterialApp(
        home: LayarIdleScan(
          tanggal: 'Selasa, 22 Des 2026',
          hadir: 1,
          total: 158,
          onTap: () {},
        ),
      ),
    ),
  );

  testWidgets('layar istirahat tidak menggambar ulang terus-menerus', (
    tester,
  ) async {
    await pasang(tester);
    await tester.pump();
    expect(
      tester.binding.hasScheduledFrame,
      isFalse,
      reason:
          'layar ini tampil berjam-jam, animasi terus-menerus bikin HP berat',
    );

    // Sesekali tombolnya berdenyut, lalu diam lagi.
    await tester.pump(const Duration(seconds: 8));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('keyboard dialog PIN tidak membuat layar istirahat luber', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(384, 780);
    tester.view.viewInsets = const FakeViewPadding(bottom: 350);
    addTearDown(tester.view.reset);

    await pasang(tester);
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });
}
