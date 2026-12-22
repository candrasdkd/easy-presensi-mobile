import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Satu lembar Excel. Baris pertama dicetak tebal dan dibekukan.
class LembarXlsx {
  const LembarXlsx(this.nama, this.baris, {this.lebarKolom = const {}});

  final String nama;

  /// Isi sel: String, num, atau null (kosong).
  final List<List<Object?>> baris;

  /// Indeks kolom (0 = A) → lebar dalam karakter.
  final Map<int, double> lebarKolom;
}

/// Membuat file .xlsx minimal (tanpa library tambahan).
Uint8List tulisXlsx(List<LembarXlsx> lembar) {
  final a = Archive();
  void tambah(String path, String isi) {
    final b = utf8.encode(isi);
    a.addFile(ArchiveFile(path, b.length, b));
  }

  const ns = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  const nsR =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const nsPkg = 'http://schemas.openxmlformats.org/package/2006/relationships';

  tambah(
    '[Content_Types].xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '${[for (var i = 1; i <= lembar.length; i++) '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'].join()}'
        '</Types>',
  );
  tambah(
    '_rels/.rels',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="$nsPkg">'
        '<Relationship Id="rId1" Type="$nsR/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
  );
  tambah(
    'xl/workbook.xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="$ns" xmlns:r="$nsR"><sheets>'
        '${[for (var i = 0; i < lembar.length; i++) '<sheet name="${_esc(_namaLembar(lembar[i].nama))}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'].join()}'
        '</sheets></workbook>',
  );
  tambah(
    'xl/_rels/workbook.xml.rels',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="$nsPkg">'
        '${[for (var i = 0; i < lembar.length; i++) '<Relationship Id="rId${i + 1}" Type="$nsR/worksheet" Target="worksheets/sheet${i + 1}.xml"/>'].join()}'
        '<Relationship Id="rId${lembar.length + 1}" Type="$nsR/styles" Target="styles.xml"/>'
        '</Relationships>',
  );
  // Gaya 0 = biasa, 1 = tebal berlatar hijau muda (judul kolom).
  tambah(
    'xl/styles.xml',
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<styleSheet xmlns="$ns">'
        '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>'
        '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
        '<fills count="3"><fill><patternFill patternType="none"/></fill>'
        '<fill><patternFill patternType="gray125"/></fill>'
        '<fill><patternFill patternType="solid"><fgColor rgb="FFD7F5E3"/></patternFill></fill></fills>'
        '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
        '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
        '<cellXfs count="2">'
        '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
        '<xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/>'
        '</cellXfs>'
        '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
        '</styleSheet>',
  );

  for (var i = 0; i < lembar.length; i++) {
    tambah('xl/worksheets/sheet${i + 1}.xml', _lembar(lembar[i], ns));
  }
  return Uint8List.fromList(ZipEncoder().encode(a));
}

String _lembar(LembarXlsx l, String ns) {
  final b = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write('<worksheet xmlns="$ns">')
    ..write(
      '<sheetViews><sheetView workbookViewId="0">'
      '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>'
      '</sheetView></sheetViews>',
    );
  if (l.lebarKolom.isNotEmpty) {
    b.write('<cols>');
    for (final e
        in (l.lebarKolom.entries.toList()
          ..sort((x, y) => x.key.compareTo(y.key)))) {
      b.write(
        '<col min="${e.key + 1}" max="${e.key + 1}" '
        'width="${e.value}" customWidth="1"/>',
      );
    }
    b.write('</cols>');
  }
  b.write('<sheetData>');
  for (var r = 0; r < l.baris.length; r++) {
    b.write('<row r="${r + 1}">');
    final row = l.baris[r];
    for (var c = 0; c < row.length; c++) {
      final v = row[c];
      if (v == null) continue;
      final ref = '${kolomHuruf(c)}${r + 1}';
      final s = r == 0 ? ' s="1"' : '';
      if (v is num) {
        b.write('<c r="$ref"$s><v>$v</v></c>');
      } else {
        b.write(
          '<c r="$ref" t="inlineStr"$s><is><t xml:space="preserve">'
          '${_esc(v.toString())}</t></is></c>',
        );
      }
    }
    b.write('</row>');
  }
  b.write('</sheetData></worksheet>');
  return b.toString();
}

/// 0 → A, 25 → Z, 26 → AA.
String kolomHuruf(int i) {
  var n = i + 1;
  var s = '';
  while (n > 0) {
    final m = (n - 1) % 26;
    s = String.fromCharCode(65 + m) + s;
    n = (n - 1) ~/ 26;
  }
  return s;
}

/// Nama lembar Excel: maks 31 karakter, tanpa : \ / ? * [ ].
String _namaLembar(String s) =>
    s.replaceAll(RegExp(r'[:\\/?*\[\]]'), ' ').trim().characters31();

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    // Karakter kontrol tidak sah di XML.
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

extension on String {
  String characters31() => length <= 31 ? this : substring(0, 31);
}
