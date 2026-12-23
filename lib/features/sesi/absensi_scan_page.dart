import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/app_database.dart';
import '../../core/db/jamaah_db.dart';
import '../../core/db/sesi_db.dart';
import '../../core/face/cahaya.dart';
import '../../core/face/face_detector.dart';
import '../../core/face/face_embedder.dart';
import '../../core/face/face_matcher.dart';
import '../../core/face/face_scan_controller.dart';
import '../../core/face/liveness.dart';
import '../../core/face/widgets/kamera_wajah_view.dart';
import '../../core/format.dart';
import '../../core/layar.dart';
import '../../core/sinkron/layanan_sinkron.dart';
import '../../core/suara.dart';
import '../auth/minta_pin.dart';
import '../sinkron/penanda_sinkron.dart';
import 'sesi_page.dart';

enum _JenisHasil {
  hadir(SuaraAbsen.berhasil),
  sudah(SuaraAbsen.sudah),
  ragu(SuaraAbsen.gagal),
  tidakDikenal(SuaraAbsen.gagal);

  const _JenisHasil(this.suara);
  final SuaraAbsen suara;
}

class _Hasil {
  const _Hasil(this.jenis, this.judul, this.sub, {this.rincian});
  final _JenisHasil jenis;
  final String judul;
  final String sub;

  /// Angka kecil untuk pengurus, mis. "Kemiripan 0.71 · perlu 0.75".
  final String? rincian;
}

/// Mode scan absensi: kamera menyala terus, setiap jamaah yang lewat
/// dicatat otomatis. Keluar dari layar ini perlu PIN admin.
class AbsensiScanPage extends ConsumerStatefulWidget {
  const AbsensiScanPage({super.key, required this.sesi});
  final SesiRow sesi;

  @override
  ConsumerState<AbsensiScanPage> createState() => _AbsensiScanPageState();
}

class _AbsensiScanPageState extends ConsumerState<AbsensiScanPage> {
  /// Hasil tampil minimal selama ini, lalu scan berikutnya boleh mulai
  /// begitu wajah meninggalkan bingkai.
  static const _tampilMinimal = Duration(milliseconds: 1500);

  /// Kalau orang berikutnya langsung masuk tanpa jeda, tetap lanjut.
  static const _tampilMaksimal = Duration(milliseconds: 4000);

  /// Tanpa wajah selama ini → kamera dimatikan, tampil tombol "Klik Untuk
  /// Absensi". Layar tetap menyala.
  /// Null = kamera tidak pernah istirahat.
  Duration? _batasIdle = const Duration(seconds: 30);

  late final FaceScanController _kamera;
  final _kedip = DetektorKedip();
  bool _wajibKedip = false;
  bool _bersuara = true;
  int _stabil = 0;

  /// Masalah cahaya di frame yang terakhir diambil.
  MasalahCahaya? _cahaya;

  List<SampelWajah> _sampel = const [];
  Map<String, String> _nama = const {};
  FaceMatcher _matcher = FaceMatcher();
  GabungFrame _gabung = GabungFrame(FaceMatcher());
  bool _memuat = true;

  String _arahan = 'Berdiri di depan kamera';
  StatusBingkai _status = StatusBingkai.mencari;
  _Hasil? _hasil;
  DateTime? _waktuHasil;
  bool _keluar = false;

  bool _idle = false;
  bool _menyalakan = false;
  DateTime _aktifTerakhir = DateTime.now();
  Timer? _pemantauIdle;

  AppDatabase get _db => ref.read(databaseProvider);

  @override
  void initState() {
    super.initState();
    layarTetapNyala(true);
    _kamera = FaceScanController(saatFrame: _saatFrame, saatSidik: _saatSidik)
      ..jeda();
    _siapkan();
  }

  Future<void> _siapkan() async {
    final db = _db;
    final ambang = await db.ambangSkor();
    final selisih = await db.selisihSkor();
    final idle = await db.batasIdleDetik();
    _batasIdle = idle <= 0 ? null : Duration(seconds: idle);
    final wajibKedip = await db.wajibKedip();
    _bersuara = await db.suaraAbsen();
    if (_bersuara) unawaited(siapkanSuara());
    if (!mounted) return;
    setState(() {
      _matcher = FaceMatcher(ambang: ambang, selisihMinimal: selisih);
      _gabung = GabungFrame(_matcher);
      _wajibKedip = wajibKedip;
    });
    await _muatJamaah();
    if (!mounted) return;
    setState(() => _memuat = false);
    await _kamera.mulai();
    _kamera.lanjut();
    _aktifTerakhir = DateTime.now();
    _pemantauIdle = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _cekIdle(),
    );
  }

  /// Sidik wajah & nama jamaah dari database HP.
  Future<void> _muatJamaah() async {
    final sampel = await _db.semuaSampelWajah(
      versiModel: FaceEmbedder.versiModel,
    );
    final daftar = await _db.pantauKehadiran(widget.sesi.tanggal).first;
    if (!mounted) return;
    setState(() {
      _sampel = sampel;
      _nama = {for (final k in daftar) k.jamaah.id: k.jamaah.namaTampil};
    });
  }

  /// Sinkron otomatis membawa jamaah / wajah dari HP lain: langsung
  /// dikenali tanpa keluar dari mode scan.
  void _saatSinkron(
    AsyncValue<StatusSinkron>? dulu,
    AsyncValue<StatusSinkron> kini,
  ) {
    final h = kini.value?.hasil;
    if (h == null || identical(h, dulu?.value?.hasil) || _memuat) return;
    if ((h.diterima['jamaah'] ?? 0) + (h.diterima['wajah'] ?? 0) == 0) return;
    _muatJamaah().catchError(
      (Object e) => debugPrint('Gagal memuat ulang jamaah: $e'),
    );
  }

  void _cekIdle() {
    if (!mounted || _idle || _menyalakan || _memuat || _hasil != null) return;
    final batas = _batasIdle;
    if (batas == null) return;
    if (DateTime.now().difference(_aktifTerakhir) < batas) return;
    _kedip.reset();
    _stabil = 0;
    setState(() => _idle = true);
    _kamera.matikanKamera();
  }

  Future<void> _bangunkan() async {
    if (!_idle || _menyalakan) return;
    HapticFeedback.selectionClick();
    layarTetapNyala(true);
    setState(() {
      _idle = false;
      _menyalakan = true;
      _arahan = 'Berdiri di depan kamera';
      _status = StatusBingkai.mencari;
    });
    await _kamera.mulai();
    if (!mounted) return;
    _kamera.lanjut();
    _aktifTerakhir = DateTime.now();
    setState(() => _menyalakan = false);
  }

  @override
  void dispose() {
    _pemantauIdle?.cancel();
    layarTetapNyala(false);
    _kamera.dispose();
    super.dispose();
  }

  void _bunyikan(SuaraAbsen suara) {
    if (_bersuara) unawaited(putarSuara(suara));
  }

  void _ubah(String arahan, StatusBingkai status) {
    if (!mounted || (arahan == _arahan && status == _status)) return;
    setState(() {
      _arahan = arahan;
      _status = status;
    });
  }

  void _siapBerikutnya() {
    _kedip.reset();
    _gabung.reset();
    _stabil = 0;
    setState(() {
      _hasil = null;
      _waktuHasil = null;
      _arahan = 'Berdiri di depan kamera';
      _status = StatusBingkai.mencari;
    });
  }

  bool _saatFrame(InfoWajah info) {
    if (info.masalah != MasalahWajah.tidakAda) _aktifTerakhir = DateTime.now();
    // Sedang menampilkan hasil: tunggu wajah pergi (atau waktu habis).
    if (_waktuHasil != null) {
      final lama = DateTime.now().difference(_waktuHasil!);
      final pergi = info.masalah == MasalahWajah.tidakAda;
      if ((pergi && lama >= _tampilMinimal) || lama >= _tampilMaksimal) {
        _siapBerikutnya();
      }
      return false;
    }

    if (!info.layak) {
      _stabil = 0;
      if (info.masalah == MasalahWajah.tidakAda) {
        _kedip.reset();
        _gabung.reset();
      }
      _ubah(
        pesanMasalah(info.masalah!),
        info.masalah == MasalahWajah.tidakAda
            ? StatusBingkai.mencari
            : StatusBingkai.sesuaikan,
      );
      return false;
    }

    if (_wajibKedip && !_kedip.lulus) {
      final t = _kedip.proses(info.mataKiri, info.mataKanan);
      if (t == TahapKedip.gagal) _kedip.reset();
      if (!_kedip.lulus) {
        _ubah('Kedipkan mata', StatusBingkai.pas);
        return false;
      }
    }

    if (info.yaw.abs() > 12 || !info.mataTerbuka) {
      _stabil = 0;
      _ubah(
        info.mataTerbuka ? 'Lihat lurus ke kamera' : 'Buka mata',
        StatusBingkai.sesuaikan,
      );
      return false;
    }
    // Sedang mengumpulkan frame berikutnya dari orang yang sama.
    if (_gabung.sedangMengumpulkan) {
      _cahaya = info.cahaya?.masalah;
      _ubah('Tahan…', StatusBingkai.pas);
      return true;
    }
    _stabil++;
    _ubah('Tahan…', StatusBingkai.pas);
    // Tanpa kedip, tahan sedikit lebih lama supaya bukan wajah yang lewat.
    if (_stabil < (_wajibKedip ? 2 : 3)) return false;
    _stabil = 0;
    _cahaya = info.cahaya?.masalah;
    return true;
  }

  /// Dipanggil controller tanpa ditunggu, dan controller berhenti sampai
  /// [FaceScanController.lanjut]. Apa pun yang terjadi kamera harus lanjut;
  /// kalau tidak, scan berhenti diam-diam.
  Future<void> _saatSidik(SidikWajah sidik) async {
    try {
      await _prosesSidik(sidik);
    } catch (e, st) {
      debugPrint('Gagal memproses hasil scan: $e\n$st');
      _gabung.reset();
      if (mounted) {
        HapticFeedback.heavyImpact();
        _bunyikan(SuaraAbsen.gagal);
        setState(() {
          _hasil = const _Hasil(
            _JenisHasil.tidakDikenal,
            'Gagal mencatat',
            'Coba lagi, atau minta absen manual ke pengurus',
          );
          _waktuHasil = DateTime.now();
          _arahan = 'Coba lagi';
          _status = StatusBingkai.gagal;
        });
      }
    } finally {
      if (mounted) _kamera.lanjut();
    }
  }

  Future<void> _prosesSidik(SidikWajah sidik) async {
    _aktifTerakhir = DateTime.now();
    final gabungan = _gabung.tambah(sidik.embedding, _sampel);
    // Belum yakin dari frame ini: ambil frame berikutnya.
    if (gabungan == null) return;
    final (cocok, sidikTerpakai) = gabungan;
    // Cahaya hanya disebut kalau scan gagal; yang dikenali tetap tercatat.
    final cahaya = _cahaya;
    final rincian = rincianSkor(cocok, _matcher);
    _Hasil hasil;
    switch (cocok.status) {
      case StatusCocok.hadir:
        final id = cocok.terbaik!.idJamaah;
        final nama = _nama[id] ?? 'Jamaah';
        final h = await _db.absen(
          widget.sesi,
          id,
          cara: 'wajah',
          skor: cocok.terbaik!.skor,
        );
        if (h is AbsenTercatat && layakDipelajari(cocok, _matcher)) {
          unawaited(_belajar(id, sidikTerpakai));
        }
        hasil = switch (h) {
          AbsenTercatat(:final absen) => _Hasil(
            _JenisHasil.hadir,
            nama,
            'Hadir · ${formatJam(absen.jamMasuk)}',
          ),
          SudahAbsen(:final absen) => _Hasil(
            _JenisHasil.sudah,
            nama,
            'Sudah absen tadi jam ${formatJam(absen.jamMasuk)}',
          ),
        };
      case StatusCocok.ragu:
        hasil = _Hasil(
          _JenisHasil.ragu,
          'Kurang yakin',
          cahaya == null
              ? 'Mundur sedikit, lalu coba lagi'
              : pesanCahaya(cahaya),
          rincian: rincian,
        );
      case StatusCocok.tidakDikenali when _sampel.isEmpty:
        hasil = const _Hasil(
          _JenisHasil.tidakDikenal,
          'Belum ada data wajah',
          'Ambil data dari beranda, atau daftarkan wajah dulu',
        );
      case StatusCocok.tidakDikenali:
        hasil = _Hasil(
          _JenisHasil.tidakDikenal,
          'Wajah tidak dikenali',
          cahaya == null
              ? 'Minta absen manual ke pengurus'
              : pesanCahaya(cahaya),
          rincian: rincian,
        );
    }
    if (!mounted) return;

    hasil.jenis == _JenisHasil.hadir
        ? HapticFeedback.mediumImpact()
        : HapticFeedback.heavyImpact();
    _bunyikan(hasil.jenis.suara);
    final ok =
        hasil.jenis == _JenisHasil.hadir || hasil.jenis == _JenisHasil.sudah;
    setState(() {
      _hasil = hasil;
      _waktuHasil = DateTime.now();
      _arahan = ok ? 'Terima kasih' : 'Coba lagi';
      _status = ok ? StatusBingkai.berhasil : StatusBingkai.gagal;
    });
    // "Kurang yakin" boleh langsung dicoba lagi oleh orang yang sama.
    if (hasil.jenis == _JenisHasil.ragu) {
      _waktuHasil = DateTime.now().subtract(_tampilMaksimal - _tampilMinimal);
    }
  }

  /// Simpan sidik scan yang sangat yakin sebagai sampel otomatis, lalu
  /// muat ulang sampel supaya langsung terpakai di scan berikutnya.
  Future<void> _belajar(String idJamaah, Float32List sidik) async {
    try {
      final baru = await _db.belajarSampelWajah(
        idJamaah,
        sidik,
        versiModel: FaceEmbedder.versiModel,
      );
      if (!baru || !mounted) return;
      final sampel = await _db.semuaSampelWajah(
        versiModel: FaceEmbedder.versiModel,
      );
      if (mounted) _sampel = sampel;
    } catch (e) {
      debugPrint('Gagal menyimpan sampel otomatis: $e');
    }
  }

  Future<void> _cobaKeluar() async {
    if (_keluar) return;
    _kamera.tahan = true;
    final ok = await mintaPin(
      context,
      ref,
      judul: 'Keluar dari mode scan?',
      keterangan: 'Hanya pengurus yang boleh keluar.',
    );
    if (!mounted) return;
    if (!ok) {
      _aktifTerakhir = DateTime.now();
      _kamera.tahan = false;
      return;
    }
    _keluar = true;
    Navigator.of(context).pop(true); // true = lewat PIN
  }

  @override
  Widget build(BuildContext context) {
    final daftar = ref.watch(kehadiranProvider(widget.sesi.tanggal)).value;
    final hadir = daftar?.where((k) => k.hadir).length ?? 0;
    final total = daftar?.where((k) => !k.jamaah.deleted).length ?? 0;
    ref.listen(statusSinkronProvider, _saatSinkron);

    return PopScope(
      canPop: _keluar,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cobaKeluar();
      },
      child: _idle
          ? LayarIdleScan(
              tanggal: formatTanggalTeks(widget.sesi.tanggal),
              hadir: hadir,
              total: total,
              onTap: _bangunkan,
            )
          : KameraWajahView(
              controller: _kamera,
              status: _status,
              progres: _hasil == null ? 0 : 1,
              atas: ArahanAtas(
                judul: 'Absensi · ${formatTanggalTeks(widget.sesi.tanggal)}',
                arahan: _memuat ? 'Menyiapkan…' : _arahan,
                subjudul: '$hadir dari $total hadir',
                kanan: const IkonSinkronScan(),
              ),
              bawah: _hasil == null
                  ? const SizedBox(height: 48)
                  : _KartuHasil(_hasil!),
            ),
    );
  }
}

class _KartuHasil extends StatelessWidget {
  const _KartuHasil(this.hasil);
  final _Hasil hasil;

  @override
  Widget build(BuildContext context) {
    final (ikon, warna) = switch (hasil.jenis) {
      _JenisHasil.hadir => (
        Icons.check_circle,
        warnaBingkai(StatusBingkai.berhasil),
      ),
      _JenisHasil.sudah => (Icons.info, const Color(0xFF60A5FA)),
      _JenisHasil.ragu => (Icons.help, warnaBingkai(StatusBingkai.sesuaikan)),
      _JenisHasil.tidakDikenal => (
        Icons.cancel,
        warnaBingkai(StatusBingkai.gagal),
      ),
    };
    final teks = Theme.of(context).textTheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: warna, width: 3),
        ),
        child: Row(
          children: [
            Icon(ikon, color: warna, size: 64),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasil.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: teks.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(hasil.sub, style: teks.titleMedium),
                  if (hasil.rincian != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      hasil.rincian!,
                      style: teks.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Layar saat kamera istirahat: jam, jumlah hadir, dan tombol besar.
/// Seluruh layar bisa diketuk.
@visibleForTesting
class LayarIdleScan extends StatefulWidget {
  const LayarIdleScan({
    super.key,
    required this.tanggal,
    required this.hadir,
    required this.total,
    required this.onTap,
  });

  final String tanggal;
  final int hadir;
  final int total;
  final VoidCallback onTap;

  @override
  State<LayarIdleScan> createState() => _LayarIdleScanState();
}

class _LayarIdleScanState extends State<LayarIdleScan>
    with SingleTickerProviderStateMixin {
  /// Layar ini bisa tampil berjam-jam selama pengajian, jadi tidak boleh
  /// menggambar ulang terus: tombol berdenyut sebentar tiap [_jedaDenyut]
  /// detik dan jam digambar ulang hanya saat menitnya berganti.
  static const _jedaDenyut = 8;
  late final _denyut = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final Timer _detik;
  DateTime _sekarang = DateTime.now();

  @override
  void initState() {
    super.initState();
    _detik = Timer.periodic(const Duration(seconds: 1), (t) {
      final kini = DateTime.now();
      if (kini.minute != _sekarang.minute || kini.hour != _sekarang.hour) {
        setState(() => _sekarang = kini);
      }
      if (t.tick % _jedaDenyut == 0) {
        _denyut.forward(from: 0).then((_) {
          if (mounted) _denyut.reverse();
        });
      }
    });
  }

  @override
  void dispose() {
    _detik.cancel();
    _denyut.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    const putih = Colors.white;
    return Scaffold(
      backgroundColor: const Color(0xFF0B1F17),
      // Keyboard PIN (dialog keluar) tidak boleh menyempitkan layar ini.
      resizeToAvoidBottomInset: false,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 24),
                Text(
                  formatJam(_sekarang),
                  style: teks.displayLarge?.copyWith(
                    color: putih,
                    fontWeight: FontWeight.w300,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  widget.tanggal,
                  style: teks.titleMedium?.copyWith(
                    color: putih.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: putih.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${widget.hadir} dari ${widget.total} hadir',
                    style: teks.titleSmall?.copyWith(color: putih),
                  ),
                ),
                const SizedBox(height: 12),
                const BarisSinkronGelap(),
                const Spacer(),
                RepaintBoundary(
                  child: ScaleTransition(
                    scale: Tween(begin: 1.0, end: 1.04).animate(
                      CurvedAnimation(parent: _denyut, curve: Curves.easeInOut),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: widget.onTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: w.primaryContainer,
                          foregroundColor: w.onPrimaryContainer,
                          padding: const EdgeInsets.symmetric(vertical: 36),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(32),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.face_retouching_natural, size: 72),
                            const SizedBox(height: 12),
                            Text(
                              'Klik Untuk Absensi',
                              style: teks.headlineSmall?.copyWith(
                                color: w.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Kamera istirahat supaya hemat baterai',
                  style: teks.bodySmall?.copyWith(
                    color: putih.withValues(alpha: 0.5),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
