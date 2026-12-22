import 'dart:typed_data';

import 'package:flutter_litert/flutter_litert.dart';

import 'face_matcher.dart';

/// Mengubah wajah 112×112 menjadi sidik wajah memakai MobileFaceNet (TFLite).
///
/// Bentuk input/output dibaca dari model, jadi varian MobileFaceNet dengan
/// ukuran input atau panjang embedding berbeda tetap bisa dipakai.
class FaceEmbedder {
  FaceEmbedder._(
    this._interpreter,
    this.ukuranInput,
    this.panjangEmbedding,
    this._ukuranBatch,
  );

  static const asetModel = 'assets/models/mobilefacenet.tflite';

  /// Disimpan di setiap sidik wajah. Ganti kalau file model diganti,
  /// karena sidik dari model berbeda tidak bisa dibandingkan.
  static const versiModel = 'mobilefacenet-v1';

  final Interpreter _interpreter;
  final int ukuranInput;
  final int panjangEmbedding;
  final int _ukuranBatch;

  static Future<FaceEmbedder> muat() async {
    final interpreter = await Interpreter.fromAsset(
      asetModel,
      options: InterpreterOptions()..threads = 2,
    );
    final masuk = interpreter.getInputTensor(0).shape; // [n, 112, 112, 3]
    final keluar = interpreter.getOutputTensor(0).shape; // [n, 192]
    if (masuk.length != 4 || masuk[3] != 3 || keluar.length != 2) {
      interpreter.close();
      throw StateError('Model tidak dikenali: input $masuk, output $keluar');
    }
    return FaceEmbedder._(interpreter, masuk[1], keluar[1], masuk[0]);
  }

  /// [input] = hasil `potongWajah` (ukuranInput² × 3 float).
  Float32List embed(Float32List input) {
    final per = ukuranInput * ukuranInput * 3;
    if (input.length != per) {
      throw ArgumentError('Input harus $per angka, dapat ${input.length}');
    }
    // Beberapa varian model meminta batch 2: isi semua slot dengan wajah sama.
    final batch = Float32List(per * _ukuranBatch);
    for (var b = 0; b < _ukuranBatch; b++) {
      batch.setRange(b * per, (b + 1) * per, input);
    }
    final output = List.generate(
      _ukuranBatch,
      (_) => List<double>.filled(panjangEmbedding, 0),
    );
    _interpreter.run(
      batch.reshape([_ukuranBatch, ukuranInput, ukuranInput, 3]),
      output,
    );
    return normalisasiL2(output.first);
  }

  void tutup() => _interpreter.close();
}
