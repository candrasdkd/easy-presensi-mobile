import 'package:flutter/material.dart';

import '../../core/db/app_database.dart';
import '../../core/format.dart';
import '../../core/sinkron/layanan_sinkron.dart';
import 'galat_sinkron.dart';

enum JenisKirim { terkirim, menunggu, berjalan, offline, gagal, kosong }

/// Jawaban untuk satu pertanyaan pengurus: "data di HP ini sudah masuk server
/// belum, dan saya harus apa?". Dipakai beranda dan halaman Kirim data supaya
/// keduanya selalu mengatakan hal yang sama.
///
/// Istilah yang dipakai hanya dua: **kirim** (HP → server, ditekan sendiri)
/// dan **ambil** (server → HP, otomatis). Unduhan otomatis yang sedang jalan
/// atau gagal tidak pernah menutupi kabar bahwa masih ada data yang belum
/// dikirim.
class KeadaanKirim {
  const KeadaanKirim(
    this.jenis,
    this.judul,
    this.keterangan, {
    this.tombol,
    this.utama = false,
  });

  final JenisKirim jenis;
  final String judul;
  final String keterangan;

  /// Teks tombol; null = tidak ada yang perlu ditekan.
  final String? tombol;

  /// Tombolnya hal utama yang harus dilakukan, bukan sekadar pilihan.
  final bool utama;

  static KeadaanKirim dari(
    StatusSinkron s, {
    required BelumTerkirim belum,
    DateTime? terakhir,
    DateTime? sekarang,
  }) {
    final n = belum.total;
    final mengambil = s.berjalan && !s.kirim;
    final kapan = s.selesai ?? terakhir;

    if (s.berjalan && s.kirim) {
      final kabar = s.kabar ?? 'Menghubungi server…';
      // Semua sudah masuk server (atau memang tidak ada yang dikirim) tapi
      // langkah terakhirnya belum selesai.
      if (n == 0 && kabar.startsWith('Mengirim')) {
        return const KeadaanKirim(
          JenisKirim.berjalan,
          'Hampir selesai',
          'Memeriksa sekali lagi…',
        );
      }
      return KeadaanKirim(
        JenisKirim.berjalan,
        n == 0 ? 'Sedang mengambil data' : 'Sedang mengirim data',
        kabar,
      );
    }
    // Saat mengambil ulang, galat lama tetap berlaku sampai ada hasil baru,
    // supaya tampilan tidak berganti-ganti tiap percobaan otomatis.
    final galat = s.galat;
    final galatKirim = s.galatKirim;
    if (!s.online || (galat != null && galatJaringan(galat))) {
      return n > 0
          ? KeadaanKirim(
              JenisKirim.offline,
              '$n data menunggu internet',
              'Aman tersimpan di HP ini. Kirim nanti saat ada internet.',
              tombol: 'Coba kirim',
            )
          : const KeadaanKirim(
              JenisKirim.offline,
              'Tidak ada internet',
              'Absen tetap bisa dipakai dan tersimpan di HP ini.',
              tombol: 'Coba lagi',
            );
    }
    // Pengiriman yang putus karena internet boleh langsung dicoba lagi, jadi
    // kembali ke "belum dikirim" begitu internet jalan.
    final masalah = n == 0
        ? galat
        : galatKirim != null && !galatJaringan(galatKirim)
        ? galatKirim
        : null;
    if (masalah != null) {
      return KeadaanKirim(
        JenisKirim.gagal,
        n > 0 ? 'Gagal mengirim data' : 'Gagal mengambil data',
        '${pesanGalatSinkron(masalah)} Data di HP ini tetap aman.',
        tombol: 'Coba lagi',
        utama: true,
      );
    }
    if (n > 0) {
      return KeadaanKirim(
        JenisKirim.menunggu,
        '$n data belum dikirim',
        'Baru tersimpan di HP ini. Tekan Kirim supaya masuk ke server dan '
            'terlihat di HP lain.',
        tombol: 'Kirim sekarang',
        utama: true,
      );
    }
    if (kapan == null) {
      return mengambil
          ? KeadaanKirim(
              JenisKirim.berjalan,
              'Sedang mengambil data',
              s.kabar ?? 'Menghubungi server…',
            )
          : const KeadaanKirim(
              JenisKirim.kosong,
              'Belum ada data dari server',
              'Ambil dulu data jamaah dan wajah yang sudah ada di server.',
              tombol: 'Ambil data',
              utama: true,
            );
    }
    return KeadaanKirim(
      JenisKirim.terkirim,
      'Semua data sudah terkirim',
      mengambil
          ? 'Mengambil data terbaru…'
          : 'Data terbaru diambil ${formatRelatif(kapan, sekarang: sekarang)}.',
      tombol: mengambil ? null : 'Ambil data terbaru',
    );
  }

  IconData get ikon => switch (jenis) {
    JenisKirim.terkirim => Icons.cloud_done_rounded,
    JenisKirim.menunggu => Icons.cloud_upload_rounded,
    JenisKirim.berjalan => Icons.sync_rounded,
    JenisKirim.offline => Icons.cloud_off_rounded,
    JenisKirim.gagal => Icons.error_outline_rounded,
    JenisKirim.kosong => Icons.cloud_download_rounded,
  };

  Color get warna => switch (jenis) {
    JenisKirim.terkirim => const Color(0xFF047857),
    JenisKirim.menunggu => const Color(0xFFB45309),
    JenisKirim.berjalan || JenisKirim.kosong => const Color(0xFF1D4ED8),
    JenisKirim.offline => const Color(0xFF57534E),
    JenisKirim.gagal => const Color(0xFFB91C1C),
  };
}
