import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/face/cahaya.dart';
import '../../core/face/face_detector.dart';
import '../../core/face/face_matcher.dart';
import '../../core/face/face_scan_controller.dart';
import '../../core/face/liveness.dart';
import '../../core/face/widgets/kamera_wajah_view.dart';
import 'data_uji.dart';

/// Scan wajah lalu cocokkan dengan sampel uji. Scan berjalan otomatis
/// begitu wajah pas di bingkai (dan sudah berkedip, kalau diwajibkan).
class CocokkanWajahPage extends ConsumerStatefulWidget {
  const CocokkanWajahPage({super.key});

  @override
  ConsumerState<CocokkanWajahPage> createState() => _CocokkanWajahPageState();
}

class _CocokkanWajahPageState extends ConsumerState<CocokkanWajahPage> {
  late final FaceScanController _kamera;
  final _kedip = DetektorKedip();
  late bool _sudahKedip;
  int _stabil = 0;

  String _arahan = 'Posisikan wajah di dalam bingkai';
  StatusBingkai _status = StatusBingkai.mencari;

  Float32List? _sidik;
  Uint8List? _pratinjau;
  int? _durasiMs;
  NilaiCahaya? _cahaya;

  @override
  void initState() {
    super.initState();
    _sudahKedip = !ref.read(pengaturanUjiProvider).wajibKedip;
    _kamera = FaceScanController(saatFrame: _saatFrame, saatSidik: _saatSidik)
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
    if (!info.layak) {
      _stabil = 0;
      _ubah(
        pesanMasalah(info.masalah!),
        info.masalah == MasalahWajah.tidakAda
            ? StatusBingkai.mencari
            : StatusBingkai.sesuaikan,
      );
      return false;
    }
    if (!_sudahKedip) {
      final t = _kedip.proses(info.mataKiri, info.mataKanan);
      if (t == TahapKedip.gagal) _kedip.reset();
      if (!_kedip.lulus) {
        _ubah('Kedipkan mata perlahan', StatusBingkai.pas);
        return false;
      }
      _sudahKedip = true;
    }
    if (info.yaw.abs() > 12 || !info.mataTerbuka) {
      _stabil = 0;
      _ubah(
        info.mataTerbuka ? 'Lihat lurus ke kamera' : 'Buka mata',
        StatusBingkai.sesuaikan,
      );
      return false;
    }
    _stabil++;
    _ubah('Tahan…', StatusBingkai.pas);
    if (_stabil < 2) return false;
    _stabil = 0;
    _cahaya = info.cahaya;
    return true;
  }

  void _saatSidik(SidikWajah sidik) {
    if (!mounted) return;
    setState(() {
      _sidik = sidik.embedding;
      _pratinjau = sidik.pratinjauJpg;
      _durasiMs = sidik.durasiMs;
    });
    final hasil = _cocokkan();
    final berhasil = hasil.status == StatusCocok.hadir;
    berhasil ? HapticFeedback.mediumImpact() : HapticFeedback.heavyImpact();
    _ubah(switch (hasil.status) {
      StatusCocok.hadir => 'Wajah dikenali',
      StatusCocok.ragu => 'Kurang yakin',
      StatusCocok.tidakDikenali => 'Wajah tidak dikenali',
    }, berhasil ? StatusBingkai.berhasil : StatusBingkai.gagal);
  }

  /// Dihitung ulang setiap build, supaya perubahan pengaturan langsung terlihat.
  HasilCocok _cocokkan() {
    final atur = ref.read(pengaturanUjiProvider);
    return FaceMatcher(
      ambang: atur.ambang,
      selisihMinimal: atur.selisih,
    ).cocokkan(_sidik!, ref.read(sampelUjiProvider).untukMatcher);
  }

  void _scanLagi() {
    _kedip.reset();
    _sudahKedip = !ref.read(pengaturanUjiProvider).wajibKedip;
    setState(() {
      _sidik = null;
      _pratinjau = null;
      _arahan = 'Posisikan wajah di dalam bingkai';
      _status = StatusBingkai.mencari;
    });
    _kamera.lanjut();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(pengaturanUjiProvider);
    return KameraWajahView(
      controller: _kamera,
      status: _status,
      progres: _sidik == null ? 0 : 1,
      atas: ArahanAtas(
        judul: 'Cocokkan wajah',
        arahan: _arahan,
        subjudul: _sidik == null ? 'Scan berjalan otomatis' : null,
      ),
      bawah: _sidik == null ? const SizedBox(height: 32) : _kartuHasil(),
    );
  }

  Widget _kartuHasil() {
    final hasil = _cocokkan();
    final atur = ref.watch(pengaturanUjiProvider);
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;

    final (ikon, judul, sub, aksen) = switch (hasil.status) {
      StatusCocok.hadir => (
        Icons.check_circle,
        hasil.terbaik!.idJamaah,
        'Kemiripan ${hasil.terbaik!.skor.toStringAsFixed(2)}',
        warnaBingkai(StatusBingkai.berhasil),
      ),
      StatusCocok.ragu => (
        Icons.help,
        'Kurang yakin',
        'Mirip ${hasil.terbaik!.idJamaah} dan ${hasil.kedua!.idJamaah}. Scan ulang.',
        warnaBingkai(StatusBingkai.sesuaikan),
      ),
      StatusCocok.tidakDikenali => (
        Icons.cancel,
        'Tidak dikenali',
        hasil.terbaik == null
            ? 'Belum ada wajah terdaftar'
            : 'Skor tertinggi ${hasil.terbaik!.skor.toStringAsFixed(2)} '
                  '< ambang ${atur.ambang.toStringAsFixed(2)}',
        warnaBingkai(StatusBingkai.gagal),
      ),
    };

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: warna.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(ikon, color: aksen, size: 48),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: teks.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(sub, style: teks.bodyMedium),
                  ],
                ),
              ),
              if (atur.tampilkanDetail && _pratinjau != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(_pratinjau!, width: 56, height: 56),
                ),
            ],
          ),
          if (atur.tampilkanDetail && hasil.peringkat.isNotEmpty) ...[
            const Divider(height: 24),
            for (final s in hasil.peringkat.take(3))
              _BarisSkor(nama: s.idJamaah, skor: s.skor, ambang: atur.ambang),
            const SizedBox(height: 4),
            Text(
              [
                if (hasil.kedua != null)
                  'Selisih ${(hasil.terbaik!.skor - hasil.kedua!.skor).toStringAsFixed(3)}',
                if (_durasiMs != null) 'Proses $_durasiMs ms',
              ].join(' · '),
              style: teks.bodySmall,
            ),
            if (_cahaya != null)
              Text(
                'Cahaya: $_cahaya'
                '${_cahaya!.masalah == null ? '' : ' · ${pesanCahaya(_cahaya!.masalah!)}'}',
                style: teks.bodySmall,
              ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _scanLagi,
            icon: const Icon(Icons.refresh),
            label: const Text('Scan berikutnya'),
          ),
        ],
      ),
    );
  }
}

class _BarisSkor extends StatelessWidget {
  const _BarisSkor({
    required this.nama,
    required this.skor,
    required this.ambang,
  });
  final String nama;
  final double skor;
  final double ambang;

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(nama, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: skor.clamp(0, 1),
                minHeight: 8,
                color: skor >= ambang ? warna.primary : warna.outline,
                backgroundColor: warna.surfaceContainerHighest,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            skor.toStringAsFixed(3),
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
