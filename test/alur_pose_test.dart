import 'dart:ui';

import 'package:absensi_pengajian/core/face/alur_pose.dart';
import 'package:absensi_pengajian/core/face/face_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PenilaianPose tahan(AlurPose a, double yaw, {int kali = 3}) {
    late PenilaianPose p;
    for (var i = 0; i < kali; i++) {
      p = a.nilai(yaw, mataTerbuka: true);
    }
    return p;
  }

  test('lurus diambil setelah ditahan 3 frame', () {
    final a = AlurPose();
    expect(a.nilai(2, mataTerbuka: true).ambil, isFalse);
    expect(a.nilai(-3, mataTerbuka: true).ambil, isFalse);
    expect(a.nilai(1, mataTerbuka: true).ambil, isTrue);
  });

  test('gerakan di tengah jalan mengulang hitungan stabil', () {
    final a = AlurPose();
    a.nilai(0, mataTerbuka: true);
    a.nilai(0, mataTerbuka: true);
    expect(a.nilai(20, mataTerbuka: true).cocok, isFalse);
    expect(a.nilai(0, mataTerbuka: true).ambil, isFalse);
  });

  test('mata tertutup tidak diambil', () {
    final a = AlurPose(frameStabil: 1);
    final p = a.nilai(0, mataTerbuka: false);
    expect(p.ambil, isFalse);
    expect(p.arahan, 'Buka mata');
  });

  test('alur lengkap: lurus → kiri → kanan harus sisi berlawanan', () {
    final a = AlurPose();
    expect(tahan(a, 0).ambil, isTrue);
    a.maju();
    expect(a.poseSekarang, Pose.kiri);
    expect(a.sudutMaksimalY, greaterThan(40));

    expect(tahan(a, 5).ambil, isFalse, reason: 'belum cukup menoleh');
    expect(tahan(a, -25).ambil, isTrue, reason: 'sisi mana pun boleh');
    a.maju();

    expect(tahan(a, -25).ambil, isFalse, reason: 'sisi yang sama ditolak');
    expect(a.nilai(-25, mataTerbuka: true).arahan, Pose.kanan.arahan);
    expect(tahan(a, 22).ambil, isTrue);
    a.maju();
    expect(a.selesai, isFalse);
    expect(a.poseSekarang, Pose.atas);
    expect(a.progres, closeTo(3 / 5, 1e-9));
    a.maju();
    a.maju();

    expect(a.selesai, isTrue);
    expect(a.progres, 1);
  });

  PenilaianPose tahanP(AlurPose a, double pitch, {double yaw = 0}) {
    late PenilaianPose p;
    for (var i = 0; i < 3; i++) {
      p = a.nilai(yaw, pitch: pitch, mataTerbuka: true);
    }
    return p;
  }

  test('lurus menolak kepala mendongak', () {
    final a = AlurPose(frameStabil: 1);
    final p = a.nilai(0, pitch: 18, mataTerbuka: true);
    expect(p.cocok, isFalse);
    expect(p.arahan, contains('Tegakkan'));
  });

  test('atas lalu bawah harus arah berlawanan, tanpa menoleh', () {
    final a = AlurPose()
      ..maju()
      ..maju()
      ..maju();
    expect(a.poseSekarang, Pose.atas);
    expect(tahanP(a, 5).ambil, isFalse, reason: 'belum cukup mendongak');
    expect(tahanP(a, 15, yaw: 25).ambil, isFalse, reason: 'sambil menoleh');
    expect(tahanP(a, 15, yaw: 25).arahan, contains('jangan menoleh'));
    expect(tahanP(a, 40).arahan, contains('jangan terlalu jauh'));
    expect(tahanP(a, 15).ambil, isTrue);
    a.maju();

    expect(a.poseSekarang, Pose.bawah);
    expect(tahanP(a, 15).ambil, isFalse, reason: 'arah sama ditolak');
    expect(tahanP(a, -14).ambil, isTrue);
    a.maju();
    expect(a.selesai, isTrue);
  });

  test('menoleh terlalu jauh diberi arahan', () {
    final a = AlurPose()..maju();
    final p = a.nilai(60, mataTerbuka: true);
    expect(p.cocok, isFalse);
    expect(p.arahan, contains('jangan terlalu jauh'));
  });

  group('cekPosisi', () {
    const gambar = Size(480, 640);
    Rect kotak(double cx, double cyPecahan, double lebar) => Rect.fromCenter(
      center: Offset(cx, gambar.height * cyPecahan),
      width: lebar,
      height: lebar * 1.2,
    );

    test('wajah di tengah dengan ukuran pas', () {
      expect(cekPosisi(kotak(240, BingkaiWajah.pusatY, 200), gambar), isNull);
    });
    test('terlalu kecil = terlalu jauh', () {
      expect(cekPosisi(kotak(240, 0.45, 80), gambar), MasalahWajah.terlaluJauh);
    });
    test('terlalu besar = terlalu dekat', () {
      expect(
        cekPosisi(kotak(240, 0.45, 360), gambar),
        MasalahWajah.terlaluDekat,
      );
    });
    test('bergeser ke samping atau bawah = tidak di tengah', () {
      expect(
        cekPosisi(kotak(360, 0.45, 200), gambar),
        MasalahWajah.tidakDiTengah,
      );
      expect(
        cekPosisi(kotak(240, 0.7, 200), gambar),
        MasalahWajah.tidakDiTengah,
      );
    });
  });
}
