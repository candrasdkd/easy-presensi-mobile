import 'dart:async';

import 'package:absensi_pengajian/app/providers.dart';
import 'package:absensi_pengajian/core/versi/versi.dart';
import 'package:absensi_pengajian/features/versi/versi_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<InfoVersi?> info;

  setUp(() => info = StreamController<InfoVersi?>());
  tearDown(() => info.close());

  Future<void> pasang(WidgetTester t) => t.pumpWidget(
    ProviderScope(
      overrides: [infoVersiProvider.overrideWith((_) => info.stream)],
      child: const MaterialApp(
        home: PengingatUpdate(child: Scaffold(body: Text('Beranda'))),
      ),
    ),
  );

  testWidgets('versi sama atau lebih baru: tidak muncul apa-apa', (t) async {
    await pasang(t);
    info.add(const InfoVersi(terbaru: versiRilis, minimal: '0.0.0'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    info.add(const InfoVersi(terbaru: '0.0.1', minimal: '0.0.0'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('versi lama: modal muncul sekali per versi', (t) async {
    await pasang(t);
    info.add(const InfoVersi(terbaru: '99.0.0', minimal: '0.0.0'));
    await t.pumpAndSettle();
    expect(find.text('Versi baru tersedia'), findsOneWidget);

    await t.tap(find.text('Nanti'));
    await t.pumpAndSettle();
    // Sinkron berikutnya membawa info yang sama.
    info.add(const InfoVersi(terbaru: '99.0.0', minimal: '0.0.0'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    info.add(const InfoVersi(terbaru: '99.1.0', minimal: '0.0.0'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('di bawah versi minimal: modal wajib update', (t) async {
    await pasang(t);
    info.add(const InfoVersi(terbaru: '99.0.0', minimal: '98.0.0'));
    await t.pumpAndSettle();
    expect(find.text('Wajib update dulu'), findsOneWidget);
  });

  testWidgets('halaman lain terbuka: ditunda sampai kembali', (t) async {
    await pasang(t);
    final nav = t.state<NavigatorState>(find.byType(Navigator));
    unawaited(
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Scan')),
        ),
      ),
    );
    await t.pumpAndSettle();
    info.add(const InfoVersi(terbaru: '99.0.0', minimal: '0.0.0'));
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    nav.pop();
    await t.pumpAndSettle();
    expect(find.text('Versi baru tersedia'), findsOneWidget);
  });
}
