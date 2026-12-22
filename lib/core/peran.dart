import 'db/app_database.dart';
import 'supabase_client.dart';

/// Peran akun yang login di HP ini.
///
/// Akun yang tidak terdaftar di tabel `admin` (misalnya akun penguji Google
/// Play) tidak bisa membaca/menulis data server karena RLS. App tetap bisa
/// dipakai penuh di HP — data hanya tersimpan lokal — dan disebut **mode coba**.
///
/// Hasil cek disimpan per akun supaya tetap diketahui saat offline. Selama
/// belum pernah dicek, akun dianggap admin (perilaku lama tidak berubah).
class LayananPeran {
  LayananPeran(this.db);
  final AppDatabase db;

  static String _kunci(String idUser) => 'peran_$idUser';
  static const penguji = 'penguji';
  static const admin = 'admin';

  /// True kalau akun ini sudah diketahui bukan admin.
  Stream<bool> pantauModeCoba(String? idUser) => idUser == null
      ? Stream.value(false)
      : db.pantauPengaturan(_kunci(idUser)).map((v) => v == penguji);

  /// Status mode coba akun yang sedang login, dari simpanan terakhir.
  Future<bool> modeCoba() async {
    final user = supabase.auth.currentUser;
    if (user == null) return false;
    return await db.bacaPengaturan(_kunci(user.id)) == penguji;
  }

  /// Tanya server apakah akun ini admin. Diam kalau offline.
  Future<void> perbarui() async {
    if (!SupabaseConfig.siap) return;
    final user = supabase.auth.currentUser;
    if (user == null) return;
    try {
      final hasil = await supabase.rpc<bool>('is_admin');
      await db.simpanPengaturan(_kunci(user.id), hasil ? admin : penguji);
    } catch (_) {}
  }
}
