import 'dart:async';
import 'dart:math';

import 'sinkron.dart';

/// Keadaan sinkron untuk penanda online/offline.
class StatusSinkron {
  const StatusSinkron({
    this.online = true,
    this.berjalan = false,
    this.kirim = false,
    this.kabar,
    this.galat,
    this.galatKirim,
    this.hasil,
    this.selesai,
    this.catatan = const [],
  });

  /// Wi-Fi / data seluler menyala. Belum tentu internetnya jalan; itu baru
  /// ketahuan dari [galat] sinkron.
  final bool online;
  final bool berjalan;

  /// Yang sedang atau terakhir berjalan itu dari tombol (mengirim data HP
  /// ini), bukan unduhan otomatis.
  final bool kirim;

  /// Langkah yang sedang dikerjakan, selama [berjalan].
  final String? kabar;

  /// Galat sinkron terakhir; null kalau yang terakhir berhasil.
  final Object? galat;

  /// Galat pengiriman terakhir. Bertahan walau unduhan otomatis sesudahnya
  /// berhasil, sampai data dikirim lagi, supaya sebabnya sempat dibaca.
  final Object? galatKirim;

  /// Hasil sinkron terakhir yang berhasil, dan kapan.
  final HasilSinkron? hasil;
  final DateTime? selesai;

  /// Catatan dari semua sinkron sejak terakhir dibaca di halaman Kirim data,
  /// supaya catatan dari sinkron otomatis tidak hilang.
  final List<String> catatan;

  StatusSinkron _ubah({
    bool? online,
    bool? berjalan,
    bool? kirim,
    String? kabar,
    List<String>? catatan,
  }) => StatusSinkron(
    online: online ?? this.online,
    berjalan: berjalan ?? this.berjalan,
    kirim: kirim ?? this.kirim,
    kabar: kabar ?? this.kabar,
    galat: galat,
    galatKirim: galatKirim,
    hasil: hasil,
    selesai: selesai,
    catatan: catatan ?? this.catatan,
  );
}

/// [kirim] false = hanya unduh data dari server, tanpa mengirim data HP ini.
typedef JalankanSinkron =
    Future<HasilSinkron> Function({
      required bool kirim,
      required void Function(String kabar) kabar,
    });

/// Satu-satunya jalan untuk sinkron, otomatis maupun dari tombol, supaya
/// tidak pernah ada dua sinkron berjalan bersamaan.
///
/// Data dari HP ini (absen, jamaah, wajah) hanya dikirim lewat tombol
/// ([sinkron]). Yang otomatis hanya **mengunduh** data server (jamaah,
/// wajah, sesi & absensi dari HP lain, versi app), selama [mulai] (app
/// terbuka, sudah login) dan ada jaringan:
/// - saat dibuka, dan saat jaringan menyala lagi;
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
    this.berkala = const Duration(minutes: 5),
    this.jedaKembali = const Duration(minutes: 1),
    DateTime Function()? jam,
  }) : _jam = jam ?? DateTime.now;

  final JalankanSinkron jalankan;

  /// Sinkron otomatis hanya jalan kalau ini true (login, bukan mode coba,
  /// tidak wajib update). Sinkron dari tombol tidak memeriksa ini.
  final Future<bool> Function() boleh;

  /// Ada jaringan atau tidak; event pertama = keadaan saat ini. Didengarkan
  /// ulang setiap [mulai], jadi harus bisa lebih dari sekali.
  final Stream<bool> jaringan;

  final Duration berkala;
  final Duration jedaKembali;
  final DateTime Function() _jam;

  final _pantau = StreamController<StatusSinkron>.broadcast();
  StatusSinkron _status = const StatusSinkron();

  StatusSinkron get status => _status;
  Stream<StatusSinkron> get pantau => _pantau.stream;

  Future<HasilSinkron>? _berjalan;
  bool _berjalanKirim = false;
  Future<HasilSinkron>? _antre;
  bool _jalan = false;
  bool _latar = false;
  bool _tahuJaringan = false;
  int _gagal = 0;
  DateTime? _coba;
  Timer? _timer;
  DateTime? _jadwal;
  final _langganan = <StreamSubscription<Object?>>[];

  bool get _otomatisJalan => _jalan && !_latar;

  void mulai() {
    if (_jalan) return;
    _jalan = true;
    // Galat stream (mis. plugin jaringan gagal) tidak boleh mematikan app.
    _langganan.add(jaringan.listen(_saatJaringan, onError: (Object _) {}));
  }

  Future<void> berhenti() async {
    _jalan = false;
    _tahuJaringan = false;
    _batalkanJadwal();
    // Dikosongkan dulu: [mulai] bisa dipanggil lagi selagi menunggu.
    final lama = [..._langganan];
    _langganan.clear();
    for (final l in lama) {
      await l.cancel();
    }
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

  /// Sinkron sekarang juga (tombol): unduh lalu kirim data HP ini. Kalau
  /// unduhan otomatis sedang berjalan, menunggu itu selesai dulu; kalau
  /// sinkron dari tombol sedang berjalan, ikut menunggu yang itu. Galat
  /// diteruskan ke pemanggil.
  Future<HasilSinkron> sinkron() {
    final ada = _berjalan;
    if (ada == null) return _mulaiJalan(kirim: true);
    if (_berjalanKirim) return ada;
    // Tombol langsung terlihat bekerja, walau masih menunggu unduhan.
    _kabari(_status._ubah(kirim: true));
    return _antre ??= ada.then<void>((_) {}, onError: (Object _) {}).then((_) {
      _antre = null;
      return sinkron();
    });
  }

  Future<HasilSinkron> _mulaiJalan({required bool kirim}) {
    _berjalanKirim = kirim;
    return _berjalan = _jalankan(
      kirim: kirim,
    ).whenComplete(() => _berjalan = null);
  }

  /// Catatan sudah dibaca di halaman Kirim data.
  void bersihkanCatatan() => _kabari(_status._ubah(catatan: const []));

  Future<HasilSinkron> _jalankan({required bool kirim}) async {
    _batalkanJadwal();
    _coba = _jam();
    _kabari(
      _status._ubah(berjalan: true, kirim: kirim, kabar: 'Menghubungi server…'),
    );
    try {
      final h = await jalankan(
        kirim: kirim,
        kabar: (k) => _kabari(_status._ubah(kabar: k)),
      );
      _gagal = 0;
      _kabari(
        StatusSinkron(
          online: _status.online,
          kirim: kirim,
          galatKirim: kirim ? null : _status.galatKirim,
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
          kirim: kirim,
          galat: e,
          galatKirim: kirim ? e : _status.galatKirim,
          hasil: _status.hasil,
          selesai: _status.selesai,
          catatan: _status.catatan,
        ),
      );
      rethrow;
    } finally {
      _jadwalkan(_jedaSetelahSelesai());
    }
  }

  Future<void> _otomatis() async {
    _jadwal = null;
    // Yang sedang berjalan juga mengunduh; jadwal berikutnya dibuat saat
    // ia selesai.
    if (!_otomatisJalan || _berjalan != null) return;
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
    if (_berjalan != null) return; // tombol ditekan selagi memeriksa
    try {
      await _mulaiJalan(kirim: false);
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
