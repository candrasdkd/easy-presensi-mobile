import 'package:absensi_pengajian/core/versi/versi.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bandingkanVersi', () {
    expect(bandingkanVersi('1.0.0', '1.1.0'), lessThan(0));
    expect(bandingkanVersi('1.10.0', '1.9.9'), greaterThan(0));
    expect(bandingkanVersi('1.1', '1.1.0'), 0);
    expect(bandingkanVersi('1.1.0+5', '1.1.0'), 0);
    expect(bandingkanVersi('2.0.0', '1.99.99'), greaterThan(0));
  });

  test('adaBaru & wajibUpdate', () {
    const info = InfoVersi(terbaru: '1.2.0', minimal: '1.1.0');
    expect(info.adaBaru('1.1.0'), isTrue);
    expect(info.wajibUpdate('1.1.0'), isFalse);
    expect(info.wajibUpdate('1.0.9'), isTrue);
    expect(info.adaBaru('1.2.0'), isFalse);
    expect(info.adaBaru('1.3.0'), isFalse);
  });
}
