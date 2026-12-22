import 'package:absensi_pengajian/core/sinkron/server_sinkron.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late List<Uri> alamat;
  late SupabaseServerSinkron server;

  setUp(() {
    alamat = [];
    final klien = SupabaseClient(
      'http://contoh.test',
      'kunci-uji',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        alamat.add(r.url);
        if (r.method == 'POST') {
          return http.Response(
            '{"code":"23505","message":"duplicate key value violates '
            'unique constraint \\"jamaah_id_sensus_key\\""}',
            409,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }
        return http.Response(
          '[]',
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    server = SupabaseServerSinkron(klien);
  });

  test('unduhan diurutkan updated_at lalu kunci tabel', () async {
    await server.ambil('jamaah', dari: 0, jumlah: 500);
    await server.ambil(
      'absensi',
      sejak: '2026-12-20T00:00:00Z',
      dari: 0,
      jumlah: 500,
    );
    expect(
      alamat[0].queryParameters['order'],
      'updated_at.asc.nullslast,id.asc.nullslast',
    );
    expect(
      alamat[1].queryParameters['order'],
      'updated_at.asc.nullslast,id_jamaah.asc.nullslast,'
      'tanggal.asc.nullslast',
    );
  });

  test('kolom unik bentrok (23505) jadi BentrokUnik', () async {
    await expectLater(
      server.kirim('jamaah', [
        {'id': 'a', 'id_sensus': 'S1'},
      ], kunci: 'id'),
      throwsA(isA<BentrokUnik>()),
    );
  });
}
