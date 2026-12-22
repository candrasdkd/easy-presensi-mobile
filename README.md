# Absensi Pengajian

Aplikasi Android untuk absensi pengajian dengan scan wajah. Absensi dicatat offline di HP, lalu direkap ke Supabase tanpa duplikat.

Rancangan lengkap: https://claude.ai/artifact/XKkffdjLB65p2sziu71vVW

## Status

| Tahap | Isi | Status |
| --- | --- | --- |
| 1. Fondasi | Project, database lokal (drift), migrasi Supabase + RLS, login admin, PIN, beranda | Selesai |
| 2. Prototipe scan wajah | ML Kit, liveness, MobileFaceNet, matcher, layar uji | Kode selesai, perlu uji 10–20 orang di lokasi |
| 3. Pendaftaran jamaah | Form, persetujuan, 5 sampel wajah terarah (lurus, kiri, kanan, dongak, tunduk), cek wajah ganda, PIN | Selesai (tersimpan di HP; upload di tahap 5) |
| 4. Sesi dan absensi | Buka/tutup sesi, scan, manual | Selesai |
| 5. Sinkron dan upload | Unduh master, upsert rekap | Selesai (perlu SQL _sinkron.sql di server) |
| 6. Laporan dan rilis | Rekap bulanan, ekspor Excel + bagikan, kunci rilis | Selesai |

## Setup Supabase (sekali)

1. Buat project gratis di https://supabase.com.
2. Buka **SQL Editor**, tempel isi `supabase/migrations/20261221000000_skema_awal.sql`, lalu jalankan.
3. Di **Authentication > Sign In / Providers**, matikan *Allow new users to sign up*.
4. Di **Authentication > Users**, klik *Add user* untuk setiap pengurus (email + password).
5. Daftarkan user tersebut sebagai admin di SQL Editor:
   ```sql
   insert into public.admin (user_id, nama)
   select id, 'Nama Pengurus' from auth.users where email = 'email-pengurus@contoh.com';
   ```
6. Di **Project Settings > API Keys**, salin *Project URL* dan *Publishable key*. Jangan pernah memakai *secret key* di aplikasi.

## Menjalankan aplikasi

```bash
cp env.example.json env.json   # lalu isi URL dan publishable key
fvm flutter pub get
fvm dart run build_runner build
fvm flutter run --dart-define-from-file=env.json
```

## Laporan

Menu **Laporan** (pakai PIN) menampilkan rekap per bulan:

- ringkasan: jumlah pertemuan, rata-rata hadir, persentase kehadiran;
- grafik hadir per pertemuan;
- **Per jamaah**: titik hadir per tanggal dan persentase, bisa diurutkan dan difilter jenjang;
- **Per pertemuan**: hadir, scan wajah, manual; ketuk untuk melihat siapa saja.

Satu tanggal dihitung satu pertemuan walaupun dibuka di beberapa HP. Laporan dihitung dari data di HP, jadi **sinkronkan dulu** supaya absensi dari HP lain ikut terhitung.

Tombol **Excel** membuat `Laporan_Absensi_YYYY-MM.xlsx` (lembar Rekap dengan H/- per tanggal, Per Pertemuan, Detail Absen) lalu membuka menu Bagikan Android (WhatsApp, Drive, dll).

## Scan wajah makin pintar

- **Beberapa frame per scan:** kalau frame pertama sudah sangat yakin (skor ≥ ambang + 0,05), langsung diputuskan. Kalau belum, diambil sampai 3 frame berturut-turut dan dipakai yang terbaik. Kalau frame-frame itu menunjuk orang berbeda, hasilnya "Kurang yakin", bukan menebak.
- **Sampel belajar otomatis:** absen yang sangat yakin (skor ≥ ambang + 0,07 dan unggul ≥ selisih + 0,05 dari orang kedua) disimpan sebagai sampel `otomatis`, maksimal 5 per jamaah (yang paling lama diganti). Sampel pendaftaran tidak pernah diganti otomatis. Sidik yang hampir sama dengan sampel yang sudah ada (≥ 0,93) tidak disimpan. Daftar ulang wajah menghapus semua sampel otomatis.
- Butuh SQL `supabase/migrations/20261222030000_wajah_sumber.sql` di server. Kalau belum dijalankan, sinkron tetap jalan, hanya asal sampel tidak ikut terkirim.

## Pengaturan

Menu **Pengaturan** (pakai PIN): wajib kedip, ketelitian scan (ambang skor 0.60–0.90, bawaan 0.75), lama sebelum kamera istirahat (15 detik–2 menit atau tidak pernah), ganti PIN admin, ringkasan data di HP, ID HP, keluar akun, dan versi aplikasi. Semua pengaturan tersimpan per HP.

## Kirim ke EasySabil

Kehadiran bisa dikirim ke absensi web EasySabil (`attendance_sessions/{tanggal}__{slug kelompok}`, kunci `records` = ID sensus).

1. **Pengaturan → EasySabil → Hubungkan akun EasySabil**: login dengan akun pengurus EasySabil. Password tidak disimpan, hanya token sesi.
2. **Laporan → Per pertemuan → ketuk tanggal → Kirim ke EasySabil.** Sinkron dulu supaya absen dari HP lain ikut.

Aturan:
- Hanya mengisi **H** untuk jamaah yang belum punya status atau berstatus **A**. Status H/I/S (dan catatannya) yang diisi pengurus di web tidak diubah. Kirim ulang aman.
- Dikirim per kelompok sesuai kolom Kelompok jamaah. Pengurus level kelompok hanya bisa mengisi kelompoknya sendiri (aturan Firestore EasySabil); kelompok lain dilaporkan gagal tanpa menggagalkan yang lain.
- Jamaah tanpa ID sensus atau kelompok tidak dikirim (jumlahnya ditampilkan).
- Setiap kiriman tercatat di `audit_logs` EasySabil atas nama pengurus.
- Butuh `EASYSABIL_API_KEY` dan `EASYSABIL_PROJECT_ID` di `env.json` (web API key Firebase EasySabil, bukan rahasia).

Uji ujung-ke-ujung dengan emulator dan aturan asli EasySabil (salin `firestore.rules` EasySabil ke folder berisi `firebase.json` dengan emulator auth + firestore):

```bash
firebase emulators:exec --only auth,firestore --project demo-absensi "FIRESTORE_EMULATOR=1 fvm flutter test test/easysabil_emulator_test.dart"
```

## Rilis APK

Tanpa pengaturan apa pun, APK rilis ditandatangani kunci debug laptop ini. Itu cukup untuk dipasang sendiri, tetapi kalau laptop ganti, APK baru tidak bisa memperbarui aplikasi yang sudah terpasang. Untuk rilis yang dibagikan, buat kunci rilis sekali saja (password diketik sendiri, simpan baik-baik):

```bash
keytool -genkey -v -keystore ~/absensi-rilis.jks -keyalg RSA -keysize 2048 -validity 10000 -alias absensi
```

Lalu buat `android/key.properties` (sudah di-.gitignore):

```properties
storeFile=/Users/NAMA/absensi-rilis.jks
storePassword=...
keyAlias=absensi
keyPassword=...
```

Build:

```bash
fvm flutter build apk --release --split-per-abi --dart-define-from-file=env.json
```

Pakai `app-arm64-v8a-release.apk` untuk HP Android modern.

> **Pindah dari kunci debug ke kunci rilis:** Android menolak memperbarui aplikasi yang kuncinya berbeda. Di setiap HP, **sinkronkan dulu sampai "Belum terupload 0"**, lalu hapus aplikasi lama dan pasang APK baru. Data jamaah dan wajah akan terunduh lagi dari server.

Naikkan `version:` di `pubspec.yaml` (misal `1.0.1+2`) setiap rilis baru.

## Struktur

```
lib/
├─ main.dart
├─ app/              # MaterialApp, gerbang login → PIN → beranda, provider
├─ core/
│  ├─ db/            # drift: tabel, jamaah, sesi, laporan
│  ├─ face/          # kamera, ML Kit, MobileFaceNet, pencocokan
│  ├─ impor/         # baca Excel/CSV, impor jamaah, pemilih & bagikan file
│  ├─ ekspor/        # penulis .xlsx
│  ├─ sinkron/       # unduh master + upload absensi ke Supabase
│  ├─ security/      # PIN admin (hash + salt)
│  └─ ui/            # komponen tampilan bersama
└─ features/
   ├─ auth/  beranda/  jamaah/  wajah/
   ├─ sesi/          # sesi, scan absensi, layar idle
   ├─ sinkron/  laporan/  uji_scan/
supabase/migrations/ # SQL tabel + RLS + sinkron
test/                # unit test
```

## Test

```bash
fvm flutter test
```
