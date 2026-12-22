import 'package:supabase_flutter/supabase_flutter.dart';

/// Akses server untuk sinkron. Dipisah supaya bisa diuji dengan server tiruan.
abstract interface class ServerSinkron {
  /// Upsert [baris] ke [tabel]. [kunci] = kolom unik untuk konflik.
  /// [abaikanDuplikat] = baris yang sudah ada di server tidak ditimpa.
  Future<void> kirim(
    String tabel,
    List<Map<String, dynamic>> baris, {
    required String kunci,
    bool abaikanDuplikat = false,
  });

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
    await _c
        .from(tabel)
        .upsert(baris, onConflict: kunci, ignoreDuplicates: abaikanDuplikat);
  }

  @override
  Future<List<Map<String, dynamic>>> ambil(
    String tabel, {
    String? sejak,
    required int dari,
    required int jumlah,
  }) {
    var q = _c.from(tabel).select();
    if (sejak != null) q = q.gt('updated_at', sejak);
    return q
        .order('updated_at', ascending: true)
        .range(dari, dari + jumlah - 1);
  }
}
