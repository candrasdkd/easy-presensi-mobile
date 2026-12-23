import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/face/alur_pose.dart';
import '../../core/face/cahaya.dart';
import '../../core/face/face_detector.dart';
import '../../core/face/face_scan_controller.dart';
import '../../core/face/liveness.dart';
import '../../core/face/widgets/kamera_wajah_view.dart';
import 'baris_pratinjau.dart';

/// Pendaftaran wajah terarah: (kedip) → lurus → toleh kiri → toleh kanan
/// → dongak → tunduk.
/// Setiap langkah diambil otomatis saat pose pas dan ditahan sebentar.
///
/// Tidak menyimpan apa pun: halaman ini `pop` dengan `List<SidikWajah>`
/// (null kalau dibatalkan). Pemanggil yang memutuskan disimpan ke mana.
class DaftarWajahPage extends StatefulWidget {
  const DaftarWajahPage({
    super.key,
    required this.nama,
    this.wajibKedip = true,
    this.judul = 'Daftarkan wajah',
  });

  final String nama;
  final bool wajibKedip;
  final String judul;

  @override
  State<DaftarWajahPage> createState() => _DaftarWajahPageState();
}

class _DaftarWajahPageState extends State<DaftarWajahPage> {
  late final FaceScanController _kamera;
  final _alur = AlurPose();
  final _kedip = DetektorKedip();
  final _cahaya = PenjagaCahaya();
  late bool _sudahKedip;

  final _hasil = <SidikWajah>[];
  String _arahan = 'Posisikan wajah di dalam bingkai';
  StatusBingkai _status = StatusBingkai.mencari;

  @override
  void initState() {
    super.initState();
    _sudahKedip = !widget.wajibKedip;
    _kamera = FaceScanController(saatFrame: _saatFrame, saatSidik: _saatSidik)
      ..sudutMaksimalY = _alur.sudutMaksimalY
      ..mulai();
  }

  @override
  void dispose() {
    _kamera.dispose();
    super.dispose();
  }

  void _ubah(String arahan, StatusBingkai status) {
    if (!mounted || (arahan == _arahan && status == _status)) return;
    setState(() {
      _arahan = arahan;
      _status = status;
    });
  }

  bool _saatFrame(InfoWajah info) {
    if (_alur.selesai) return false;

    if (!info.layak) {
      _alur.ulangiStabil();
      if (info.masalah == MasalahWajah.tidakAda) _cahaya.periksa(null);
      _ubah(
        pesanMasalah(info.masalah!),
        info.masalah == MasalahWajah.tidakAda
            ? StatusBingkai.mencari
            : StatusBingkai.sesuaikan,
      );
      return false;
    }

    // Semua pose diambil di tempat yang sama, jadi cukup dicek di pose
    // pertama; saat menoleh, bayangan di satu sisi wajah itu wajar.
    if (_alur.langkah == 0) {
      final cahaya = _cahaya.periksa(info.cahaya?.masalah);
      if (cahaya != null) {
        _alur.ulangiStabil();
        _ubah(pesanCahaya(cahaya), StatusBingkai.sesuaikan);
        return false;
      }
    }

    if (!_sudahKedip) {
      final t = _kedip.proses(info.mataKiri, info.mataKanan);
      if (t == TahapKedip.gagal) _kedip.reset();
      if (!_kedip.lulus) {
        _ubah('Kedipkan mata perlahan', StatusBingkai.pas);
        return false;
      }
      _sudahKedip = true;
      HapticFeedback.selectionClick();
    }

    final p = _alur.nilai(
      info.yaw,
      pitch: info.pitch,
      mataTerbuka: info.mataTerbuka,
    );
    _ubah(p.arahan, p.cocok ? StatusBingkai.pas : StatusBingkai.sesuaikan);
    return p.ambil;
  }

  void _saatSidik(SidikWajah sidik) {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    _hasil.add(sidik);
    _alur.maju();

    if (_alur.selesai) {
      setState(() {
        _arahan = 'Wajah berhasil didaftarkan';
        _status = StatusBingkai.berhasil;
      });
      return;
    }

    _kamera.sudutMaksimalY = _alur.sudutMaksimalY;
    setState(() {
      _arahan = 'Bagus!';
      _status = StatusBingkai.berhasil;
    });
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        _arahan = _alur.poseSekarang!.arahan;
        _status = StatusBingkai.sesuaikan;
      });
      _kamera.lanjut();
    });
  }

  void _ulangi() {
    _alur.ulang();
    _kedip.reset();
    _cahaya.reset();
    _hasil.clear();
    _sudahKedip = !widget.wajibKedip;
    _kamera.sudutMaksimalY = _alur.sudutMaksimalY;
    setState(() {
      _arahan = 'Posisikan wajah di dalam bingkai';
      _status = StatusBingkai.mencari;
    });
    _kamera.lanjut();
  }

  @override
  Widget build(BuildContext context) {
    final selesai = _alur.selesai;
    return KameraWajahView(
      controller: _kamera,
      status: _status,
      progres: _alur.progres,
      atas: ArahanAtas(
        judul: widget.judul,
        arahan: _arahan,
        subjudul: selesai
            ? widget.nama
            : '${widget.nama} · langkah ${_alur.langkah + 1} dari ${_alur.urutan.length}',
      ),
      bawah: selesai ? _panelSelesai() : _langkahLangkah(),
    );
  }

  Widget _langkahLangkah() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var i = 0; i < _alur.urutan.length; i++)
            _ChipLangkah(
              pose: _alur.urutan[i],
              selesai: i < _alur.langkah,
              aktif: i == _alur.langkah,
            ),
        ],
      ),
    );
  }

  Widget _panelSelesai() {
    final teks = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BarisPratinjau([for (final s in _hasil) s.pratinjauJpg]),
          const SizedBox(height: 16),
          Text(
            '${_hasil.length} sampel wajah tersimpan',
            style: teks.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Pastikan semua foto di atas tegak dan wajah terlihat utuh.',
            textAlign: TextAlign.center,
            style: teks.bodySmall,
          ),
          if (_cahaya.dilewati != null) ...[
            const SizedBox(height: 12),
            Text(
              'Cahayanya kurang baik, jadi wajah ini bisa sulit dikenali '
              'nanti. Kalau bisa, tekan Ulangi di tempat yang lebih terang '
              'dengan wajah menghadap cahaya.',
              textAlign: TextAlign.center,
              style: teks.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _ulangi,
                  child: const Text('Ulangi'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pop(List<SidikWajah>.of(_hasil)),
                  child: const Text('Selesai'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChipLangkah extends StatelessWidget {
  const _ChipLangkah({
    required this.pose,
    required this.selesai,
    required this.aktif,
  });

  final Pose pose;
  final bool selesai;
  final bool aktif;

  @override
  Widget build(BuildContext context) {
    final ikon = selesai
        ? Icons.check
        : switch (pose) {
            Pose.lurus => Icons.face,
            Pose.kiri => Icons.arrow_back,
            Pose.kanan => Icons.arrow_forward,
            Pose.atas => Icons.arrow_upward,
            Pose.bawah => Icons.arrow_downward,
          };
    final warna = selesai
        ? warnaBingkai(StatusBingkai.berhasil)
        : aktif
        ? Colors.white
        : Colors.white38;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: aktif || selesai ? 1 : 0.6,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selesai ? warna : Colors.transparent,
              border: Border.all(color: warna, width: aktif ? 3 : 2),
            ),
            child: Icon(ikon, color: selesai ? Colors.black : warna),
          ),
          const SizedBox(height: 6),
          Text(
            pose.label,
            style: TextStyle(
              color: warna,
              fontWeight: aktif ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
