import 'package:absensi_pengajian/core/face/pembatas_deteksi.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Duration sekarang;
  late PembatasDeteksi p;

  setUp(() {
    sekarang = Duration.zero;
    p = PembatasDeteksi(
      jeda: const Duration(milliseconds: 200),
      waktu: () => sekarang,
    );
  });

  void maju(int ms) => sekarang += Duration(milliseconds: ms);

  test('awalnya setiap frame diperiksa', () {
    expect(p.boleh, isTrue);
  });

  test('tanpa wajah, frame berikutnya ditunda sampai jeda lewat', () {
    p.catat(adaWajah: false);
    expect(p.boleh, isFalse);
    maju(199);
    expect(p.boleh, isFalse);
    maju(1);
    expect(p.boleh, isTrue);
  });

  test('ada wajah: setiap frame diperiksa', () {
    p.catat(adaWajah: false);
    maju(200);
    p.catat(adaWajah: true);
    expect(p.boleh, isTrue);
    maju(16);
    expect(p.boleh, isTrue);
  });

  test('ulang membuat frame berikutnya langsung diperiksa', () {
    p.catat(adaWajah: false);
    p.ulang();
    expect(p.boleh, isTrue);
  });

  test('tanpa jam buatan memakai waktu nyata', () async {
    final nyata = PembatasDeteksi(jeda: const Duration(milliseconds: 30));
    nyata.catat(adaWajah: false);
    expect(nyata.boleh, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(nyata.boleh, isTrue);
  });
}
