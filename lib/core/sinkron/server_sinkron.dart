import 'package:supabase_flutter/supabase_flutter.dart';

/// Server menolak baris karena nilai kolom unik (mis. kode atau ID sensus
/// jamaah) sudah dipakai baris lain. Satu kiriman ditolak seluruhnya.
class BentrokUnik implements Exception {
  const BentrokUnik(this.pesan);
  final String pesan;

  @override
  String toString() => 'BentrokUnik: $pesan';
}

/// Akses server untuk sinkron. Dipisah supaya bisa diuji dengan server tiruan.
abstract interface class ServerSinkron {
  /// Upsert [baris] ke [tabel]. [kunci] = kolom unik untuk konflik.
  /// [abaikanDuplikat] = baris yang sudah ada di server tidak ditimpa.
  /// Melempar [BentrokUnik] kalau kolom unik lain bentrok.
  Future<void> kirim(
    String tabel,
    List<Map<String, dynamic>> baris, {
    required String kunci,
    bool abaikanDuplikat = false,
  });

  /// Baris [tabel] yang kolom [kolom]-nya sama dengan [nilai].
  Future<List<Map<String, dynamic>>> cari(
    String tabel,
    String kolom,
    String nilai,
  );

  /// Baris yang `updated_at`-nya lebih baru dari [sejak] (null = semua),
  /// urut `updated_at`, mulai baris ke-[dari] sebanyak [jumlah].
  Future<List<Map<String, dynamic>>> ambil(
    String tabel, {
    String? sejak,
    required int dari,
    required int jumlah,
  });
}

class SupabaseServerSinkron implements ServerSinkron {
  SupabaseServerSinkron(this._c);
  final SupabaseClient _c;

  @override
  Future<void> kirim(
    String tabel,
    List<Map<String, dynamic>> baris, {
    required String kunci,
    bool abaikanDuplikat = false,
  }) async {
    if (baris.isEmpty) return;
    try {
      await _c
          .from(tabel)
          .upsert(baris, onConflict: kunci, ignoreDuplicates: abaikanDuplikat);
    } on PostgrestException catch (e) {
      // 23505 = unique_violation di Postgres.
      if (e.code == '23505') throw BentrokUnik(e.message);
      rethrow;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> cari(
    String tabel,
    String kolom,
    String nilai,
  ) => _c.from(tabel).select().eq(kolom, nilai);

  @override
  Future<List<Map<String, dynamic>>> ambil(
    String tabel, {
    String? sejak,
    required int dari,
    required int jumlah,
  }) {
    var q = _c.from(tabel).select();
    if (sejak != null) q = q.gt('updated_at', sejak);
    var urut = q.order('updated_at', ascending: true);
    // Satu kali upsert memberi `updated_at` yang sama ke ratusan baris.
    // Tanpa urutan kedua, urutan baris kembar bisa berbeda antar halaman
    // sehingga ada baris yang terlewat.
    for (final k in kunciTabel[tabel] ?? const ['id']) {
      urut = urut.order(k, ascending: true);
    }
    return urut.range(dari, dari + jumlah - 1);
  }
}

/// Kunci utama tiap tabel sinkron, dipakai sebagai urutan kedua saat unduh.
const kunciTabel = <String, List<String>>{
  'jamaah': ['id'],
  'wajah': ['id'],
  'sesi': ['id'],
  'absensi': ['id_jamaah', 'tanggal'],
};
