import 'dart:async';
import 'dart:math';

import 'sinkron.dart';

/// Keadaan sinkron untuk penanda online/offline.
class StatusSinkron {
  const StatusSinkron({
    this.online = true,
    this.berjalan = false,
    this.kabar,
    this.galat,
    this.hasil,
    this.selesai,
    this.catatan = const [],
  });

  /// Wi-Fi / data seluler menyala. Belum tentu internetnya jalan; itu baru
  /// ketahuan dari [galat] sinkron.
  final bool online;
  final bool berjalan;

  /// Langkah yang sedang dikerjakan, selama [berjalan].
  final String? kabar;

  /// Galat sinkron terakhir; null kalau yang terakhir berhasil.
  final Object? galat;

  /// Hasil sinkron terakhir yang berhasil, dan kapan.
  final HasilSinkron? hasil;
  final DateTime? selesai;

  /// Catatan dari semua sinkron sejak terakhir dibaca di halaman Sinkron,
  /// supaya catatan dari sinkron otomatis tidak hilang.
  final List<String> catatan;

  StatusSinkron _ubah({
    bool? online,
    bool? berjalan,
    String? kabar,
    List<String>? catatan,
  }) => StatusSinkron(
    online: online ?? this.online,
    berjalan: berjalan ?? this.berjalan,
    kabar: kabar ?? this.kabar,
    galat: galat,
    hasil: hasil,
    selesai: selesai,
    catatan: catatan ?? this.catatan,
  );
}

typedef JalankanSinkron =
    Future<HasilSinkron> Function(void Function(String kabar) kabar);

/// Satu-satunya jalan untuk sinkron, otomatis maupun dari tombol, supaya
/// tidak pernah ada dua sinkron berjalan bersamaan.
///
/// Selama [mulai] (app terbuka, sudah login) dan ada jaringan, sinkron jalan
/// sendiri:
/// - saat dibuka, dan saat jaringan menyala lagi;
/// - [jedaPerubahan] setelah ada data baru di HP (absen, jamaah, wajah);
/// - setiap [berkala], untuk menarik data dari HP lain;
/// - saat app kembali dari latar, kalau sinkron terakhir sudah lewat
///   [jedaKembali].
///
/// Kalau gagal, percobaan otomatis berikutnya makin jarang (30 dtk, 1, 2, 4
/// menit, lalu tiap [berkala]) sampai berhasil atau jaringan menyala lagi.
class LayananSinkron {
  LayananSinkron({
    required this.jalankan,
    required this.boleh,
    required this.jaringan,
    required this.belumTerkirim,
    this.jedaPerubahan = const Duration(seconds: 5),
    this.berkala = const Duration(minutes: 5),
    this.jedaKembali = const Duration(minutes: 1),
    DateTime Function()? jam,
  }) : _jam = jam ?? DateTime.now;

  final JalankanSinkron jalankan;

  /// Sinkron otomatis hanya jalan kalau ini true (login, bukan mode coba,
  /// tidak wajib update). Sinkron dari tombol tidak memeriksa ini.
  final Future<bool> Function() boleh;

  /// Ada jaringan atau tidak; event pertama = keadaan saat ini.
  final Stream<bool> jaringan;

  /// Jumlah data di HP yang belum terkirim.
  final Stream<int> belumTerkirim;

  final Duration jedaPerubahan;
  final Duration berkala;
  final Duration jedaKembali;
  final DateTime Function() _jam;

  final _pantau = StreamController<StatusSinkron>.broadcast();
  StatusSinkron _status = const StatusSinkron();

  StatusSinkron get status => _status;
  Stream<StatusSinkron> get pantau => _pantau.stream;

  Future<HasilSinkron>? _berjalan;
  bool _jalan = false;
  bool _latar = false;
  bool _perluLagi = false;
  bool _tahuJaringan = false;
  int _gagal = 0;
  int? _belum;
  DateTime? _coba;
  Timer? _timer;
  DateTime? _jadwal;
  final _langganan = <StreamSubscription<Object?>>[];

  bool get _otomatisJalan => _jalan && !_latar;

  void mulai() {
    if (_jalan) return;
    _jalan = true;
    _langganan
      // Galat stream (mis. plugin jaringan gagal) tidak boleh mematikan app.
      ..add(jaringan.listen(_saatJaringan, onError: (Object _) {}))
      ..add(belumTerkirim.listen(_saatBelum, onError: (Object _) {}));
  }

  Future<void> berhenti() async {
    _jalan = false;
    _tahuJaringan = false;
    _belum = null;
    _batalkanJadwal();
    for (final l in _langganan) {
      await l.cancel();
    }
    _langganan.clear();
  }

  Future<void> tutup() async {
    await berhenti();
    await _pantau.close();
  }

  /// App ke latar (layar mati / pindah app): tidak ada sinkron otomatis.
  void keLatar() {
    _latar = true;
    _batalkanJadwal();
  }

  /// App kembali ke depan.
  void kembali() {
    if (!_latar) return;
    _latar = false;
    final coba = _coba;
    final lama = coba == null || _jam().difference(coba) >= jedaKembali;
    _jadwalkan(lama ? Duration.zero : _jedaSetelahSelesai());
  }

  /// Sinkron sekarang juga (tombol). Kalau sinkron sedang berjalan, ikut
  /// menunggu yang itu. Galat diteruskan ke pemanggil.
  Future<HasilSinkron> sinkron() =>
      _berjalan ??= _jalankan().whenComplete(() => _berjalan = null);

  /// Catatan sudah dibaca di halaman Sinkron.
  void bersihkanCatatan() => _kabari(_status._ubah(catatan: const []));

  Future<HasilSinkron> _jalankan() async {
    _batalkanJadwal();
    _perluLagi = false;
    _coba = _jam();
    _kabari(_status._ubah(berjalan: true, kabar: 'Menghubungi server…'));
    try {
      final h = await jalankan((k) => _kabari(_status._ubah(kabar: k)));
      _gagal = 0;
      _kabari(
        StatusSinkron(
          online: _status.online,
          hasil: h,
          selesai: _jam(),
          catatan: [..._status.catatan, ...h.catatan],
        ),
      );
      return h;
    } catch (e) {
      _gagal++;
      _kabari(
        StatusSinkron(
          online: _status.online,
          galat: e,
          hasil: _status.hasil,
          selesai: _status.selesai,
          catatan: _status.catatan,
        ),
      );
      rethrow;
    } finally {
      _jadwalkan(
        _perluLagi && _gagal == 0 ? jedaPerubahan : _jedaSetelahSelesai(),
      );
    }
  }

  Future<void> _otomatis() async {
    _jadwal = null;
    if (!_otomatisJalan) return;
    if (_berjalan != null) {
      _perluLagi = true;
      return;
    }
    bool ok;
    try {
      ok = _status.online && await boleh();
    } catch (_) {
      ok = false;
    }
    if (!_otomatisJalan) return;
    if (!ok) {
      _jadwalkan(berkala);
      return;
    }
    try {
      await sinkron();
    } catch (_) {
      // Sudah tercatat di status; dicoba lagi sesuai jadwal.
    }
  }

  void _saatJaringan(bool ada) {
    final pertama = !_tahuJaringan;
    final dulu = _status.online;
    _tahuJaringan = true;
    if (ada != dulu) _kabari(_status._ubah(online: ada));
    if (!ada) {
      _batalkanJadwal();
    } else if (pertama || !dulu) {
      _gagal = 0;
      _jadwalkan(pertama ? Duration.zero : const Duration(seconds: 2));
    }
  }

  void _saatBelum(int n) {
    final dulu = _belum;
    _belum = n;
    // Hanya data baru. Turunnya angka (terkirim) tidak memicu apa-apa.
    if (dulu == null || n <= dulu) return;
    if (_berjalan != null) {
      _perluLagi = true;
    } else if (_gagal == 0) {
      _jadwalkan(jedaPerubahan);
    }
  }

  Duration _jedaSetelahSelesai() {
    if (_gagal == 0) return berkala;
    final mundur = Duration(seconds: 30 * pow(2, min(_gagal - 1, 10)).toInt());
    return mundur < berkala ? mundur : berkala;
  }

  /// Menjadwalkan sinkron otomatis; jadwal yang lebih cepat dipertahankan.
  void _jadwalkan(Duration jeda) {
    if (!_otomatisJalan || !_tahuJaringan || !_status.online) return;
    final pada = _jam().add(jeda);
    final ada = _jadwal;
    if (ada != null && !ada.isAfter(pada)) return;
    _timer?.cancel();
    _jadwal = pada;
    _timer = Timer(jeda, _otomatis);
  }

  void _batalkanJadwal() {
    _timer?.cancel();
    _timer = null;
    _jadwal = null;
  }

  void _kabari(StatusSinkron s) {
    _status = s;
    if (!_pantau.isClosed) _pantau.add(s);
  }
}
