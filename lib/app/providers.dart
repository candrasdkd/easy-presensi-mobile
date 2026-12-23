import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/db/app_database.dart';
import '../core/easysabil/layanan_easysabil.dart';
import '../core/peran.dart';
import '../core/security/pin.dart';
import '../core/sinkron/layanan_sinkron.dart';
import '../core/sinkron/server_sinkron.dart';
import '../core/sinkron/sinkron.dart';
import '../core/supabase_client.dart';
import '../core/versi/versi.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final pinServiceProvider = Provider<PinService>(
  (ref) => PinService(ref.watch(databaseProvider)),
);

/// Sesi login Supabase. Tersimpan di HP, jadi tetap ada saat offline.
final sessionProvider = StreamProvider<Session?>((ref) async* {
  final auth = supabase.auth;
  yield auth.currentSession;
  // Token yang gagal diperpanjang karena offline muncul sebagai galat di
  // stream ini, padahal sesinya masih ada di HP. Kalau diteruskan, gerbang
  // aplikasi memuat ulang terus-menerus. Login yang benar-benar berakhir
  // datang sebagai event `signedOut`, bukan galat.
  yield* auth.onAuthStateChange
      .handleError((Object _) {})
      .map((state) => state.session);
});

final pinSudahDiaturProvider = FutureProvider<bool>(
  (ref) => ref.watch(pinServiceProvider).sudahDiatur(),
);

final sesiTerbukaProvider = StreamProvider<SesiRow?>(
  (ref) => ref.watch(databaseProvider).pantauSesiTerbuka(),
);

class RingkasanBeranda {
  const RingkasanBeranda({
    required this.idHp,
    required this.hadirHariIni,
    required this.belum,
    required this.sinkronTerakhir,
    required this.kirimTerakhir,
    required this.totalJamaah,
    required this.jamaahBerwajah,
    required this.riwayat,
  });

  final String idHp;
  final int hadirHariIni;
  final BelumTerkirim belum;

  /// Terakhir kali data diambil dari server, dan data HP ini dikirim.
  final DateTime? sinkronTerakhir;
  final DateTime? kirimTerakhir;
  final int totalJamaah;
  final int jamaahBerwajah;

  /// (tanggal, hadir) pertemuan terakhir, lama → baru.
  final List<(String, int)> riwayat;
}

/// Berdetak setiap kali tabel jamaah/wajah/sesi/absensi berubah.
final _perubahanDataProvider = StreamProvider<void>((ref) {
  final db = ref.watch(databaseProvider);
  return db.tableUpdates(
    TableUpdateQuery.onAllTables([db.jamaah, db.wajah, db.sesi, db.absensi]),
  );
});

/// Waktu sinkron terakhir yang berhasil (tersimpan di HP).
final sinkronTerakhirProvider = StreamProvider<DateTime?>(
  (ref) => ref
      .watch(databaseProvider)
      .pantauPengaturan(KunciPengaturan.lastSyncAt)
      .map((v) => v == null ? null : DateTime.tryParse(v)),
);

final ringkasanBerandaProvider = FutureProvider<RingkasanBeranda>((ref) async {
  ref.watch(_perubahanDataProvider);
  // Waktu sinkron disimpan setelah data terakhir terkirim, jadi perlu
  // dipantau sendiri supaya "sinkron terakhir" tidak tertinggal.
  ref.watch(sinkronTerakhirProvider);
  final db = ref.watch(databaseProvider);
  final sync = await db.bacaPengaturan(KunciPengaturan.lastSyncAt);
  final kirim = await db.bacaPengaturan(KunciPengaturan.lastKirimAt);
  final (total, berwajah) = await db.jumlahJamaahDanWajah();
  return RingkasanBeranda(
    totalJamaah: total,
    jamaahBerwajah: berwajah,
    riwayat: await db.riwayatHadir(6),
    idHp: await db.idHp(),
    hadirHariIni: await db.jumlahHadir(formatTanggal(DateTime.now())),
    belum: await db.hitungBelumTerkirim(),
    sinkronTerakhir: sync == null ? null : DateTime.tryParse(sync),
    kirimTerakhir: kirim == null ? null : DateTime.tryParse(kirim),
  );
});

/// Apakah scan wajah mewajibkan kedip (anti foto). Default: tidak.
final wajibKedipProvider = StreamProvider<bool>(
  (ref) => ref
      .watch(databaseProvider)
      .pantauPengaturan(KunciPengaturan.wajibKedip)
      .map((v) => v == '1'),
);

/// Nada saat absen berhasil atau gagal. Default: bersuara.
final suaraAbsenProvider = StreamProvider<bool>(
  (ref) => ref
      .watch(databaseProvider)
      .pantauPengaturan(KunciPengaturan.suaraAbsen)
      .map((v) => v != '0'),
);

final layananVersiProvider = Provider<LayananVersi>(
  (ref) => LayananVersi(ref.watch(databaseProvider)),
);

/// Info versi terakhir dari server (tersimpan di HP, jadi ada saat offline).
final infoVersiProvider = StreamProvider<InfoVersi?>(
  (ref) => ref.watch(layananVersiProvider).pantau(),
);

/// Cek versi sekali saat app dibuka (diam kalau offline).
final cekVersiAwalProvider = FutureProvider<void>(
  (ref) => ref.read(layananVersiProvider).perbarui(),
);

final layananPeranProvider = Provider<LayananPeran>(
  (ref) => LayananPeran(ref.watch(databaseProvider)),
);

/// Akun yang login bukan admin: app jalan di HP saja, tanpa sinkron.
final modeCobaProvider = StreamProvider<bool>((ref) {
  final idUser = ref.watch(sessionProvider).value?.user.id;
  return ref.watch(layananPeranProvider).pantauModeCoba(idUser);
});

/// Cek peran sekali per akun saat app dibuka (diam kalau offline).
final cekPeranAwalProvider = FutureProvider<void>((ref) {
  ref.watch(sessionProvider.select((s) => s.value?.user.id));
  return ref.read(layananPeranProvider).perbarui();
});

final layananEasySabilProvider = Provider<LayananEasySabil>(
  (ref) => LayananEasySabil(ref.watch(databaseProvider)),
);

/// Email akun EasySabil yang login di HP ini (null = belum).
final emailEasySabilProvider = StreamProvider<String?>(
  (ref) => ref.watch(layananEasySabilProvider).pantauEmail(),
);

/// Unduh otomatis + tombol Sinkron (unduh & kirim). Dimulai oleh gerbang
/// aplikasi setelah login (lihat `app.dart`).
final layananSinkronProvider = Provider<LayananSinkron>((ref) {
  final db = ref.watch(databaseProvider);
  final layanan = LayananSinkron(
    jalankan: ({required kirim, required kabar}) async {
      final hasil = await MesinSinkron(
        db,
        SupabaseServerSinkron(supabase),
      ).jalankan(kirim: kirim, kabar: kabar);
      await ref.read(layananVersiProvider).perbarui();
      return hasil;
    },
    boleh: () async {
      if (!SupabaseConfig.siap || supabase.auth.currentSession == null) {
        return false;
      }
      if (await ref.read(layananPeranProvider).modeCoba()) return false;
      final versi = await ref.read(layananVersiProvider).tersimpan();
      return !(versi?.wajibUpdate() ?? false);
    },
    jaringan: _pantauJaringan(),
  );
  ref.onDispose(layanan.tutup);
  return layanan;
});

/// Ada jaringan (Wi-Fi / data seluler / kabel) atau tidak. Bisa didengarkan
/// berkali-kali: sinkron otomatis berhenti saat keluar akun dan mendengarkan
/// lagi setelah login.
Stream<bool> _pantauJaringan() =>
    Stream.multi((c) => c.addStream(_alurJaringan()).whenComplete(c.close));

Stream<bool> _alurJaringan() async* {
  final c = Connectivity();
  bool ada(List<ConnectivityResult> r) => !r.contains(ConnectivityResult.none);
  yield ada(await c.checkConnectivity());
  yield* c.onConnectivityChanged.map(ada);
}

final statusSinkronProvider = StreamProvider<StatusSinkron>((ref) async* {
  final layanan = ref.watch(layananSinkronProvider);
  yield layanan.status;
  yield* layanan.pantau;
});
