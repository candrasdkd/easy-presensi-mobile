import 'dart:convert';

import 'package:http/http.dart' as http;

/// Integrasi ke absensi EasySabil (Firebase), lewat REST tanpa SDK Firebase.
///
/// EasySabil menyimpan absensi di `attendance_sessions/{tanggal}__{slug
/// kelompok}` dengan `records.{uuid sensus} = {status: H|I|S|A, time, note}`.
/// Aplikasi ini hanya MENGISI `H` untuk jamaah yang belum punya status atau
/// berstatus `A`; status H/I/S yang sudah diisi pengurus tidak diubah.
/// Hak tulis tetap ditentukan aturan Firestore EasySabil (akun pengurus aktif,
/// level kelompok hanya kelompoknya sendiri).

/// Alamat layanan. Bisa diarahkan ke emulator untuk pengujian.
class AlamatFirebase {
  const AlamatFirebase({
    required this.apiKey,
    required this.projectId,
    this.auth = 'https://identitytoolkit.googleapis.com',
    this.token = 'https://securetoken.googleapis.com',
    this.firestore = 'https://firestore.googleapis.com',
  });

  /// Emulator Firebase lokal (auth :9099, firestore :8080).
  factory AlamatFirebase.emulator(String projectId) => AlamatFirebase(
    apiKey: 'kunci-palsu',
    projectId: projectId,
    auth: 'http://127.0.0.1:9099/identitytoolkit.googleapis.com',
    token: 'http://127.0.0.1:9099/securetoken.googleapis.com',
    firestore: 'http://127.0.0.1:8080',
  );

  static const dariEnv = AlamatFirebase(
    apiKey: String.fromEnvironment('EASYSABIL_API_KEY'),
    projectId: String.fromEnvironment('EASYSABIL_PROJECT_ID'),
  );

  final String apiKey;
  final String projectId;
  final String auth;
  final String token;
  final String firestore;

  bool get terisi => apiKey.isNotEmpty && projectId.isNotEmpty;

  String get dokumen =>
      '$firestore/v1/projects/$projectId/databases/(default)/documents';
  String get namaDokumen => 'projects/$projectId/databases/(default)/documents';
}

class GagalEasySabil implements Exception {
  const GagalEasySabil(this.pesan);
  final String pesan;
  @override
  String toString() => pesan;
}

/// Sesi login pengurus EasySabil. Password tidak pernah disimpan;
/// yang disimpan hanya refresh token.
class AkunEasySabil {
  const AkunEasySabil({
    required this.uid,
    required this.email,
    required this.refreshToken,
  });
  final String uid;
  final String email;
  final String refreshToken;
}

class ProfilPengurus {
  const ProfilPengurus({
    required this.status,
    required this.kelompok,
    required this.aktif,
  });

  /// 0 super admin, 1 admin, 2 desa, 3 kelompok, 4 desa muda/i, 5 kelompok muda/i.
  final int status;
  final String kelompok;
  final bool aktif;

  bool get levelKelompok => status == 3 || status == 5;
}

/// Satu jamaah hadir yang akan dikirim.
class HadirKirim {
  const HadirKirim({
    required this.idSensus,
    required this.kelompok,
    required this.jam,
  });
  final String idSensus;
  final String kelompok;

  /// "HH:mm", sama dengan format EasySabil.
  final String jam;
}

class HasilKelompok {
  const HasilKelompok({
    required this.kelompok,
    this.diisi = 0,
    this.dilewati = 0,
    this.galat,
  });
  final String kelompok;

  /// Jamaah yang baru diisi H (sebelumnya kosong atau A).
  final int diisi;

  /// Sudah punya status H/I/S di EasySabil, tidak diubah.
  final int dilewati;
  final String? galat;
}

/// Sama dengan `getKelompokSlug` di EasySabil.
String slugKelompok(String nama) =>
    nama.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');

String idSesiEasySabil(String tanggal, String kelompok) =>
    '${tanggal}__${slugKelompok(kelompok)}';

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

/// Sama dengan `dayjs(tanggal).locale('id').format('dddd')`.
String labelHari(String tanggal) => _hari[DateTime.parse(tanggal).weekday - 1];

/// Jamaah mana yang boleh diisi H. [statusAda] = status per uuid di
/// EasySabil saat ini. Mengembalikan (yang diisi, jumlah dilewati).
(List<HadirKirim>, int) pilihYangDiisi(
  List<HadirKirim> hadir,
  Map<String, String> statusAda,
) {
  final isi = <HadirKirim>[];
  var lewat = 0;
  final sudah = <String>{};
  for (final h in hadir) {
    if (!sudah.add(h.idSensus)) continue;
    final s = statusAda[h.idSensus];
    if (s == null || s == 'A') {
      isi.add(h);
    } else {
      lewat++;
    }
  }
  return (isi, lewat);
}

class KlienEasySabil {
  KlienEasySabil(this.alamat, {http.Client? client})
    : _http = client ?? http.Client();

  final AlamatFirebase alamat;
  final http.Client _http;

  String? _idToken;
  DateTime _kedaluwarsa = DateTime(2000);

  Future<Map<String, dynamic>> _post(Uri url, Object body) async {
    final r = await _http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    final isi = r.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode >= 400) throw GagalEasySabil(_pesanAuth(isi));
    return isi;
  }

  String _pesanAuth(Map<String, dynamic> isi) {
    final kode = (isi['error'] as Map?)?['message']?.toString() ?? '';
    if (kode.contains('INVALID_LOGIN_CREDENTIALS') ||
        kode.contains('INVALID_PASSWORD') ||
        kode.contains('EMAIL_NOT_FOUND')) {
      return 'Email atau password EasySabil salah';
    }
    if (kode.contains('TOO_MANY_ATTEMPTS')) {
      return 'Terlalu banyak percobaan. Coba lagi nanti.';
    }
    if (kode.contains('TOKEN_EXPIRED') || kode.contains('INVALID_REFRESH')) {
      return 'Sesi EasySabil habis. Login ulang di Pengaturan.';
    }
    if (kode.contains('USER_DISABLED')) return 'Akun EasySabil dinonaktifkan';
    return kode.isEmpty ? 'Gagal menghubungi EasySabil' : kode;
  }

  /// Login dengan email & password pengurus EasySabil.
  Future<AkunEasySabil> masuk(String email, String password) async {
    final r = await _post(
      Uri.parse(
        '${alamat.auth}/v1/accounts:signInWithPassword?key=${alamat.apiKey}',
      ),
      {'email': email, 'password': password, 'returnSecureToken': true},
    );
    _idToken = r['idToken'] as String;
    _kedaluwarsa = DateTime.now().add(
      Duration(seconds: int.parse('${r['expiresIn'] ?? 3600}') - 60),
    );
    return AkunEasySabil(
      uid: r['localId'] as String,
      email: r['email'] as String? ?? email,
      refreshToken: r['refreshToken'] as String,
    );
  }

  /// Memakai refresh token tersimpan. Mengembalikan refresh token terbaru.
  Future<String> pulihkan(String refreshToken) async {
    final r = await _post(
      Uri.parse('${alamat.token}/v1/token?key=${alamat.apiKey}'),
      {'grant_type': 'refresh_token', 'refresh_token': refreshToken},
    );
    _idToken = r['id_token'] as String;
    _kedaluwarsa = DateTime.now().add(
      Duration(seconds: int.parse('${r['expires_in'] ?? 3600}') - 60),
    );
    return r['refresh_token'] as String? ?? refreshToken;
  }

  bool get siap => _idToken != null && DateTime.now().isBefore(_kedaluwarsa);

  Map<String, String> get _hdr {
    final t = _idToken;
    if (t == null) throw const GagalEasySabil('Belum login EasySabil');
    return {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'};
  }

  Never _gagalFirestore(http.Response r) {
    String pesan;
    try {
      pesan =
          ((jsonDecode(r.body) as Map)['error'] as Map)['message']
              ?.toString() ??
          r.body;
    } catch (_) {
      pesan = r.body;
    }
    if (r.statusCode == 403 || pesan.contains('PERMISSION_DENIED')) {
      throw const GagalEasySabil(
        'Akun ini tidak punya izin untuk kelompok ini',
      );
    }
    if (r.statusCode == 401) {
      throw const GagalEasySabil('Sesi EasySabil habis. Login ulang.');
    }
    throw GagalEasySabil('EasySabil menolak (${r.statusCode}): $pesan');
  }

  Future<Map<String, dynamic>?> _ambil(String path) async {
    final r = await _http.get(
      Uri.parse('${alamat.dokumen}/$path'),
      headers: _hdr,
    );
    if (r.statusCode == 404) return null;
    if (r.statusCode >= 400) _gagalFirestore(r);
    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  Future<ProfilPengurus> profil(String uid) async {
    final d = await _ambil('users/$uid');
    if (d == null) {
      throw const GagalEasySabil('Akun ini belum terdaftar di EasySabil');
    }
    final f = (d['fields'] as Map?) ?? const {};
    return ProfilPengurus(
      status: int.tryParse('${_nilai(f['status'])}') ?? -1,
      kelompok: '${_nilai(f['kelompok']) ?? ''}',
      aktif: _nilai(f['isActive']) == true,
    );
  }

  /// Mengisi H ke sesi EasySabil per kelompok. Satu kelompok gagal (mis.
  /// tidak ada izin) tidak menggagalkan kelompok lain.
  Future<List<HasilKelompok>> kirim({
    required AkunEasySabil akun,
    required ProfilPengurus profil,
    required String tanggal,
    required List<HadirKirim> hadir,
  }) async {
    final perKelompok = <String, List<HadirKirim>>{};
    for (final h in hadir) {
      (perKelompok[h.kelompok.trim()] ??= []).add(h);
    }
    final hasil = <HasilKelompok>[];
    for (final e in perKelompok.entries) {
      try {
        hasil.add(await _kirimKelompok(akun, profil, tanggal, e.key, e.value));
      } on GagalEasySabil catch (g) {
        hasil.add(HasilKelompok(kelompok: e.key, galat: g.pesan));
      } catch (g) {
        hasil.add(HasilKelompok(kelompok: e.key, galat: 'Gagal: $g'));
      }
    }
    return hasil;
  }

  Future<HasilKelompok> _kirimKelompok(
    AkunEasySabil akun,
    ProfilPengurus profil,
    String tanggal,
    String kelompok,
    List<HadirKirim> hadir,
  ) async {
    final id = idSesiEasySabil(tanggal, kelompok);
    // Dua kali coba: kalau dokumen berubah di antara baca & tulis
    // (pengurus sedang mengisi di web), baca ulang lalu ulangi.
    for (var coba = 0; ; coba++) {
      final doc = await _ambil('attendance_sessions/$id');
      final statusAda = <String, String>{};
      final rec =
          (((doc?['fields'] as Map?)?['records'] as Map?)?['mapValue']
                  as Map?)?['fields']
              as Map? ??
          const {};
      rec.forEach((uuid, v) {
        final s = _nilai(
          ((v as Map)['mapValue'] as Map?)?['fields']?['status'],
        );
        if (s != null) statusAda['$uuid'] = '$s';
      });

      final (isi, lewat) = pilihYangDiisi(hadir, statusAda);
      if (isi.isEmpty) {
        return HasilKelompok(kelompok: kelompok, dilewati: lewat);
      }

      final baru = doc == null;
      final r = await _http.post(
        Uri.parse('${alamat.dokumen}:commit'),
        headers: _hdr,
        body: jsonEncode({
          'writes': [
            {
              'update': {
                'name': '${alamat.namaDokumen}/attendance_sessions/$id',
                'fields': {
                  'date': {'stringValue': tanggal},
                  'kelompok': {'stringValue': kelompok},
                  'day_label': {'stringValue': labelHari(tanggal)},
                  'updated_by': {'stringValue': akun.uid},
                  if (baru) 'created_by': {'stringValue': akun.uid},
                  'records': {
                    'mapValue': {
                      'fields': {
                        for (final h in isi)
                          h.idSensus: {
                            'mapValue': {
                              'fields': {
                                'status': {'stringValue': 'H'},
                                'time': {'stringValue': h.jam},
                              },
                            },
                          },
                      },
                    },
                  },
                },
              },
              'updateMask': {
                'fieldPaths': [
                  'date',
                  'kelompok',
                  'day_label',
                  'updated_by',
                  if (baru) 'created_by',
                  for (final h in isi) 'records.${_jalur(h.idSensus)}',
                ],
              },
              'updateTransforms': [
                {'fieldPath': 'updated_at', 'setToServerValue': 'REQUEST_TIME'},
                if (baru)
                  {
                    'fieldPath': 'created_at',
                    'setToServerValue': 'REQUEST_TIME',
                  },
              ],
              'currentDocument': baru
                  ? {'exists': false}
                  : {'updateTime': doc['updateTime']},
            },
            {
              'update': {
                'name':
                    '${alamat.namaDokumen}/audit_logs/'
                    'absensi-wajah-$id-${DateTime.now().millisecondsSinceEpoch}',
                'fields': {
                  'action': {'stringValue': baru ? 'CREATE' : 'UPDATE'},
                  'entity': {'stringValue': 'ATTENDANCE'},
                  'entity_id': {'stringValue': id},
                  'entity_name': {
                    'stringValue': 'Absensi $kelompok - $tanggal',
                  },
                  'actor_uid': {'stringValue': akun.uid},
                  'actor_email': {'stringValue': akun.email},
                  'actor_status': {'integerValue': '${profil.status}'},
                  'details': {
                    'stringValue':
                        'Dari aplikasi Absensi Wajah: ${isi.length} jamaah '
                        'diisi Hadir',
                  },
                },
              },
              'updateTransforms': [
                {'fieldPath': 'timestamp', 'setToServerValue': 'REQUEST_TIME'},
              ],
              'currentDocument': {'exists': false},
            },
          ],
        }),
      );
      if (r.statusCode < 400) {
        return HasilKelompok(
          kelompok: kelompok,
          diisi: isi.length,
          dilewati: lewat,
        );
      }
      final konflik =
          r.statusCode == 409 ||
          r.body.contains('FAILED_PRECONDITION') ||
          r.body.contains('ALREADY_EXISTS');
      if (konflik && coba < 2) continue;
      _gagalFirestore(r);
    }
  }

  void tutup() => _http.close();
}

/// Nama field Firestore dengan karakter selain huruf/angka/_ harus diapit
/// backtick (uuid sensus berisi '-').
String _jalur(String kunci) =>
    RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(kunci)
    ? kunci
    : '`${kunci.replaceAll(r'\', r'\\').replaceAll('`', r'\`')}`';

Object? _nilai(Object? v) {
  if (v is! Map) return null;
  if (v.containsKey('stringValue')) return v['stringValue'];
  if (v.containsKey('integerValue')) {
    return int.tryParse('${v['integerValue']}');
  }
  if (v.containsKey('booleanValue')) return v['booleanValue'];
  if (v.containsKey('doubleValue')) return v['doubleValue'];
  return null;
}
