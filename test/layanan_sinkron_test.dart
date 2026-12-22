import 'dart:async';

import 'package:absensi_pengajian/core/sinkron/layanan_sinkron.dart';
import 'package:absensi_pengajian/core/sinkron/sinkron.dart';
import 'package:absensi_pengajian/features/sinkron/penanda_sinkron.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Layanan dengan server, jaringan, dan antrean data tiruan.
class _Uji {
  _Uji(FakeAsync f) {
    final jam = f.getClock(DateTime(2026, 12, 22, 19));
    layanan = LayananSinkron(
      jalankan: (kabar) async {
        jalan++;
        kabar('Mengunduh…');
        final t = tahan;
        if (t != null) return t.future;
        final g = gagal;
        if (g != null) throw g;
        return HasilSinkron(diterima: {}, terkirim: {}, catatan: catatan);
      },
      boleh: () async => boleh,
      jaringan: jaringan.stream,
      belumTerkirim: belum.stream,
      jam: jam.now,
    );
  }

  late final LayananSinkron layanan;
  final jaringan = StreamController<bool>();
  final belum = StreamController<int>();
  int jalan = 0;
  bool boleh = true;
  Object? gagal;
  Completer<HasilSinkron>? tahan;
  List<String> catatan = const [];

  /// Mulai dengan jaringan menyala dan [n] data belum terkirim.
  void mulaiOnline(FakeAsync f, {int n = 0}) {
    layanan.mulai();
    jaringan.add(true);
    belum.add(n);
    f.elapse(Duration.zero);
  }
}

void main() {
  test('sinkron saat dibuka kalau ada jaringan, dan saat jaringan menyala', () {
    fakeAsync((f) {
      final u = _Uji(f);
      u.layanan.mulai();
      u.jaringan.add(false);
      f.elapse(const Duration(minutes: 10));
      expect(u.jalan, 0);
      expect(u.layanan.status.online, isFalse);

      u.jaringan.add(true);
      f.elapse(const Duration(seconds: 3));
      expect(u.jalan, 1);
      expect(u.layanan.status.online, isTrue);
      expect(u.layanan.status.hasil, isNotNull);
      expect(u.layanan.status.berjalan, isFalse);
    });
  });

  test('data baru dikirim beberapa detik kemudian, lalu berkala', () {
    fakeAsync((f) {
      final u = _Uji(f)..mulaiOnline(f);
      expect(u.jalan, 1);

      u.belum.add(1); // absen baru
      f.elapse(const Duration(seconds: 3));
      u.belum.add(2); // absen berikutnya ikut, jadwal tidak mundur
      f.elapse(const Duration(seconds: 2));
      expect(u.jalan, 2);

      u.belum.add(0); // terkirim: tidak memicu apa-apa
      f.elapse(const Duration(minutes: 4, seconds: 59));
      expect(u.jalan, 2);
      f.elapse(const Duration(seconds: 1));
      expect(u.jalan, 3, reason: 'menarik data HP lain tiap 5 menit');
    });
  });

  test('tidak pernah ada dua sinkron bersamaan', () {
    fakeAsync((f) {
      final u = _Uji(f)..tahan = Completer();
      u.mulaiOnline(f);
      expect(u.layanan.status.berjalan, isTrue);
      expect(u.layanan.status.kabar, 'Mengunduh…');

      final a = u.layanan.sinkron();
      final b = u.layanan.sinkron();
      u.belum.add(1); // data baru selagi berjalan
      f.elapse(const Duration(minutes: 1));
      expect(u.jalan, 1);

      final h = HasilSinkron(diterima: {}, terkirim: {'absensi': 1});
      u.tahan!.complete(h);
      HasilSinkron? ha, hb;
      a.then((v) => ha = v);
      b.then((v) => hb = v);
      f.flushMicrotasks();
      expect((ha, hb), (h, h));

      u.tahan = null;
      f.elapse(const Duration(seconds: 5));
      expect(u.jalan, 2, reason: 'data yang masuk selagi sinkron menyusul');
    });
  });

  test('gagal: dicoba lagi makin jarang, langsung saat jaringan menyala', () {
    fakeAsync((f) {
      final u = _Uji(f)..gagal = Exception('timeout');
      u.mulaiOnline(f);
      expect(u.jalan, 1);
      expect(u.layanan.status.galat, isNotNull);

      u.belum.add(1); // tidak mempercepat percobaan berikutnya
      f.elapse(const Duration(seconds: 29));
      expect(u.jalan, 1);
      f.elapse(const Duration(seconds: 1));
      expect(u.jalan, 2);
      f.elapse(const Duration(minutes: 1));
      expect(u.jalan, 3);
      f.elapse(const Duration(minutes: 2));
      expect(u.jalan, 4);

      u.jaringan
        ..add(false)
        ..add(true);
      f.elapse(const Duration(seconds: 2));
      expect(u.jalan, 5);

      u.gagal = null;
      f.elapse(const Duration(seconds: 30));
      expect(u.jalan, 6);
      expect(u.layanan.status.galat, isNull);
    });
  });

  test('tidak otomatis kalau tidak boleh; tombol tetap jalan', () {
    fakeAsync((f) {
      final u = _Uji(f)..boleh = false;
      u.mulaiOnline(f);
      f.elapse(const Duration(minutes: 20));
      expect(u.jalan, 0);

      u.layanan.sinkron();
      f.flushMicrotasks();
      expect(u.jalan, 1);
    });
  });

  test('tidak ada sinkron di latar; kembali ke depan langsung sinkron', () {
    fakeAsync((f) {
      final u = _Uji(f)..mulaiOnline(f);
      u.layanan.keLatar();
      u.belum.add(3);
      f.elapse(const Duration(minutes: 30));
      expect(u.jalan, 1);

      u.layanan.kembali();
      f.elapse(Duration.zero);
      expect(u.jalan, 2);

      // Kembali lagi tak lama kemudian: tidak perlu sinkron ulang.
      u.layanan
        ..keLatar()
        ..kembali();
      f.elapse(const Duration(seconds: 30));
      expect(u.jalan, 2);
    });
  });

  test('berhenti (keluar akun): tidak ada sinkron otomatis lagi', () {
    fakeAsync((f) {
      final u = _Uji(f)..mulaiOnline(f);
      u.layanan.berhenti();
      u.belum.add(5);
      f.elapse(const Duration(hours: 1));
      expect(u.jalan, 1);
    });
  });

  test('catatan dari sinkron otomatis terkumpul sampai dibaca', () {
    fakeAsync((f) {
      final u = _Uji(f)..catatan = ['Siti digabung'];
      u.mulaiOnline(f);
      u.catatan = ['Kode A-1 dikosongkan'];
      f.elapse(const Duration(minutes: 5));
      expect(u.layanan.status.catatan, [
        'Siti digabung',
        'Kode A-1 dikosongkan',
      ]);

      u.layanan.bersihkanCatatan();
      expect(u.layanan.status.catatan, isEmpty);
      expect(u.layanan.status.hasil, isNotNull);
    });
  });

  group('penanda', () {
    final jam = DateTime(2026, 12, 22, 19);
    Penanda p(StatusSinkron s, {int belum = 0}) =>
        Penanda.dari(s, belum: belum, sekarang: jam);

    test('offline: data menunggu internet', () {
      final x = p(const StatusSinkron(online: false), belum: 3);
      expect(x.jenis, JenisPenanda.offline);
      expect(x.keterangan, '3 data dikirim otomatis saat ada internet');
    });

    test('Wi-Fi nyala tapi internet mati dianggap offline', () {
      final x = p(
        const StatusSinkron(galat: 'ClientException: Failed host lookup'),
      );
      expect(x.jenis, JenisPenanda.tanpaInternet);
      expect(x.labelPendek, 'Offline');
    });

    test('server menolak: gagal', () {
      expect(
        p(const StatusSinkron(galat: 'PostgrestException(42501)')).jenis,
        JenisPenanda.gagal,
      );
    });

    test('menyinkron mengalahkan galat lama', () {
      final x = p(
        const StatusSinkron(berjalan: true, kabar: 'Mengunduh jamaah…'),
      );
      expect(
        (x.jenis, x.keterangan),
        (JenisPenanda.menyinkron, 'Mengunduh jamaah…'),
      );
    });

    test('online: kapan terakhir tersinkron', () {
      final s = StatusSinkron(
        hasil: HasilSinkron(diterima: {}, terkirim: {}),
        selesai: jam.subtract(const Duration(minutes: 3)),
      );
      expect(p(s).keterangan, 'Tersinkron 3 menit lalu');
      expect(p(s, belum: 2).keterangan, '2 data segera dikirim');
      expect(
        Penanda.dari(const StatusSinkron(), belum: 0).keterangan,
        'Belum pernah sinkron',
      );
    });
  });
}
