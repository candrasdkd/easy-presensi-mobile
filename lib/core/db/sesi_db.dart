import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

/// Jamaah aktif + catatan hadirnya pada satu tanggal (null = belum hadir).
class KehadiranJamaah {
  const KehadiranJamaah(this.jamaah, this.absen, this.punyaWajah);
  final JamaahRow jamaah;
  final AbsensiRow? absen;
  final bool punyaWajah;
  bool get hadir => absen != null;
}

/// Hasil mencatat absensi.
sealed class HasilAbsen {
  const HasilAbsen();
}

class AbsenTercatat extends HasilAbsen {
  const AbsenTercatat(this.absen);
  final AbsensiRow absen;
}

/// Jamaah sudah absen di tanggal ini (dari HP ini atau sinkron dari HP lain).
class SudahAbsen extends HasilAbsen {
  const SudahAbsen(this.absen);
  final AbsensiRow absen;
}

class RekapSesi {
  const RekapSesi({
    required this.hadir,
    required this.lewatWajah,
    required this.manual,
    required this.totalJamaah,
  });
  final int hadir;
  final int lewatWajah;
  final int manual;
  final int totalJamaah;
  int get tidakHadir => totalJamaah - hadir;
}

/// Sesi pengajian & absensi. Aturan: satu sesi per tanggal per HP
/// (HP lain boleh punya sesinya sendiri di hari yang sama).
extension SesiDb on AppDatabase {
  Future<SesiRow?> ambilSesi(String id) =>
      (select(sesi)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<SesiRow?> pantauSesi(String id) =>
      (select(sesi)..where((t) => t.id.equals(id))).watchSingleOrNull();

  /// Membuka sesi hari ini. Kalau sudah ada sesi terbuka untuk hari ini,
  /// itu yang dikembalikan; kalau sesi hari ini sudah ditutup, dibuka lagi.
  /// Sesi hari sebelumnya yang lupa ditutup akan ditutup otomatis.
  Future<SesiRow> bukaSesi({DateTime? waktu, String? dibukaOleh}) =>
      transaction(() async {
        final sekarang = waktu ?? DateTime.now();
        final tanggal = formatTanggal(sekarang);
        final hp = await idHp();

        final basi =
            await (select(sesi)..where(
                  (t) =>
                      t.status.equals('buka') &
                      t.idHp.equals(hp) &
                      t.tanggal.equals(tanggal).not(),
                ))
                .get();
        for (final s in basi) {
          await (update(sesi)..where((t) => t.id.equals(s.id))).write(
            SesiCompanion(
              status: const Value('tutup'),
              jamTutup: Value(_akhirHari(s.jamBuka)),
              ditutupOtomatis: const Value(true),
              statusUpload: const Value(0),
            ),
          );
        }

        final hariIni =
            await (select(sesi)
                  ..where((t) => t.tanggal.equals(tanggal) & t.idHp.equals(hp))
                  ..orderBy([(t) => OrderingTerm.desc(t.jamBuka)])
                  ..limit(1))
                .getSingleOrNull();
        if (hariIni != null) {
          if (hariIni.status == 'buka') return hariIni;
          await (update(sesi)..where((t) => t.id.equals(hariIni.id))).write(
            const SesiCompanion(
              status: Value('buka'),
              jamTutup: Value(null),
              ditutupOtomatis: Value(false),
              statusUpload: Value(0),
            ),
          );
          return (await ambilSesi(hariIni.id))!;
        }

        final id = const Uuid().v4();
        await into(sesi).insert(
          SesiCompanion.insert(
            id: id,
            tanggal: tanggal,
            jamBuka: sekarang,
            dibukaOleh: Value(dibukaOleh),
            idHp: hp,
          ),
        );
        return (await ambilSesi(id))!;
      });

  Future<void> tutupSesi(String id, {DateTime? waktu}) =>
      (update(sesi)..where((t) => t.id.equals(id))).write(
        SesiCompanion(
          status: const Value('tutup'),
          jamTutup: Value(waktu ?? DateTime.now()),
          statusUpload: const Value(0),
        ),
      );

  /// Semua jamaah aktif + status hadirnya pada [tanggal], urut nama.
  /// Jamaah yang sudah dihapus tapi tercatat hadir tetap ikut.
  Stream<List<KehadiranJamaah>> pantauKehadiran(String tanggal) {
    final q =
        select(jamaah).join([
            leftOuterJoin(
              absensi,
              absensi.idJamaah.equalsExp(jamaah.id) &
                  absensi.tanggal.equals(tanggal),
            ),
          ])
          ..where(jamaah.deleted.equals(false) | absensi.idJamaah.isNotNull())
          ..orderBy([OrderingTerm.asc(jamaah.nama.collate(Collate.noCase))]);
    final berwajah = customSelect(
      'SELECT DISTINCT id_jamaah FROM wajah WHERE deleted = 0',
      readsFrom: {wajah},
    ).watch();

    return q.watch().asyncMap((rows) async {
      final ids = {
        for (final r in await berwajah.first) r.read<String>('id_jamaah'),
      };
      return [
        for (final r in rows)
          KehadiranJamaah(
            r.readTable(jamaah),
            r.readTableOrNull(absensi),
            ids.contains(r.readTable(jamaah).id),
          ),
      ];
    });
  }

  Future<AbsensiRow?> ambilAbsensi(String idJamaah, String tanggal) =>
      (select(absensi)..where(
            (t) => t.idJamaah.equals(idJamaah) & t.tanggal.equals(tanggal),
          ))
          .getSingleOrNull();

  /// Mencatat kehadiran [idJamaah] di [s]. Tidak pernah menimpa: kalau
  /// sudah tercatat di tanggal itu, mengembalikan [SudahAbsen].
  Future<HasilAbsen> absen(
    SesiRow s,
    String idJamaah, {
    required String cara,
    double? skor,
    DateTime? waktu,
  }) async {
    final baru = await catatAbsensi(
      AbsensiCompanion.insert(
        idJamaah: idJamaah,
        tanggal: s.tanggal,
        idSesi: s.id,
        jamMasuk: waktu ?? DateTime.now(),
        cara: cara,
        skor: Value(skor),
        idHp: await idHp(),
      ),
    );
    final row = (await ambilAbsensi(idJamaah, s.tanggal))!;
    return baru ? AbsenTercatat(row) : SudahAbsen(row);
  }

  /// Membatalkan absen yang salah. Hanya untuk yang belum terupload,
  /// supaya data di server dan HP lain tidak berbeda.
  Future<bool> batalkanAbsen(String idJamaah, String tanggal) async {
    final n =
        await (delete(absensi)..where(
              (t) =>
                  t.idJamaah.equals(idJamaah) &
                  t.tanggal.equals(tanggal) &
                  t.statusUpload.equals(0),
            ))
            .go();
    return n > 0;
  }

  Future<RekapSesi> rekapSesi(String tanggal) async {
    final daftar = await pantauKehadiran(tanggal).first;
    final hadir = daftar.where((k) => k.hadir).toList();
    return RekapSesi(
      hadir: hadir.length,
      lewatWajah: hadir.where((k) => k.absen!.cara == 'wajah').length,
      manual: hadir.where((k) => k.absen!.cara == 'manual').length,
      totalJamaah: daftar.where((k) => !k.jamaah.deleted).length,
    );
  }
}

DateTime _akhirHari(DateTime t) {
  final l = t.toLocal();
  return DateTime(l.year, l.month, l.day, 23, 59, 59);
}
