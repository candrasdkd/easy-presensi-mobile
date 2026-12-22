import 'dart:convert';

import '../db/app_database.dart';
import '../supabase_client.dart';
import 'versi_lokal.dart';

export 'versi_lokal.dart';

/// Bandingkan dua versi "x.y.z". Negatif = [a] lebih lama.
int bandingkanVersi(String a, String b) {
  List<int> pecah(String v) => [
    for (final p in v.split('+').first.split('.')) int.tryParse(p) ?? 0,
  ];
  final x = pecah(a), y = pecah(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

class InfoVersi {
  const InfoVersi({
    required this.terbaru,
    required this.minimal,
    this.catatan,
    this.urlAndroid,
  });

  factory InfoVersi.dariJson(Map<String, dynamic> j) => InfoVersi(
    terbaru: j['versi_terbaru'] as String,
    minimal: (j['versi_minimal'] as String?) ?? '0.0.0',
    catatan: j['catatan'] as String?,
    urlAndroid: j['url_android'] as String?,
  );

  final String terbaru;
  final String minimal;
  final String? catatan;
  final String? urlAndroid;

  Map<String, dynamic> keJson() => {
    'versi_terbaru': terbaru,
    'versi_minimal': minimal,
    'catatan': catatan,
    'url_android': urlAndroid,
  };

  /// Ada versi yang lebih baru dari yang terpasang.
  bool adaBaru([String versi = versiRilis]) =>
      bandingkanVersi(versi, terbaru) < 0;

  /// Versi terpasang terlalu lama: scan & sinkron dikunci.
  bool wajibUpdate([String versi = versiRilis]) =>
      bandingkanVersi(versi, minimal) < 0;
}

class Perangkat {
  const Perangkat({
    required this.idHp,
    required this.platform,
    required this.versi,
    required this.terakhirAktif,
    this.keterangan,
  });

  factory Perangkat.dariJson(Map<String, dynamic> j) => Perangkat(
    idHp: j['id_hp'] as String,
    platform: j['platform'] as String,
    versi: j['versi'] as String,
    keterangan: j['keterangan'] as String?,
    terakhirAktif: DateTime.parse(j['terakhir_aktif'] as String),
  );

  final String idHp;
  final String platform;
  final String versi;
  final String? keterangan;
  final DateTime terakhirAktif;
}

/// Info versi dari server, disimpan di HP supaya tetap ada saat offline.
class LayananVersi {
  LayananVersi(this.db);
  final AppDatabase db;

  static const _kunci = 'info_versi';

  Stream<InfoVersi?> pantau() => db.pantauPengaturan(_kunci).map(_baca);

  Future<InfoVersi?> tersimpan() async =>
      _baca(await db.bacaPengaturan(_kunci));

  InfoVersi? _baca(String? s) {
    if (s == null) return null;
    try {
      return InfoVersi.dariJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Ambil info versi terbaru & laporkan versi HP ini. Diam kalau gagal
  /// (offline, atau tabel belum dibuat di server).
  Future<void> perbarui() async {
    if (!SupabaseConfig.siap) return;
    try {
      final j = await supabase
          .from('versi_aplikasi')
          .select()
          .eq('id', 1)
          .maybeSingle();
      if (j != null) {
        await db.simpanPengaturan(
          _kunci,
          jsonEncode(InfoVersi.dariJson(j).keJson()),
        );
      }
      await supabase.from('perangkat').upsert({
        'id_hp': await db.idHp(),
        'platform': 'android',
        'versi': versiRilis,
        'terakhir_aktif': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<List<Perangkat>> daftarPerangkat() async {
    final rows = await supabase
        .from('perangkat')
        .select()
        .order('terakhir_aktif', ascending: false);
    return [for (final r in rows) Perangkat.dariJson(r)];
  }

  /// Jadikan versi HP ini sebagai versi terbaru (setelah rilis).
  Future<void> terbitkan({String? catatan, String? urlAndroid}) async {
    await supabase.from('versi_aplikasi').upsert({
      'id': 1,
      'versi_terbaru': versiRilis,
      'catatan': ?catatan,
      'url_android': ?urlAndroid,
    });
    await perbarui();
  }
}
