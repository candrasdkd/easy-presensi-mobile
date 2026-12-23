import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/sinkron/layanan_sinkron.dart';
import 'package:absensi_pengajian/features/sinkron/keadaan_kirim.dart';
import 'package:absensi_pengajian/features/sinkron/sinkron_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bantu/roboto.dart';

void main() {
  final jam = DateTime(2026, 12, 22, 12);
  const ada = BelumTerkirim(absensi: 8, wajah: 2, jamaah: 2, sesi: 1);
  const kosong = BelumTerkirim();
  const larangan = 'PostgrestException(message: permission denied)';
  const putus = 'ClientException: Failed host lookup';

  KeadaanKirim k(
    StatusSinkron s, {
    BelumTerkirim belum = ada,
    DateTime? terakhir,
  }) => KeadaanKirim.dari(
    s,
    belum: belum,
    terakhir: terakhir ?? jam.subtract(const Duration(minutes: 3)),
    sekarang: jam,
  );

  test('rincian memakai kata yang dipahami', () {
    expect(ada.teks, '8 absen · 2 wajah · 2 data jamaah · 1 sesi');
    expect(kosong.teks, '');
  });

  test('belum dikirim: satu tombol utama', () {
    final x = k(const StatusSinkron());
    expect(
      (x.jenis, x.judul, x.tombol, x.utama),
      (JenisKirim.menunggu, '13 data belum dikirim', 'Kirim sekarang', true),
    );
  });

  test('unduhan otomatis tidak menutupi data yang belum dikirim', () {
    for (final s in const [
      StatusSinkron(berjalan: true, kabar: 'Mengambil data absensi…'),
      StatusSinkron(galat: larangan),
    ]) {
      expect(k(s).judul, '13 data belum dikirim');
      expect(k(s).tombol, 'Kirim sekarang');
    }
  });

  test('sedang mengirim: tanpa tombol', () {
    final x = k(
      const StatusSinkron(
        berjalan: true,
        kirim: true,
        kabar: 'Mengirim absensi…',
      ),
    );
    expect(
      (x.judul, x.keterangan, x.tombol),
      ('Sedang mengirim data', 'Mengirim absensi…', null),
    );
    String judul(String kabar) => k(
      StatusSinkron(berjalan: true, kirim: true, kabar: kabar),
      belum: kosong,
    ).judul;
    expect(judul('Mengambil data wajah…'), 'Sedang mengambil data');
    expect(judul('Mengirim absensi…'), 'Hampir selesai');
  });

  test('gagal kirim tetap terbaca; putus internet cukup dikirim lagi', () {
    final x = k(const StatusSinkron(galatKirim: larangan));
    expect((x.jenis, x.judul), (JenisKirim.gagal, 'Gagal mengirim data'));
    expect(x.keterangan, contains('tetap aman'));
    expect(
      k(const StatusSinkron(galatKirim: putus)).jenis,
      JenisKirim.menunggu,
    );
  });

  test('tanpa internet: data aman', () {
    expect(
      k(const StatusSinkron(online: false)).judul,
      '13 data menunggu internet',
    );
    expect(
      k(const StatusSinkron(galat: putus), belum: kosong).judul,
      'Tidak ada internet',
    );
  });

  test('semua terkirim, dan HP baru', () {
    final x = k(const StatusSinkron(), belum: kosong);
    expect(
      (x.judul, x.keterangan, x.utama),
      (
        'Semua data sudah terkirim',
        'Data terbaru diambil 3 menit lalu.',
        false,
      ),
    );
    final baru = KeadaanKirim.dari(const StatusSinkron(), belum: kosong);
    expect((baru.jenis, baru.tombol), (JenisKirim.kosong, 'Ambil data'));
  });

  testWidgets('kartu: rincian per jenis, muat di huruf besar & layar kecil', (
    t,
  ) async {
    await muatRoboto();
    t.view.physicalSize = const Size(320, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var tekan = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Roboto'),
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: 1.6,
          child: Scaffold(
            body: ListView(
              children: [
                KartuKirim(
                  keadaan: k(const StatusSinkron()),
                  belum: ada,
                  onTekan: () => tekan++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    for (final s in ['Absen', 'Wajah jamaah', 'Data jamaah']) {
      expect(find.text(s), findsOneWidget);
    }
    await t.scrollUntilVisible(find.text('Kirim sekarang'), 100);
    await t.tap(find.text('Kirim sekarang'));
    expect(tekan, 1);
  });
}
