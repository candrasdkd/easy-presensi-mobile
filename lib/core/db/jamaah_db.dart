import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../face/face_matcher.dart';
import '../impor/impor_jamaah.dart';
import 'app_database.dart';

/// Jamaah + jumlah sampel wajah aktif miliknya.
class JamaahDenganWajah {
  const JamaahDenganWajah(this.jamaah, this.jumlahWajah);
  final JamaahRow jamaah;
  final int jumlahWajah;
}

/// Kode jamaah sudah dipakai jamaah lain.
class KodeSudahDipakai implements Exception {
  const KodeSudahDipakai(this.kode);
  final String kode;
}

/// Operasi data jamaah & sidik wajah di HP.
///
/// Semua perubahan menandai `status_upload = 0` supaya terkirim saat sinkron
/// (tahap 5). Hapus = soft delete (`deleted = 1`) supaya HP lain ikut
/// menghapus; sidik wajah yang dihapus langsung dikosongkan (hak hapus UU PDP).
/// Batas sampel wajah otomatis per jamaah.
const maksSampelOtomatis = 5;

/// Batas sampel pendaftaran per jamaah: 3 tempat × 5 pose. Dibatasi karena
/// makin banyak sampel, makin besar peluang orang lain ikut mirip.
const maksSampelDaftar = 15;

extension JamaahDb on AppDatabase {
  Stream<List<JamaahDenganWajah>> pantauJamaah() =>
      customSelect(
        'SELECT j.*, '
        '(SELECT COUNT(*) FROM wajah w '
        ' WHERE w.id_jamaah = j.id AND w.deleted = 0) AS jumlah_wajah '
        'FROM jamaah j WHERE j.deleted = 0 '
        'ORDER BY j.nama COLLATE NOCASE',
        readsFrom: {jamaah, wajah},
      ).watch().map(
        (rows) => [
          for (final r in rows)
            JamaahDenganWajah(jamaah.map(r.data), r.read<int>('jumlah_wajah')),
        ],
      );

  Future<JamaahRow?> ambilJamaah(String id) => (select(
    jamaah,
  )..where((t) => t.id.equals(id) & t.deleted.equals(false))).getSingleOrNull();

  Future<List<WajahRow>> wajahAktif(String idJamaah) =>
      (select(wajah)
            ..where(
              (t) => t.idJamaah.equals(idJamaah) & t.deleted.equals(false),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.updatedAt)]))
          .get();

  /// Tambah ([id] null) atau ubah jamaah. Mengembalikan id-nya.
  /// Melempar [KodeSudahDipakai] kalau kode bentrok dengan jamaah lain.
  Future<String> simpanJamaah({
    String? id,
    required String nama,
    String? namaPanggilan,
    String? jenisKelamin,
    String? noHp,
    String? kode,
    String? kelompok,
    String? jenjang,
    required bool setujuBiometrik,
  }) async {
    final idFinal = id ?? const Uuid().v4();
    final kodeBersih = _kosongJadiNull(kode);
    if (kodeBersih != null) {
      final bentrok =
          await (select(jamaah)..where(
                (t) => t.kode.equals(kodeBersih) & t.id.equals(idFinal).not(),
              ))
              .getSingleOrNull();
      if (bentrok != null) throw KodeSudahDipakai(kodeBersih);
    }
    await into(jamaah).insertOnConflictUpdate(
      JamaahCompanion.insert(
        id: idFinal,
        nama: nama.trim(),
        namaPanggilan: Value(_kosongJadiNull(namaPanggilan)),
        jenisKelamin: Value(jenisKelamin),
        noHp: Value(_kosongJadiNull(noHp)),
        kode: Value(kodeBersih),
        kelompok: Value(_kosongJadiNull(kelompok)),
        jenjang: Value(_kosongJadiNull(jenjang)),
        setujuBiometrik: Value(setujuBiometrik),
        deleted: const Value(false),
        updatedAt: DateTime.now(),
        statusUpload: const Value(0),
      ),
    );
    return idFinal;
  }

  /// Mengganti semua sidik wajah jamaah dengan [sidik] baru.
  Future<void> gantiWajah(
    String idJamaah,
    List<Float32List> sidik, {
    required String versiModel,
  }) => transaction(() async {
    await _hapusWajahAktif(idJamaah);
    await _sisipSampelDaftar(idJamaah, sidik, versiModel);
  });

  /// Menambah [sidik] dari tempat/cahaya lain TANPA menghapus sampel yang
  /// sudah ada, supaya jamaah dikenali di semua tempat itu. Kalau sampel
  /// pendaftarannya lebih dari [maks], yang paling lama dibuang.
  Future<void> tambahWajah(
    String idJamaah,
    List<Float32List> sidik, {
    required String versiModel,
    int maks = maksSampelDaftar,
  }) => transaction(() async {
    final lama =
        await (select(wajah)
              ..where(
                (t) =>
                    t.idJamaah.equals(idJamaah) &
                    t.deleted.equals(false) &
                    t.sumber.equals('daftar') &
                    t.versiModel.equals(versiModel),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.updatedAt)]))
            .get();
    await _sisipSampelDaftar(idJamaah, sidik, versiModel);
    await _buangSampel(lama, lama.length + sidik.length - maks);
  });

  Future<void> _sisipSampelDaftar(
    String idJamaah,
    List<Float32List> sidik,
    String versiModel,
  ) async {
    final sekarang = DateTime.now();
    for (final e in sidik) {
      await into(wajah).insert(
        WajahCompanion.insert(
          id: const Uuid().v4(),
          idJamaah: idJamaah,
          embedding: embeddingKeBytes(e),
          versiModel: versiModel,
          updatedAt: sekarang,
        ),
      );
    }
  }

  /// Buang [jumlah] sampel pertama dari [urut] (paling lama di depan).
  Future<void> _buangSampel(List<WajahRow> urut, int jumlah) async {
    for (final w in urut.take(jumlah < 0 ? 0 : jumlah)) {
      await (update(wajah)..where((t) => t.id.equals(w.id))).write(
        WajahCompanion(
          deleted: const Value(true),
          embedding: Value(Uint8List(0)),
          updatedAt: Value(DateTime.now()),
          statusUpload: const Value(0),
        ),
      );
    }
  }

  /// Menyimpan [sidik] dari scan absensi yang sangat yakin sebagai sampel
  /// 'otomatis', supaya wajah makin dikenali di kondisi nyata (cahaya,
  /// peci/kerudung, kacamata). Sampel pendaftaran tidak pernah disentuh;
  /// sampel otomatis paling lama dibuang kalau lebih dari [maks].
  ///
  /// Tidak menyimpan (false) kalau jamaah belum pernah daftar wajah, atau
  /// [sidik] sudah hampir sama (≥ [batasMirip]) dengan salah satu sampelnya.
  Future<bool> belajarSampelWajah(
    String idJamaah,
    Float32List sidik, {
    required String versiModel,
    int maks = maksSampelOtomatis,
    double batasMirip = 0.93,
  }) => transaction(() async {
    final ada =
        await (select(wajah)..where(
              (t) =>
                  t.idJamaah.equals(idJamaah) &
                  t.deleted.equals(false) &
                  t.versiModel.equals(versiModel),
            ))
            .get();
    if (!ada.any((w) => w.sumber == 'daftar')) return false;
    for (final w in ada) {
      if (cosineSimilarity(sidik, bytesKeEmbedding(w.embedding)) >=
          batasMirip) {
        return false;
      }
    }
    final sekarang = DateTime.now();
    await into(wajah).insert(
      WajahCompanion.insert(
        id: const Uuid().v4(),
        idJamaah: idJamaah,
        embedding: embeddingKeBytes(sidik),
        versiModel: versiModel,
        sumber: const Value('otomatis'),
        updatedAt: sekarang,
      ),
    );
    final otomatis = ada.where((w) => w.sumber == 'otomatis').toList()
      ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
    await _buangSampel(otomatis, otomatis.length + 1 - maks);
    return true;
  });

  Future<void> aturPersetujuan(String id, bool setuju) =>
      (update(jamaah)..where((t) => t.id.equals(id))).write(
        JamaahCompanion(
          setujuBiometrik: Value(setuju),
          updatedAt: Value(DateTime.now()),
          statusUpload: const Value(0),
        ),
      );

  /// Hapus data wajah (mis. jamaah mencabut persetujuan). Data jamaah tetap.
  Future<void> hapusWajah(String idJamaah) =>
      transaction(() => _hapusWajahAktif(idJamaah));

  Future<void> hapusJamaah(String id) => transaction(() async {
    await _hapusWajahAktif(id);
    await (update(jamaah)..where((t) => t.id.equals(id))).write(
      JamaahCompanion(
        deleted: const Value(true),
        updatedAt: Value(DateTime.now()),
        statusUpload: const Value(0),
      ),
    );
  });

  Future<void> _hapusWajahAktif(String idJamaah) =>
      (update(wajah)..where(
            (t) => t.idJamaah.equals(idJamaah) & t.deleted.equals(false),
          ))
          .write(
            WajahCompanion(
              deleted: const Value(true),
              embedding: Value(Uint8List(0)),
              updatedAt: Value(DateTime.now()),
              statusUpload: const Value(0),
            ),
          );

  /// Semua sidik wajah aktif dari jamaah aktif untuk dicocokkan.
  /// Hanya [versiModel] yang sama yang bisa dibandingkan.
  Future<List<SampelWajah>> semuaSampelWajah({
    required String versiModel,
    String? kecualiJamaah,
  }) async {
    final q =
        select(
          wajah,
        ).join([innerJoin(jamaah, jamaah.id.equalsExp(wajah.idJamaah))])..where(
          wajah.deleted.equals(false) &
              jamaah.deleted.equals(false) &
              wajah.versiModel.equals(versiModel),
        );
    if (kecualiJamaah != null) {
      q.where(wajah.idJamaah.equals(kecualiJamaah).not());
    }
    final rows = await q.get();
    return [
      for (final r in rows)
        SampelWajah(
          idJamaah: r.readTable(wajah).idJamaah,
          embedding: bytesKeEmbedding(r.readTable(wajah).embedding),
        ),
    ];
  }
}

class RingkasanImpor {
  const RingkasanImpor({
    required this.baru,
    required this.diperbarui,
    required this.sama,
    required this.kodeDiabaikan,
  });
  final int baru;
  final int diperbarui;

  /// Sudah ada dan isinya sama persis: tidak disentuh.
  final int sama;

  /// Kode di file yang sudah dipakai jamaah lain, jadi tidak diisi.
  final int kodeDiabaikan;
}

extension NamaTampil on JamaahRow {
  /// Nama untuk disapa: nama panggilan kalau ada, kalau tidak nama asli.
  String get namaTampil => namaPanggilan ?? nama;
}

enum StatusBarisImpor { baru, berubah, sama }

/// Jamaah aktif di HP, dicari lewat ID sensus lalu nama.
class PetaJamaah {
  PetaJamaah(Iterable<JamaahRow> rows) {
    for (final r in rows) {
      tambah(r);
    }
  }

  static final kosong = PetaJamaah(const []);

  final _perIdSensus = <String, JamaahRow>{};
  final _perNama = <String, JamaahRow>{};

  void tambah(JamaahRow r) {
    final id = r.idSensus;
    if (id != null) _perIdSensus[id] = r;
    _perNama[kunciNama(r.nama)] = r;
  }

  /// Jamaah di HP yang sama dengan baris file:
  /// 1. ID sensus sama → pasti orang yang sama (walau namanya sudah diganti).
  /// 2. Tidak ketemu → nama sama, asal jamaah di HP belum punya ID sensus
  ///    lain (kalau punya, berarti orang berbeda yang namanya kebetulan sama).
  JamaahRow? cari(BarisJamaah b) {
    final id = b.idSensus;
    if (id != null) {
      final r = _perIdSensus[id];
      if (r != null) return r;
    }
    final r = _perNama[kunciNama(b.nama)];
    if (r == null) return null;
    if (id != null && r.idSensus != null && r.idSensus != id) return null;
    return r;
  }

  /// ID jamaah per nama, untuk mencari cepat.
  Map<String, String> get idPerNama => {
    for (final e in _perNama.entries) e.key: e.value.id,
  };
}

/// Membandingkan baris file dengan data di HP. Kolom yang kosong di file
/// tidak dianggap perubahan (impor tidak pernah mengosongkan data).
StatusBarisImpor statusBarisImpor(BarisJamaah b, PetaJamaah ada) {
  final r = ada.cari(b);
  if (r == null) return StatusBarisImpor.baru;
  bool beda(String? dariFile, String? diHp) =>
      dariFile != null && dariFile != diHp;
  final berubah =
      b.nama != r.nama ||
      beda(b.namaPanggilan, r.namaPanggilan) ||
      beda(b.jenisKelamin, r.jenisKelamin) ||
      beda(b.kelompok, r.kelompok) ||
      beda(b.jenjang, r.jenjang) ||
      beda(b.noHp, r.noHp) ||
      beda(b.kode, r.kode) ||
      beda(b.idSensus, r.idSensus);
  return berubah ? StatusBarisImpor.berubah : StatusBarisImpor.sama;
}

extension ImporJamaahDb on AppDatabase {
  /// Jamaah aktif di HP, untuk membandingkan dengan file.
  Future<PetaJamaah> petaJamaahAktif() async => PetaJamaah(
    await (select(jamaah)..where((t) => t.deleted.equals(false))).get(),
  );

  Future<Map<String, String>> petaNamaJamaah() async =>
      (await petaJamaahAktif()).idPerNama;

  /// Simpan semua baris dalam satu transaksi. Jamaah yang sudah ada (lewat
  /// ID sensus, lalu nama) diperbarui hanya di kolom yang terisi di file;
  /// wajah & persetujuan tidak disentuh.
  Future<RingkasanImpor> imporJamaah(List<BarisJamaah> daftar) =>
      transaction(() async {
        final ada = await petaJamaahAktif();
        final kodeTerpakai = {
          for (final r in await (select(
            jamaah,
          )..where((t) => t.kode.isNotNull())).get())
            r.kode!: r.id,
        };
        // Termasuk jamaah yang sudah dihapus: indeks unik tetap berlaku.
        final idSensusTerpakai = {
          for (final r in await (select(
            jamaah,
          )..where((t) => t.idSensus.isNotNull())).get())
            r.idSensus!: r.id,
        };
        final sekarang = DateTime.now();
        var baru = 0, diperbarui = 0, sama = 0, kodeDiabaikan = 0;

        for (final b in daftar) {
          if (statusBarisImpor(b, ada) == StatusBarisImpor.sama) {
            sama++;
            continue;
          }
          final lama = ada.cari(b);
          final id = lama?.id ?? const Uuid().v4();
          var kode = b.kode;
          if (kode != null) {
            final pemilik = kodeTerpakai[kode];
            if (pemilik != null && pemilik != id) {
              kode = null;
              kodeDiabaikan++;
            } else {
              kodeTerpakai[kode] = id;
            }
          }
          var idSensus = b.idSensus;
          if (idSensus != null) {
            final pemilik = idSensusTerpakai[idSensus];
            if (pemilik != null && pemilik != id) {
              idSensus = null;
            } else {
              idSensusTerpakai[idSensus] = id;
            }
          }
          if (lama == null) {
            ada.tambah(
              await into(jamaah).insertReturning(
                JamaahCompanion.insert(
                  id: id,
                  nama: b.nama,
                  namaPanggilan: Value(b.namaPanggilan),
                  jenisKelamin: Value(b.jenisKelamin),
                  kelompok: Value(b.kelompok),
                  jenjang: Value(b.jenjang),
                  noHp: Value(b.noHp),
                  kode: Value(kode),
                  idSensus: Value(idSensus),
                  updatedAt: sekarang,
                ),
              ),
            );
            baru++;
          } else {
            await (update(jamaah)..where((t) => t.id.equals(id))).write(
              JamaahCompanion(
                nama: Value(b.nama),
                namaPanggilan: b.namaPanggilan == null
                    ? const Value.absent()
                    : Value(b.namaPanggilan),
                jenisKelamin: b.jenisKelamin == null
                    ? const Value.absent()
                    : Value(b.jenisKelamin),
                kelompok: b.kelompok == null
                    ? const Value.absent()
                    : Value(b.kelompok),
                jenjang: b.jenjang == null
                    ? const Value.absent()
                    : Value(b.jenjang),
                noHp: b.noHp == null ? const Value.absent() : Value(b.noHp),
                kode: kode == null ? const Value.absent() : Value(kode),
                idSensus: idSensus == null
                    ? const Value.absent()
                    : Value(idSensus),
                updatedAt: Value(sekarang),
                statusUpload: const Value(0),
              ),
            );
            diperbarui++;
          }
        }
        return RingkasanImpor(
          baru: baru,
          diperbarui: diperbarui,
          sama: sama,
          kodeDiabaikan: kodeDiabaikan,
        );
      });
}

String? _kosongJadiNull(String? s) {
  final t = s?.trim();
  return (t == null || t.isEmpty) ? null : t;
}
