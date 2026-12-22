import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/db/app_database.dart';
import '../../core/format.dart';
import '../../core/sinkron/layanan_sinkron.dart';
import 'sinkron_page.dart';

enum JenisPenanda { online, menyinkron, offline, tanpaInternet, gagal }

/// Keadaan online/offline & sinkron, siap ditampilkan.
class Penanda {
  const Penanda(this.jenis, this.label, this.keterangan);

  final JenisPenanda jenis;
  final String label;
  final String keterangan;

  static Penanda dari(
    StatusSinkron s, {
    required int belum,
    DateTime? terakhir,
    DateTime? sekarang,
  }) {
    if (s.berjalan) {
      return Penanda(
        JenisPenanda.menyinkron,
        'Menyinkron',
        s.kabar ?? 'Menghubungi server…',
      );
    }
    if (!s.online) {
      return Penanda(
        JenisPenanda.offline,
        'Offline',
        belum == 0
            ? 'Absen tetap bisa, tersimpan di HP'
            : '$belum data dikirim otomatis saat ada internet',
      );
    }
    final galat = s.galat;
    if (galat != null) {
      return galatJaringan(galat)
          ? Penanda(
              JenisPenanda.tanpaInternet,
              'Tidak ada internet',
              belum == 0
                  ? 'Dicoba lagi otomatis'
                  : '$belum data menunggu · dicoba lagi otomatis',
            )
          : const Penanda(
              JenisPenanda.gagal,
              'Gagal sinkron',
              'Ketuk untuk lihat sebabnya',
            );
    }
    final kapan = s.selesai ?? terakhir;
    return Penanda(
      JenisPenanda.online,
      'Online',
      belum > 0
          ? '$belum data segera dikirim'
          : kapan == null
          ? 'Belum pernah sinkron'
          : 'Tersinkron ${formatRelatif(kapan, sekarang: sekarang)}',
    );
  }

  /// Untuk tempat sempit (pojok layar scan).
  String get labelPendek => switch (jenis) {
    JenisPenanda.online => 'Online',
    JenisPenanda.menyinkron => 'Sinkron',
    JenisPenanda.offline || JenisPenanda.tanpaInternet => 'Offline',
    JenisPenanda.gagal => 'Gagal',
  };

  IconData get ikon => switch (jenis) {
    JenisPenanda.online => Icons.cloud_done_rounded,
    JenisPenanda.menyinkron => Icons.sync_rounded,
    JenisPenanda.offline ||
    JenisPenanda.tanpaInternet => Icons.cloud_off_rounded,
    JenisPenanda.gagal => Icons.sync_problem_rounded,
  };

  /// Warna di atas latar terang.
  Color get warna => switch (jenis) {
    JenisPenanda.online => const Color(0xFF059669),
    JenisPenanda.menyinkron => const Color(0xFF2563EB),
    JenisPenanda.offline ||
    JenisPenanda.tanpaInternet => const Color(0xFF78716C),
    JenisPenanda.gagal => const Color(0xFFD97706),
  };

  /// Warna di atas kamera / latar gelap.
  Color get warnaGelap => switch (jenis) {
    JenisPenanda.online => const Color(0xFF34D399),
    JenisPenanda.menyinkron => Colors.white,
    JenisPenanda.offline || JenisPenanda.tanpaInternet => Colors.white60,
    JenisPenanda.gagal => const Color(0xFFFBBF24),
  };
}

final belumTerkirimProvider = StreamProvider<int>(
  (ref) => ref.watch(databaseProvider).pantauBelumUpload(),
);

final _sinkronTerakhirProvider = StreamProvider<DateTime?>(
  (ref) => ref
      .watch(databaseProvider)
      .pantauPengaturan(KunciPengaturan.lastSyncAt)
      .map((v) => v == null ? null : DateTime.tryParse(v)),
);

/// Null di mode coba (tidak ada sinkron, jadi tidak ada yang ditandai).
final penandaSinkronProvider = Provider<Penanda?>((ref) {
  if (ref.watch(modeCobaProvider).value ?? false) return null;
  final status =
      ref.watch(statusSinkronProvider).value ??
      ref.watch(layananSinkronProvider).status;
  return Penanda.dari(
    status,
    belum: ref.watch(belumTerkirimProvider).value ?? 0,
    terakhir: ref.watch(_sinkronTerakhirProvider).value,
  );
});

class _Putar extends StatelessWidget {
  const _Putar({required this.warna, this.ukuran = 16});
  final Color warna;
  final double ukuran;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: ukuran,
    child: Padding(
      padding: EdgeInsets.all(ukuran / 8),
      child: CircularProgressIndicator(strokeWidth: 2, color: warna),
    ),
  );
}

void _bukaSinkron(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const SinkronPage()));

/// Label kecil "Online" / "Offline" / "Menyinkron" di beranda.
class ChipSinkron extends ConsumerWidget {
  const ChipSinkron({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(penandaSinkronProvider);
    if (p == null) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: '${p.label}. ${p.keterangan}',
      child: Material(
        color: p.warna.withValues(alpha: 0.12),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _bukaSinkron(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 5, 11, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.jenis == JenisPenanda.menyinkron)
                  _Putar(warna: p.warna)
                else
                  Icon(p.ikon, size: 16, color: p.warna),
                const SizedBox(width: 5),
                Text(
                  p.label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: p.warna,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ikon + label kecil di pojok layar scan (di atas kamera).
class IkonSinkronScan extends ConsumerWidget {
  const IkonSinkronScan({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(penandaSinkronProvider);
    if (p == null) return const SizedBox(width: 48);
    final w = p.warnaGelap;
    return Semantics(
      label: '${p.label}. ${p.keterangan}',
      child: SizedBox(
        width: 48,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (p.jenis == JenisPenanda.menyinkron)
              _Putar(warna: w, ukuran: 20)
            else
              Icon(p.ikon, size: 20, color: w),
            Text(
              p.labelPendek,
              maxLines: 1,
              style: TextStyle(color: w, fontSize: 9, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu baris "● Offline · 3 data dikirim otomatis…" untuk latar gelap.
class BarisSinkronGelap extends ConsumerWidget {
  const BarisSinkronGelap({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(penandaSinkronProvider);
    if (p == null) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (p.jenis == JenisPenanda.menyinkron)
          _Putar(warna: p.warnaGelap, ukuran: 14)
        else
          Icon(p.ikon, size: 14, color: p.warnaGelap),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '${p.label} · ${p.keterangan}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.white70),
          ),
        ),
      ],
    );
  }
}
