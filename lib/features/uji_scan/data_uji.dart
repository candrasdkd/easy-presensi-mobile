import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/face/face_matcher.dart';

/// Sampel wajah uji: disimpan di memori saja (hilang saat aplikasi ditutup).
/// Pendaftaran permanen ke database dibuat di tahap 3.
class SampelUji {
  const SampelUji({
    required this.nama,
    required this.embedding,
    required this.pratinjau,
  });

  final String nama;
  final Float32List embedding;
  final Uint8List pratinjau;
}

class SampelUjiNotifier extends Notifier<List<SampelUji>> {
  @override
  List<SampelUji> build() => const [];

  /// Mengganti semua sampel milik [nama] dengan [baru].
  void ganti(String nama, List<SampelUji> baru) =>
      state = [...state.where((s) => s.nama != nama), ...baru];

  void hapus(String nama) =>
      state = state.where((s) => s.nama != nama).toList();

  void hapusSemua() => state = const [];
}

final sampelUjiProvider = NotifierProvider<SampelUjiNotifier, List<SampelUji>>(
  SampelUjiNotifier.new,
);

extension SampelUntukMatcher on List<SampelUji> {
  List<SampelWajah> get untukMatcher => [
    for (final s in this) SampelWajah(idJamaah: s.nama, embedding: s.embedding),
  ];

  /// Nama → daftar sampel, urutan pertama kali didaftarkan.
  Map<String, List<SampelUji>> get perNama {
    final m = <String, List<SampelUji>>{};
    for (final s in this) {
      (m[s.nama] ??= []).add(s);
    }
    return m;
  }
}

class PengaturanUji {
  const PengaturanUji({
    this.wajibKedip = true,
    this.tampilkanDetail = true,
    this.ambang = 0.75,
    this.selisih = 0.10,
  });

  final bool wajibKedip;
  final bool tampilkanDetail;
  final double ambang;
  final double selisih;

  PengaturanUji copyWith({
    bool? wajibKedip,
    bool? tampilkanDetail,
    double? ambang,
    double? selisih,
  }) => PengaturanUji(
    wajibKedip: wajibKedip ?? this.wajibKedip,
    tampilkanDetail: tampilkanDetail ?? this.tampilkanDetail,
    ambang: ambang ?? this.ambang,
    selisih: selisih ?? this.selisih,
  );
}

class PengaturanUjiNotifier extends Notifier<PengaturanUji> {
  @override
  PengaturanUji build() => const PengaturanUji();

  void ubah(PengaturanUji Function(PengaturanUji) f) => state = f(state);
}

final pengaturanUjiProvider =
    NotifierProvider<PengaturanUjiNotifier, PengaturanUji>(
      PengaturanUjiNotifier.new,
    );
