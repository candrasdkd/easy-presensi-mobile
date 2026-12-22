import 'dart:convert';

import 'package:absensi_pengajian/features/wajah/baris_pratinjau.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// PNG 1×1 piksel.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

void main() {
  Future<List<Size>> pasang(WidgetTester tester, double lebar) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: lebar,
            child: BarisPratinjau(List.filled(5, _png)),
          ),
        ),
      ),
    );
    return [
      for (final e in find.byType(AspectRatio).evaluate())
        tester.getSize(find.byWidget(e.widget)),
    ];
  }

  testWidgets('5 sampel di layar sempit: mengecil, tidak meluber', (
    tester,
  ) async {
    // Lebar panel hasil daftar wajah di HP 360dp.
    final ukuran = await pasang(tester, 288);
    expect(tester.takeException(), isNull);
    expect(ukuran, hasLength(5));
    for (final u in ukuran) {
      expect(u.width, closeTo((288 - 4 * 12) / 5, 0.01));
      expect(u.height, u.width);
    }
  });

  testWidgets('layar lebar: ukuran penuh, tidak membesar', (tester) async {
    final ukuran = await pasang(tester, 600);
    expect(tester.takeException(), isNull);
    expect(ukuran.map((u) => u.width), everyElement(72));
  });
}
