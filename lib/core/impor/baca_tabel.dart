import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// File tidak bisa dibaca sebagai tabel.
class FormatTidakDikenal implements Exception {
  const FormatTidakDikenal(this.pesan);
  final String pesan;
  @override
  String toString() => pesan;
}

/// Membaca file .xlsx / .csv menjadi baris-baris teks (baris pertama = judul).
List<List<String>> bacaTabel(String namaFile, Uint8List isi) {
  final n = namaFile.toLowerCase();
  if (n.endsWith('.xlsx')) return bacaXlsx(isi);
  if (n.endsWith('.csv') || n.endsWith('.txt')) {
    return bacaCsv(utf8.decode(isi, allowMalformed: true));
  }
  if (n.endsWith('.xls')) {
    throw const FormatTidakDikenal(
      'Format .xls lama belum didukung. Buka di Excel lalu "Simpan sebagai" .xlsx.',
    );
  }
  throw const FormatTidakDikenal('Pilih file .xlsx atau .csv');
}

/// Lembar pertama dari file .xlsx. Hanya nilai (bukan rumus) yang dibaca.
List<List<String>> bacaXlsx(Uint8List isi) {
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(isi);
  } catch (_) {
    throw const FormatTidakDikenal('File .xlsx rusak atau bukan Excel');
  }
  String? teks(String path) {
    final f = zip.findFile(path);
    return f == null ? null : utf8.decode(f.content as List<int>);
  }

  final shared = <String>[];
  final ss = teks('xl/sharedStrings.xml');
  if (ss != null) {
    for (final si in XmlDocument.parse(ss).findAllElements('si')) {
      shared.add(si.findAllElements('t').map((t) => t.innerText).join());
    }
  }

  final lembar = _pathLembarPertama(teks) ?? 'xl/worksheets/sheet1.xml';
  final xml = teks(lembar);
  if (xml == null) {
    throw const FormatTidakDikenal('Lembar Excel tidak ditemukan');
  }

  final hasil = <List<String>>[];
  for (final row in XmlDocument.parse(xml).findAllElements('row')) {
    final baris = <String>[];
    var kolomBerikut = 0;
    for (final c in row.findElements('c')) {
      final ref = c.getAttribute('r');
      final kolom = ref == null ? kolomBerikut : _indeksKolom(ref);
      while (baris.length < kolom) {
        baris.add('');
      }
      final tipe = c.getAttribute('t');
      final v = c.getElement('v')?.innerText;
      final nilai = switch (tipe) {
        's' => v == null ? '' : shared[int.parse(v)],
        'inlineStr' => c.findAllElements('t').map((t) => t.innerText).join(),
        'b' => v == '1' ? 'TRUE' : 'FALSE',
        _ => _rapikanAngka(v ?? ''),
      };
      baris.add(nilai.trim());
      kolomBerikut = kolom + 1;
    }
    hasil.add(baris);
  }
  return hasil;
}

String? _pathLembarPertama(String? Function(String) teks) {
  final wb = teks('xl/workbook.xml');
  final rels = teks('xl/_rels/workbook.xml.rels');
  if (wb == null || rels == null) return null;
  final sheet = XmlDocument.parse(wb).findAllElements('sheet').firstOrNull;
  final rid = sheet?.attributes
      .where((a) => a.name.local == 'id')
      .firstOrNull
      ?.value;
  if (rid == null) return null;
  for (final r in XmlDocument.parse(rels).findAllElements('Relationship')) {
    if (r.getAttribute('Id') == rid) {
      final t = r.getAttribute('Target')!;
      return t.startsWith('/') ? t.substring(1) : 'xl/$t';
    }
  }
  return null;
}

int _indeksKolom(String ref) {
  var n = 0;
  for (final ch in ref.codeUnits) {
    if (ch < 65 || ch > 90) break;
    n = n * 26 + (ch - 64);
  }
  return n - 1;
}

/// "81234567890.0" → "81234567890" (angka utuh dari Excel).
String _rapikanAngka(String v) =>
    RegExp(r'^-?\d+\.0+$').hasMatch(v) ? v.substring(0, v.indexOf('.')) : v;

/// CSV dengan pemisah koma atau titik koma (Excel Indonesia memakai `;`).
List<List<String>> bacaCsv(String isi) {
  if (isi.startsWith('\uFEFF')) isi = isi.substring(1);
  final barisPertama = isi.split('\n').first;
  final pemisah =
      ';'.allMatches(barisPertama).length > ','.allMatches(barisPertama).length
      ? ';'
      : ',';

  final hasil = <List<String>>[];
  var baris = <String>[];
  final sel = StringBuffer();
  var dalamKutip = false;
  for (var i = 0; i < isi.length; i++) {
    final ch = isi[i];
    if (dalamKutip) {
      if (ch == '"') {
        if (i + 1 < isi.length && isi[i + 1] == '"') {
          sel.write('"');
          i++;
        } else {
          dalamKutip = false;
        }
      } else {
        sel.write(ch);
      }
    } else if (ch == '"') {
      dalamKutip = true;
    } else if (ch == pemisah) {
      baris.add(sel.toString().trim());
      sel.clear();
    } else if (ch == '\n' || ch == '\r') {
      if (ch == '\r' && i + 1 < isi.length && isi[i + 1] == '\n') i++;
      baris.add(sel.toString().trim());
      sel.clear();
      hasil.add(baris);
      baris = <String>[];
    } else {
      sel.write(ch);
    }
  }
  if (sel.isNotEmpty || baris.isNotEmpty) {
    baris.add(sel.toString().trim());
    hasil.add(baris);
  }
  return hasil;
}
