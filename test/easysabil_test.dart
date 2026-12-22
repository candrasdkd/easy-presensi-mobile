import 'package:absensi_pengajian/core/easysabil/easysabil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('slug & id sesi sama dengan EasySabil', () {
    expect(slugKelompok('  Kelompok   1 '), 'kelompok-1');
    expect(
      idSesiEasySabil('2026-12-20', 'Kelompok 1'),
      '2026-12-20__kelompok-1',
    );
    expect(labelHari('2026-12-20'), 'Minggu');
    expect(labelHari('2026-12-22'), 'Selasa');
  });

  test('hanya kosong atau A yang diisi H; H/I/S dipertahankan', () {
    HadirKirim h(String id) =>
        HadirKirim(idSensus: id, kelompok: 'K1', jam: '19:00');
    final (isi, lewat) = pilihYangDiisi(
      [h('a'), h('b'), h('c'), h('d'), h('e'), h('a')],
      {'a': 'I', 'b': 'A', 'c': 'S', 'd': 'H'},
    );
    expect(isi.map((x) => x.idSensus), ['b', 'e']);
    expect(lewat, 3);
  });
}
