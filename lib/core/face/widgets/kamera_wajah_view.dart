import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../face_detector.dart';
import '../face_scan_controller.dart';

/// Status bingkai oval: menentukan warnanya.
enum StatusBingkai { mencari, sesuaikan, pas, berhasil, gagal }

Color warnaBingkai(StatusBingkai s) => switch (s) {
  StatusBingkai.mencari => Colors.white70,
  StatusBingkai.sesuaikan => const Color(0xFFFFC94D),
  StatusBingkai.pas => const Color(0xFF4ADE80),
  StatusBingkai.berhasil => const Color(0xFF22C55E),
  StatusBingkai.gagal => const Color(0xFFF87171),
};

/// Kamera depan layar penuh + bingkai oval + area atas & bawah untuk arahan.
class KameraWajahView extends StatelessWidget {
  const KameraWajahView({
    super.key,
    required this.controller,
    required this.status,
    required this.atas,
    required this.bawah,
    this.progres = 0,
  });

  final FaceScanController controller;
  final StatusBingkai status;

  /// 0–1, digambar sebagai cincin di sekeliling oval.
  final double progres;
  final Widget atas;
  final Widget bawah;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final k = controller.kamera;
            return Stack(
              fit: StackFit.expand,
              children: [
                if (k != null && k.value.isInitialized) _Pratinjau(k),
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: warnaBingkai(status)),
                  duration: const Duration(milliseconds: 250),
                  builder: (_, warna, _) => TweenAnimationBuilder<double>(
                    tween: Tween(end: progres),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    builder: (_, p, _) => CustomPaint(
                      painter: _LapisanOval(warna: warna!, progres: p),
                    ),
                  ),
                ),
                if (controller.galat != null)
                  _PesanGalat(controller.galat!)
                else if (!controller.siap)
                  const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                SafeArea(
                  child: Column(children: [atas, const Spacer(), bawah]),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Pratinjau kamera memenuhi layar tanpa gepeng (dipotong rapi di sisi).
class _Pratinjau extends StatelessWidget {
  const _Pratinjau(this.kamera);
  final CameraController kamera;

  @override
  Widget build(BuildContext context) {
    final ukuran = kamera.value.previewSize;
    if (ukuran == null) return const SizedBox.shrink();
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          // previewSize selalu lanskap; aplikasi dikunci potret.
          width: ukuran.height,
          height: ukuran.width,
          child: CameraPreview(kamera),
        ),
      ),
    );
  }
}

Rect kotakOval(Size layar) {
  final w = layar.width * BingkaiWajah.lebarLayar;
  return Rect.fromCenter(
    center: Offset(layar.width / 2, layar.height * BingkaiWajah.pusatY),
    width: w,
    height: w * BingkaiWajah.rasioTinggi,
  );
}

class _LapisanOval extends CustomPainter {
  _LapisanOval({required this.warna, required this.progres});
  final Color warna;
  final double progres;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = kotakOval(size);
    final gelap = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(oval);
    canvas.drawPath(
      gelap,
      Paint()..color = Colors.black.withValues(alpha: 0.62),
    );

    canvas.drawOval(
      oval,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = warna,
    );

    final cincin = oval.inflate(10);
    canvas.drawOval(
      cincin,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Colors.white.withValues(alpha: 0.15),
    );
    if (progres > 0) {
      canvas.drawArc(
        cincin,
        -math.pi / 2,
        2 * math.pi * progres.clamp(0, 1),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF22C55E),
      );
    }
  }

  @override
  bool shouldRepaint(_LapisanOval lama) =>
      lama.warna != warna || lama.progres != progres;
}

class _PesanGalat extends StatelessWidget {
  const _PesanGalat(this.pesan);
  final String pesan;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 40),
          const SizedBox(height: 12),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    ),
  );
}

/// Baris atas: tombol tutup + judul + arahan besar.
class ArahanAtas extends StatelessWidget {
  const ArahanAtas({
    super.key,
    required this.judul,
    required this.arahan,
    this.subjudul,
    this.kanan,
  });

  final String judul;
  final String arahan;
  final String? subjudul;

  /// Di kanan judul, selebar 48 (mis. penanda online/offline).
  final Widget? kanan;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close, color: Colors.white),
                tooltip: 'Tutup',
              ),
              Expanded(
                child: Text(
                  judul,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: teks.titleMedium?.copyWith(color: Colors.white),
                ),
              ),
              SizedBox(width: 48, child: kanan),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              arahan,
              key: ValueKey(arahan),
              textAlign: TextAlign.center,
              style: teks.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (subjudul != null) ...[
            const SizedBox(height: 6),
            Text(
              subjudul!,
              textAlign: TextAlign.center,
              style: teks.bodyMedium?.copyWith(color: Colors.white70),
            ),
          ],
        ],
      ),
    );
  }
}
