import 'dart:convert';
import 'dart:typed_data';

import 'package:absensi_pengajian/core/db/app_database.dart';
import 'package:absensi_pengajian/core/db/jamaah_db.dart';
import 'package:absensi_pengajian/core/impor/baca_tabel.dart';
import 'package:absensi_pengajian/core/impor/impor_jamaah.dart';
import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Membuat .xlsx minimal: kolom A pakai shared string, kolom lain
/// campuran inline string dan angka, dengan satu sel yang dilompati.
Uint8List xlsxContoh() {
  void tambah(Archive a, String path, String isi) {
    final b = utf8.encode(isi);
    a.addFile(ArchiveFile(path, b.length, b));
  }

  const ns =
      'xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"';
  final a = Archive();
  tambah(
    a,
    'xl/workbook.xml',
    '<workbook $ns xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets><sheet name="Data" sheetId="1" r:id="rId7"/></sheets></workbook>',
  );
  tambah(
    a,
    'xl/_rels/workbook.xml.rels',
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId7" Target="worksheets/lembarku.xml" Type="x"/></Relationships>',
  );
  tambah(
    a,
    'xl/sharedStrings.xml',
    '<sst $ns><si><t>Nama Asli</t></si><si><r><t>Hj. Siti </t></r><r><t>Aminah</t></r></si>'
        '<si><t>Budi</t></si></sst>',
  );
  tambah(
    a,
    'xl/worksheets/lembarku.xml',
    '<worksheet $ns><sheetData>'
        '<row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1" t="inlineStr"><is><t>Gender</t></is></c>'
        '<c r="C1" t="str"><v>Jenjang</v></c><c r="D1" t="str"><v>No HP</v></c></row>'
        '<row r="2"><c r="A2" t="s"><v>1</v></c><c r="B2" t="str"><v>Perempuan</v></c>'
        '<c r="C2" t="str"><v>Lansia</v></c><c r="D2"><v>81234567890</v></c></row>'
        '<row r="3"><c r="A3" t="s"><v>2</v></c><c r="C3" t="str"><v>Remaja</v></c></row>'
        '</sheetData></worksheet>',
  );
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  group('baca file', () {
    test('xlsx: shared string, rich text, sel dilompati, lembar via rels', () {
      final t = bacaXlsx(xlsxContoh());
      expect(t[0], ['Nama Asli', 'Gender', 'Jenjang', 'No HP']);
      expect(t[1], ['Hj. Siti Aminah', 'Perempuan', 'Lansia', '81234567890']);
      expect(t[2], ['Budi', '', 'Remaja']);
    });

    test('csv titik koma, kutip, BOM', () {
      final t = bacaCsv(
        '\uFEFFNama;Kelompok\r\n"Ali; bin Abu";K1\r\n"Kata ""x""";\n',
      );
      expect(t, [
        ['Nama', 'Kelompok'],
        ['Ali; bin Abu', 'K1'],
        ['Kata "x"', ''],
      ]);
    });

    test('baca di isolate (jalur halaman impor)', () async {
      final h = await bacaJamaahDiIsolate('Data.XLSX', xlsxContoh());
      expect(h.jamaah.map((j) => j.nama), ['Hj. Siti Aminah', 'Budi']);
      expect(h.jamaah.first.jenisKelamin, 'P');
      expect(h.jamaah.first.noHp, '81234567890');
    });

    test('xls lama ditolak dengan pesan jelas', () {
      expect(
        () => bacaTabel('data.xls', Uint8List(0)),
        throwsA(isA<FormatTidakDikenal>()),
      );
    });
  });

  group('peta kolom', () {
    test('format Excel jamaah (Nama Asli, Kelompok, Jenjang, Gender)', () {
      final h = bacaJamaahDariTabel([
        ['Nama Asli', 'Kelompok', 'Jenjang', 'Gender'],
        ['H. Ahmad  Fauzi', 'Kelompok 1', 'Dewasa', 'Laki - Laki'],
        ['Siti', 'Kelompok 1', 'Remaja', 'Perempuan'],
        ['', '', '', ''],
        ['', 'Kelompok 1', '', ''],
        ['h. ahmad fauzi', '', '', ''],
      ]);
      expect(
        h.kolomDikenali.keys,
        containsAll(['nama', 'kelompok', 'jenjang', 'jenisKelamin']),
      );
      expect(h.jamaah.length, 2);
      final a = h.jamaah.first;
      expect(a.nama, 'H. Ahmad Fauzi');
      expect(a.jenisKelamin, 'L');
      expect(a.kelompok, 'Kelompok 1');
      expect(a.jenjang, 'Dewasa');
      expect(h.jamaah[1].jenisKelamin, 'P');
      expect(h.dilewati.map((d) => d.nomorBaris), [5, 6]);
      expect(h.dilewati.last.alasan, contains('dua kali'));
    });

    test('tanpa kolom nama = galat yang menyebut judul yang ada', () {
      expect(
        () => bacaJamaahDariTabel([
          ['Kelompok', 'Gender'],
          ['K1', 'L'],
        ]),
        throwsA(
          isA<KolomNamaTidakAda>().having(
            (e) => e.toString(),
            'pesan',
            contains('Kelompok'),
          ),
        ),
      );
    });

    test('jenis kelamin', () {
      for (final l in ['L', 'Laki - Laki', 'laki-laki', 'Pria', 'Ikhwan']) {
        expect(normalisasiJenisKelamin(l), 'L', reason: l);
      }
      for (final p in ['P', 'Perempuan', 'WANITA', 'Akhwat']) {
        expect(normalisasiJenisKelamin(p), 'P', reason: p);
      }
      expect(normalisasiJenisKelamin('?'), isNull);
    });
  });

  group('simpan ke database', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('impor file yang sama dua kali: kedua kalinya semua "sama"', () async {
      final h = bacaJamaahDariTabel([
        ['Nama Asli', 'Kelompok', 'Jenjang', 'Gender'],
        ['Ahmad', 'Kelompok 1', 'Dewasa', 'Laki - Laki'],
        ['Siti', 'Kelompok 1', 'Remaja', 'Perempuan'],
      ]);
      final r1 = await db.imporJamaah(h.jamaah);
      expect((r1.baru, r1.diperbarui, r1.sama), (2, 0, 0));

      final ada = await db.petaJamaahAktif();
      expect(
        h.jamaah.map((b) => statusBarisImpor(b, ada)),
        everyElement(StatusBarisImpor.sama),
      );

      final r2 = await db.imporJamaah(h.jamaah);
      expect((r2.baru, r2.diperbarui, r2.sama), (0, 0, 2));
      expect((await db.pantauJamaah().first).length, 2);

      // Satu kolom berubah → hanya baris itu yang diperbarui.
      final h3 = bacaJamaahDariTabel([
        ['Nama', 'Jenjang'],
        ['Ahmad', 'Lansia'],
        ['Siti', ''],
      ]);
      final ada3 = await db.petaJamaahAktif();
      expect(h3.jamaah.map((b) => statusBarisImpor(b, ada3)), [
        StatusBarisImpor.berubah,
        StatusBarisImpor.sama,
      ]);
      final r3 = await db.imporJamaah(h3.jamaah);
      expect((r3.baru, r3.diperbarui, r3.sama), (0, 1, 1));
    });

    test('impor ulang memperbarui, tidak menggandakan', () async {
      final h1 = bacaJamaahDariTabel([
        ['Nama', 'Jenjang', 'Kode'],
        ['Ahmad', 'Remaja', 'A1'],
        ['Budi', 'Dewasa', ''],
      ]);
      final r1 = await db.imporJamaah(h1.jamaah);
      expect((r1.baru, r1.diperbarui), (2, 0));

      final idAhmad = (await db.petaNamaJamaah())['ahmad']!;
      await db.simpanJamaah(
        id: idAhmad,
        nama: 'Ahmad',
        noHp: '0812',
        kode: 'A1',
        setujuBiometrik: true,
      );

      final h2 = bacaJamaahDariTabel([
        ['Nama', 'Jenjang', 'Kode'],
        ['AHMAD', 'Dewasa', ''],
        ['Citra', '', 'A1'],
      ]);
      final r2 = await db.imporJamaah(h2.jamaah);
      expect((r2.baru, r2.diperbarui, r2.kodeDiabaikan), (1, 1, 1));

      final ahmad = (await db.ambilJamaah(idAhmad))!;
      expect(ahmad.jenjang, 'Dewasa');
      expect(ahmad.kode, 'A1', reason: 'kode kosong di file tidak menghapus');
      expect(ahmad.noHp, '0812');
      expect(
        ahmad.setujuBiometrik,
        isTrue,
        reason: 'impor tidak mengubah persetujuan',
      );
      expect((await db.pantauJamaah().first).length, 3);
    });
  });

  group('ID sensus', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('kolom ekspor EasySabil dikenali, non-aktif dilewati', () {
      final h = bacaJamaahDariTabel([
        ['No', 'Nama Asli', 'Status Keaktifan', 'ID Sensus'],
        ['1', 'Ahmad', 'Aktif', 'u-1'],
        ['2', 'Budi', 'Non-Aktif', 'u-2'],
        ['3', 'Ahmad', 'Aktif', 'u-3'], // nama sama, orang beda
        ['4', 'Citra', 'Aktif', 'u-1'], // ID ganda di file
      ]);
      expect(h.kolomDikenali['idSensus'], 'ID Sensus');
      expect(h.jamaah.map((b) => (b.nama, b.idSensus)), [
        ('Ahmad', 'u-1'),
        ('Ahmad', 'u-3'),
      ]);
      expect(h.dilewati.map((d) => d.nomorBaris), [3, 5]);
    });

    test('jamaah lama (tanpa ID) tersambung lewat nama, lalu nama diganti '
        'tetap orang yang sama', () async {
      // Impor lama, sebelum ada kolom ID.
      await db.imporJamaah(
        bacaJamaahDariTabel([
          ['Nama Asli'],
          ['Siti'],
        ]).jamaah,
      );
      final idSiti = (await db.petaNamaJamaah())['siti']!;

      // Impor dengan ID: tersambung, bukan orang baru.
      final r1 = await db.imporJamaah(
        bacaJamaahDariTabel([
          ['Nama Asli', 'ID Sensus'],
          ['Siti', 'u-9'],
        ]).jamaah,
      );
      expect((r1.baru, r1.diperbarui), (0, 1));
      expect((await db.ambilJamaah(idSiti))!.idSensus, 'u-9');

      // Nama diganti di sensus: tetap diperbarui di jamaah yang sama.
      final r2 = await db.imporJamaah(
        bacaJamaahDariTabel([
          ['Nama Asli', 'ID Sensus'],
          ['Hj. Siti Aminah', 'u-9'],
        ]).jamaah,
      );
      expect((r2.baru, r2.diperbarui), (0, 1));
      expect((await db.ambilJamaah(idSiti))!.nama, 'Hj. Siti Aminah');
      expect((await db.pantauJamaah().first), hasLength(1));

      // Impor ulang file yang sama: tidak ada perubahan.
      final r3 = await db.imporJamaah(
        bacaJamaahDariTabel([
          ['Nama Asli', 'ID Sensus'],
          ['Hj. Siti Aminah', 'u-9'],
        ]).jamaah,
      );
      expect((r3.baru, r3.diperbarui, r3.sama), (0, 0, 1));
    });

    test('dua orang dengan nama sama tetap dua jamaah', () async {
      final r = await db.imporJamaah(
        bacaJamaahDariTabel([
          ['Nama Asli', 'ID Sensus'],
          ['Ahmad', 'u-1'],
          ['Ahmad', 'u-2'],
        ]).jamaah,
      );
      expect(r.baru, 2);
      final r2 = await db.imporJamaah(
        bacaJamaahDariTabel([
          ['Nama Asli', 'ID Sensus', 'Jenjang'],
          ['Ahmad', 'u-2', 'Lansia'],
          ['Ahmad', 'u-1', ''],
        ]).jamaah,
      );
      expect((r2.baru, r2.diperbarui, r2.sama), (0, 1, 1));
      final semua = await db.pantauJamaah().first;
      expect(
        {for (final j in semua) j.jamaah.idSensus: j.jamaah.jenjang},
        {'u-1': null, 'u-2': 'Lansia'},
      );
    });
  });

  group('Nama panggilan', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('dibaca dari ekspor EasySabil; sama dengan nama → kosong', () {
      final h = bacaJamaahDariTabel([
        ['Nama Panggilan', 'Nama Asli', 'ID Sensus'],
        ['Udin', 'Muhammad Syarifuddin', 'u-1'],
        ['siti  aminah', 'Siti Aminah', 'u-2'],
      ]);
      expect(h.kolomDikenali['nama'], 'Nama Asli');
      expect(h.kolomDikenali['namaPanggilan'], 'Nama Panggilan');
      expect(h.jamaah.map((b) => (b.nama, b.namaPanggilan)), [
        ('Muhammad Syarifuddin', 'Udin'),
        ('Siti Aminah', null),
      ]);
    });

    test(
      'impor ulang menambah panggilan; form tidak menghapus ID sensus',
      () async {
        await db.imporJamaah(
          bacaJamaahDariTabel([
            ['Nama Asli', 'ID Sensus'],
            ['Muhammad Syarifuddin', 'u-1'],
          ]).jamaah,
        );
        final r = await db.imporJamaah(
          bacaJamaahDariTabel([
            ['Nama Panggilan', 'Nama Asli', 'ID Sensus'],
            ['Udin', 'Muhammad Syarifuddin', 'u-1'],
          ]).jamaah,
        );
        expect((r.baru, r.diperbarui), (0, 1));
        final id = (await db.petaNamaJamaah())['muhammad syarifuddin']!;
        expect((await db.ambilJamaah(id))!.namaTampil, 'Udin');

        // Disimpan ulang dari form (tanpa ID sensus): ID tetap ada.
        await db.simpanJamaah(
          id: id,
          nama: 'Muhammad Syarifuddin',
          namaPanggilan: 'Udin',
          setujuBiometrik: true,
        );
        final j = (await db.ambilJamaah(id))!;
        expect((j.idSensus, j.namaTampil), ('u-1', 'Udin'));
      },
    );
  });
}
