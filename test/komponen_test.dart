import 'package:absensi_pengajian/core/ui/komponen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('gelar diabaikan untuk urutan & inisial', () {
    expect(tanpaGelar('Bpk. H. Agung M'), 'Agung M');
    expect(tanpaGelar('Ibu Siti'), 'Siti');
    expect(tanpaGelar('Hj.'), 'Hj.');
    expect(tanpaGelar('Hasan'), 'Hasan');
    expect(inisial('Bpk. Agung Mulyono'), 'AM');
    expect(inisial(''), '?');
  });

  test('judul huruf disisipkan di antara kelompok', () {
    expect(kelompokkanPerHuruf(['agus', 'ali', 'budi'], (s) => s[0]), [
      'a',
      'agus',
      'ali',
      'b',
      'budi',
    ]);
  });
}
