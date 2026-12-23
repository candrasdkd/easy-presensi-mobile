# Easy Presensi Mobile

Aplikasi Android untuk **absensi pengajian dengan scan wajah**. Jamaah cukup berdiri di depan HP, nama langsung tercatat. Absensi disimpan **offline di HP**, lalu disinkronkan ke server tanpa duplikat, dan bisa dikirim ke absensi web **EasySabil**.

Dibuat dengan Flutter, gratis dijalankan: Supabase free tier untuk server, ML Kit + MobileFaceNet untuk wajah (semuanya berjalan di HP, tanpa API berbayar).

---

## Daftar isi

- [Fitur](#fitur)
- [Cara kerja](#cara-kerja)
- [Teknologi](#teknologi)
- [Memulai](#memulai)
  - [Prasyarat](#prasyarat)
  - [1. Siapkan Supabase](#1-siapkan-supabase)
  - [2. Isi `env.json`](#2-isi-envjson)
  - [3. Jalankan aplikasi](#3-jalankan-aplikasi)
- [Panduan pemakaian](#panduan-pemakaian)
- [Detail fitur](#detail-fitur)
  - [Scan wajah](#scan-wajah)
  - [Sinkron](#sinkron)
  - [Laporan & ekspor Excel](#laporan--ekspor-excel)
  - [Kirim ke EasySabil](#kirim-ke-easysabil)
  - [Pengaturan](#pengaturan)
  - [Siap offline](#siap-offline)
  - [Versi & update](#versi--update)
- [Versi web untuk iPhone](#versi-web-untuk-iphone)
- [Privasi & keamanan](#privasi--keamanan)
- [Rilis](#rilis)
- [Pengembangan](#pengembangan)
- [Pemecahan masalah](#pemecahan-masalah)
- [Atribusi](#atribusi)

---

## Fitur

| | |
| --- | --- |
| 📷 **Scan wajah otomatis** | Kamera menyala terus; setiap jamaah yang lewat dikenali dan dicatat. Bisa wajib kedip (anti foto), dan ada nada untuk berhasil, sudah absen, dan gagal. |
| 📴 **Offline dulu** | Semua dicatat di database HP. Internet hanya perlu saat sinkron. |
| 🔁 **Banyak HP, tanpa duplikat** | HP minggu ini boleh beda dengan minggu lalu. Kunci `(jamaah, tanggal)` menjamin satu orang satu kali per tanggal. |
| 🧑‍🤝‍🧑 **Data jamaah dari sensus** | Impor Excel/CSV dari EasySabil (ID sensus, nama panggilan, kelompok, jenjang). Impor ulang aman, tidak membuat duplikat. |
| 🧠 **Makin lama makin pintar** | 5 sampel pendaftaran (lurus, kiri, kanan, dongak, tunduk) + sampel yang dipelajari otomatis dari absen yang sangat yakin. |
| 🔋 **Hemat baterai** | Layar tetap menyala selama sesi, kamera istirahat otomatis kalau tidak ada wajah. |
| 📊 **Laporan** | Rekap bulanan per jamaah dan per pertemuan, ekspor Excel, bagikan ke WhatsApp/Drive. |
| 🔗 **EasySabil** | Kirim kehadiran ke absensi web EasySabil per kelompok, tanpa menimpa isian pengurus. |
| 📶 **Kartu Siap offline** | Dashboard menunjukkan apa yang sudah/belum siap supaya scan jalan tanpa internet. |
| 🆙 **Satu versi dengan web** | Android & web memakai nomor versi yang sama. Perangkat yang tertinggal diberi tahu untuk update. |
| 🍏 **iPhone lewat web** | Versi web (PWA) memakai server dan model wajah yang sama: [easy-presensi-web](https://github.com/candrasdkd/easy-presensi-web). |
| 🔒 **PIN admin** | Menu jamaah, laporan, pengaturan, absen manual, dan keluar dari mode scan dilindungi PIN. |

## Cara kerja

```mermaid
flowchart LR
    subgraph HP["HP (offline)"]
        A[Impor Excel sensus] --> B[(SQLite / drift)]
        C[Daftar wajah<br/>5 sampel] --> B
        D[Buka sesi] --> E[Scan wajah<br/>ML Kit + MobileFaceNet]
        E --> B
        B --> L[Laporan & Excel]
    end
    B <-- "Sinkron<br/>(unduh dulu, lalu upload)" --> S[(Supabase<br/>Postgres + RLS)]
    B -- "Kirim ke EasySabil<br/>(hanya isi kosong/A)" --> F[(EasySabil<br/>Firestore)]
```

1. **Master data** (jamaah + sidik wajah) ada di Supabase dan diunduh ke setiap HP.
2. Saat pengajian, admin **membuka sesi** dan menyalakan **mode scan**. Jamaah tidak perlu "checkout"; admin yang menutup sesi.
3. Setiap scan dicocokkan di HP dengan semua sampel wajah. Kalau yakin, absensi langsung tercatat.
4. Setelah selesai, admin menekan **Kirim sekarang** supaya absensi masuk ke server. Perubahan dari HP lain diambil otomatis.
5. Rekap bisa dilihat di **Laporan**, diekspor ke Excel, atau dikirim ke **EasySabil**.

## Teknologi

| Bagian | Pakai |
| --- | --- |
| Aplikasi | Flutter 3.44 (Dart 3.12), Android 8.0+ (minSdk 26) |
| State | Riverpod 3 |
| Database lokal | drift (SQLite) |
| Server | Supabase (Postgres, Auth, Row Level Security) |
| Deteksi wajah | Google ML Kit Face Detection (offline) |
| Sidik wajah | MobileFaceNet TFLite (192 angka per wajah) lewat `flutter_litert` |
| Kamera | `camera` (CameraX, format NV21) |
| Excel | penulis/pembaca `.xlsx` sendiri (`archive` + `xml`), tanpa plugin |
| EasySabil | Firebase Auth + Firestore lewat REST (tanpa SDK Firebase) |

---

## Memulai

### Prasyarat

- [Flutter](https://docs.flutter.dev/get-started/install) lewat [fvm](https://fvm.app) (versi di `.metadata`), atau Flutter stable yang setara
- Android SDK + HP Android (kamera depan) dengan USB/Wireless debugging
- Akun [Supabase](https://supabase.com) (gratis)
- Opsional: akun pengurus EasySabil, kalau mau memakai fitur kirim ke EasySabil

### 1. Siapkan Supabase

1. Buat project gratis di https://supabase.com.
2. Buka **SQL Editor**, lalu jalankan **semua** file di `supabase/migrations/` **berurutan** (nama file = urutan):

   | File | Isi |
   | --- | --- |
   | `20261221000000_skema_awal.sql` | Tabel `admin`, `jamaah`, `wajah`, `sesi`, `absensi`, fungsi `is_admin()`, RLS (hanya admin) |
   | `20261221010000_jamaah_kelompok_jenjang.sql` | Kolom kelompok & jenjang |
   | `20261222000000_sinkron.sql` | `updated_at` jam server untuk sinkron inkremental |
   | `20261222010000_jamaah_id_sensus.sql` | Kolom ID sensus (unik) |
   | `20261222020000_jamaah_nama_panggilan.sql` | Kolom nama panggilan |
   | `20261222030000_wajah_sumber.sql` | Asal sampel wajah (`daftar` / `otomatis`) |
   | `20261222040000_versi_perangkat.sql` | Tabel `versi_aplikasi` (versi terbaru & minimal) dan `perangkat` (versi tiap HP/browser) |

   Semua file aman dijalankan ulang (`if not exists`).
3. **Authentication → Sign In / Providers**: matikan *Allow new users to sign up*.
4. **Authentication → Users → Add user** untuk setiap pengurus (email + password).
5. Jadikan user tersebut admin:

   ```sql
   insert into public.admin (user_id, nama)
   select id, 'Nama Pengurus' from auth.users where email = 'email-pengurus@contoh.com';
   ```

6. **Project Settings → API Keys**: salin *Project URL* dan *Publishable key*.
   > ⚠️ Jangan pernah memakai *secret key* / *service_role* di aplikasi.

### 2. Isi `env.json`

```bash
cp env.example.json env.json
```

| Kunci | Isi |
| --- | --- |
| `SUPABASE_URL` | Project URL Supabase |
| `SUPABASE_PUBLISHABLE_KEY` | Publishable key Supabase |
| `EASYSABIL_API_KEY` | Web API key Firebase EasySabil (opsional; bukan rahasia, sama dengan yang dipakai web) |
| `EASYSABIL_PROJECT_ID` | Project ID Firebase EasySabil (opsional) |

`env.json` sudah masuk `.gitignore`, jangan di-commit.

### 3. Jalankan aplikasi

```bash
fvm flutter pub get
fvm dart run build_runner build -d     # generate kode drift (*.g.dart)
fvm flutter run --dart-define-from-file=env.json
```

Pasang versi rilis langsung ke HP (lebih cepat dan sama dengan yang dipakai di lapangan):

```bash
fvm flutter build apk --release --target-platform android-arm64 --dart-define-from-file=env.json
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

---

## Panduan pemakaian

**Sekali di awal (per HP)**

1. **Login** dengan email pengurus yang dibuat di Supabase.
2. **Atur PIN admin** 6 digit. PIN hanya tersimpan di HP itu (hash + salt) dan dipakai untuk menu penting.
3. Tunggu data jamaah dan wajah diambil dari server (otomatis), atau tekan **Ambil data** di beranda.

**Data jamaah**

4. **Jamaah → Impor**: pilih file Excel/CSV ekspor sensus EasySabil. Kolom yang dikenali (huruf besar/kecil bebas):

   | Data | Nama kolom yang diterima |
   | --- | --- |
   | Nama (wajib) | `Nama`, `Nama Asli`, `Nama Lengkap`, `Nama Jamaah` |
   | Nama panggilan | `Nama Panggilan`, `Panggilan`, `Alias` |
   | ID sensus | `ID Sensus`, `UUID`, `ID Jamaah` |
   | Jenis kelamin | `Gender`, `Jenis Kelamin`, `JK`, `L/P` |
   | Kelompok | `Kelompok`, `Kel` |
   | Jenjang | `Jenjang`, `Kategori`, `Golongan` |
   | No HP | `No HP`, `HP`, `No WA`, `Telepon` |
   | Kode anggota | `Kode`, `No Anggota`, `NIS` |
   | Status aktif | `Status Keaktifan`, `Aktif` (baris non-aktif dilewati) |

   Pratinjau menunjukkan baris baru / diperbarui / sama / dilewati sebelum disimpan. Jamaah dicocokkan lewat **ID sensus**, lalu nama, jadi impor ulang tidak membuat duplikat.
5. **Daftarkan wajah** setiap jamaah (perlu persetujuan biometrik). Ikuti arahan di layar: lurus → toleh kiri → toleh kanan → dongak → tunduk. Daftarkan di lokasi pengajian kalau bisa, dengan wajah menghadap cahaya. Kalau jamaah absen di beberapa tempat, pakai **Tambah wajah** di tiap tempat.

**Setiap pengajian**

6. Di beranda, **Buka sesi** → **Mulai scan absensi**. Letakkan HP di depan pintu masuk.
7. Jamaah berdiri di depan kamera sampai namanya muncul. Yang tidak dikenali bisa diabsen **manual** dari halaman sesi (minta PIN sekali, lalu lagi setelah app ke latar).
8. Keluar dari mode scan dan **Tutup sesi** perlu PIN.
9. Tekan **Kirim sekarang** saat sesi ditutup, atau nanti dari kartu **Kirim data** di beranda saat ada internet.
10. Opsional: **Laporan → pilih tanggal → Kirim ke EasySabil**.

---

## Detail fitur

### Scan wajah

- **Deteksi & kualitas.** ML Kit mencari satu wajah di dalam bingkai oval, dengan ukuran pas, tidak terlalu menoleh atau miring, mata terbuka. Wajah diluruskan memakai posisi mata, dipotong 112×112, lalu diubah MobileFaceNet menjadi **192 angka** (bukan foto).
- **Pencocokan.** Skor = kemiripan kosinus tertinggi dengan sampel tiap jamaah. **Hadir** kalau skor ≥ **ambang** (bawaan 0,75) **dan** unggul ≥ **selisih** (0,10) dari jamaah kedua. Kalau orang kedua terlalu dekat, hasilnya "Kurang yakin" dan diminta scan ulang.
- **Beberapa frame per scan.** Frame pertama yang sangat yakin (≥ ambang + 0,05) langsung diputuskan. Kalau belum, diambil sampai 3 frame berturut-turut dan dipakai yang terbaik. Kalau frame-frame menunjuk orang berbeda → "Kurang yakin", tidak menebak.
- **5 sampel pendaftaran.** Lurus, kiri, kanan, dongak, tunduk; supaya jamaah yang sedikit menoleh, mendongak, atau menunduk tetap dikenali.
- **Tambah wajah.** Di halaman ubah jamaah, **Tambah wajah** menyimpan 5 sampel dari tempat atau cahaya lain tanpa menghapus yang lama (maksimal 15 sampel pendaftaran = 3 tempat; lebih dari itu yang paling lama diganti). Kalau wajahnya kurang mirip dengan sampel lama (< 0,50), pengurus diminta memastikan orangnya benar. **Daftar ulang dari awal** menghapus semua sampel lama.
- **Cek cahaya.** Terlalu gelap, membelakangi cahaya, terlalu silau, atau cahaya hanya dari samping. Saat mendaftar, pengambilan ditahan paling lama 6 detik lalu tetap bisa lanjut dengan catatan. Saat absen, cahaya tidak pernah menolak; sarannya hanya muncul kalau wajah gagal dikenali. Angka batasnya ada di `lib/core/face/cahaya.dart` (web: `src/lib/wajah/cahaya.ts`, harus sama).
- **Skor saat gagal.** Kartu hasil menampilkan misalnya "Kemiripan 0.71 · perlu 0.75", tanpa menyebut nama.
- **Sampel belajar otomatis.** Absen baru yang sangat yakin (≥ ambang + 0,07 dan unggul ≥ selisih + 0,05) disimpan sebagai sampel `otomatis`, maksimal **5 per jamaah** (yang paling lama diganti). Sampel pendaftaran tidak pernah diganti otomatis; sidik yang hampir sama (≥ 0,93) dengan sampel yang ada tidak disimpan; daftar ulang wajah menghapus semua sampel otomatis.
- **Suara saat absen**: dua nada naik = berhasil, satu nada = sudah absen, dua nada turun = gagal. Lewat volume media, jadi tetap bunyi di mode senyap. Nadanya dibuat `scripts/buat_suara.py`.
- **Wajib kedip** (opsional, di Pengaturan): jamaah harus berkedip dulu supaya foto di layar HP tidak bisa dipakai absen.
- **Layar & baterai.** Layar dikunci tetap menyala selama mode scan. Tanpa wajah selama 30 detik (bisa diatur), kamera dimatikan dan tampil tombol besar **"Klik Untuk Absensi"** dengan jam dan jumlah hadir.
- **Cek wajah ganda.** Saat mendaftar, wajah dicocokkan dengan jamaah lain supaya satu wajah tidak terdaftar di dua nama.

### Kirim & ambil data

Di layar hanya ada dua istilah: **kirim** (HP → server) dan **ambil** (server → HP).

- **Kirim selalu ditekan sendiri.** Absen, wajah, dan jamaah dari HP ini tidak pernah terkirim sendiri. Kartu di beranda menyebut jumlah dan jenisnya, misalnya "13 data belum dikirim · 12 absen · 1 sesi". Wajah dihitung per orang, bukan per sampel.
- **Ambil jalan otomatis**: saat app dibuka, saat internet menyala lagi, dan tiap 5 menit. Selama masih ada data yang belum dikirim, pengambilan otomatis tidak mengubah tulisan di kartu.
- **Kalau gagal kirim**, sebabnya tetap tampil sampai data dikirim lagi.
- Status dan tulisannya diatur satu tempat: `lib/features/sinkron/keadaan_kirim.dart` (web: `keadaanKirim` di `src/lib/data/otomatis.ts`, harus sama).

Di balik layar:

- **Urutan:** unduh dulu (jamaah → wajah → sesi → absensi), lalu upload baris yang belum terupload.
- **Inkremental:** tiap tabel punya kursor `updated_at` (jam server), jadi hanya perubahan baru yang diunduh.
- **Tanpa duplikat:** absensi di-upsert dengan kunci `(id_jamaah, tanggal)` dan *ignore duplicates*. Kalau dua HP mencatat orang yang sama di tanggal yang sama, yang pertama sampai di server yang dipakai.
- **Perubahan lokal aman:** baris yang belum terupload di HP tidak ditimpa oleh unduhan.
- Hapus = *soft delete* (`deleted = true`), supaya ikut tersinkron ke HP lain.

### Laporan & ekspor Excel

Menu **Laporan** (pakai PIN), per bulan:

- **ringkasan**: rata-rata yang hadir, persentasenya, dan jumlah pertemuan;
- **Pertemuan**: jumlah hadir tiap tanggal; ketuk untuk melihat siapa yang hadir (jam dan caranya) dan siapa yang tidak;
- **Jamaah**: cari nama, saring menurut jenjang atau kelompok (Rajin 75% ke atas, Kadang 50–74%, Jarang di bawah 50%, Belum hadir), dan urutkan; ketuk nama untuk melihat kehadirannya per tanggal.

Satu tanggal = satu pertemuan walaupun dibuka di beberapa HP. Laporan dihitung dari data di HP, jadi **ambil data terbaru dulu** supaya absen dari HP lain ikut.

Tombol **Bagikan Excel** membuat `Laporan_Absensi_YYYY-MM.xlsx` lalu membuka menu Bagikan Android:

| Lembar | Isi |
| --- | --- |
| Rekap | No, nama panggilan, nama asli, kelompok, jenjang, gender, `H`/`-` per tanggal, total, %, ID sensus |
| Per Pertemuan | Hadir, scan wajah, manual, % per tanggal + rata-rata |
| Detail Absen | Tanggal, jam, nama, cara, skor wajah |

### Kirim ke EasySabil

Kehadiran dikirim ke absensi web EasySabil: dokumen `attendance_sessions/{tanggal}__{slug-kelompok}`, field `records.{ID sensus} = {status: "H", time: "HH:mm"}`.

1. **Pengaturan → EasySabil → Hubungkan akun EasySabil**, login dengan akun pengurus EasySabil. Password tidak disimpan, hanya token sesi. Akun yang belum disetujui/aktif ditolak.
2. **Laporan → Pertemuan → ketuk tanggal → Kirim ke EasySabil.**

Aturan:

- Hanya mengisi **H** untuk jamaah yang **belum punya status** atau berstatus **A**. Status H/I/S dan catatan yang diisi pengurus di web **tidak diubah**. Kirim ulang aman.
- Dikirim **per kelompok** sesuai kolom Kelompok jamaah. Pengurus level kelompok hanya bisa mengisi kelompoknya sendiri (aturan Firestore EasySabil); kelompok lain dilaporkan gagal tanpa menggagalkan yang lain.
- Jamaah tanpa ID sensus atau kelompok tidak dikirim (jumlahnya ditampilkan).
- Penulisan memakai *precondition* `updateTime`, jadi kalau pengurus sedang mengisi di web pada saat yang sama, data dibaca ulang dulu, tidak saling timpa.
- Setiap kiriman tercatat di `audit_logs` EasySabil atas nama pengurus.

### Pengaturan

Menu **Pengaturan** (pakai PIN), tersimpan per HP:

| Pengaturan | Bawaan |
| --- | --- |
| Wajib kedip | Mati |
| Suara saat absen | Nyala |
| Ketelitian (ambang skor, 0,60–0,90) | 0,75 |
| Kamera istirahat setelah | 30 detik (15 detik – 2 menit, atau tidak pernah) |
| Uji scan wajah | Melihat skor kemiripan untuk kalibrasi ketelitian |
| Ganti PIN admin | |
| EasySabil | Hubungkan / putuskan akun |
| Data di HP | Jumlah jamaah & wajah, belum terupload, ID HP |
| Akun | Email login, keluar (data di HP tidak terhapus) |

---

### Siap offline

Kartu **Siap offline** di dashboard (ketuk untuk melihat rincian):

| Syarat | Wajib? | Keterangan |
| --- | --- | --- |
| Model pengenal wajah | ✅ selalu siap | ML Kit (versi *bundled*) dan MobileFaceNet ikut di dalam APK, tidak perlu diunduh. |
| Data jamaah & wajah | wajib | Minimal sekali diambil dari server. Kalau belum ada, kartu kuning dan tombol **Ambil data terbaru** muncul. |
| Data terbaru | anjuran | Supaya wajah yang baru didaftarkan di HP lain ikut dikenali. |
| Absen tanpa internet | ✅ | Tersimpan di HP, dikirim nanti saat ada internet. |

Login Supabase dan PIN tersimpan di HP, jadi aplikasi tetap bisa dibuka tanpa internet.

### Versi & update

Satu nomor versi untuk app Android dan [web](https://github.com/candrasdkd/easy-presensi-web) (`lib/core/versi/versi_lokal.dart` dan `package.json` web, diubah oleh `scripts/rilis.sh`).

- **Tabel `versi_aplikasi`** (satu baris): `versi_terbaru`, `versi_minimal`, `catatan`, `url_android` (opsional).
- Saat app dibuka (kalau online) dan sesudah sinkron, app mengambil info itu dan menyimpannya di HP.
  - Versi lebih lama dari `versi_terbaru` → modal **"Versi baru tersedia"** saat app dibuka, lalu spanduk **"Versi X tersedia"** di beranda. Versi sama → tidak muncul apa-apa. Tombol **Update** membuka halaman app di Play Store (atau `url_android` kalau diisi). Web menampilkan tombol **Muat ulang**.
  - Versi di bawah `versi_minimal` → spanduk merah **"Wajib update"**, scan dan sinkron dikunci. Naikkan `versi_minimal` hanya kalau format data atau model wajah berubah.
- **Tabel `perangkat`**: setiap HP/browser melaporkan versinya saat sinkron. App hanya mengirim versinya sendiri dan tidak mengambil daftar perangkat lain; daftarnya bisa dilihat di Supabase (Table Editor → `perangkat`).
- Tombol **Terbitkan X sebagai versi terbaru** (di Pengaturan, paling bawah) muncul kalau versi HP ini lebih baru dari yang tercatat di server.

## Versi web untuk iPhone

iPhone tidak memakai App Store, tetapi versi web (PWA) di repo [easy-presensi-web](https://github.com/candrasdkd/easy-presensi-web) yang di-hosting di Vercel. Web memakai Supabase dan data yang sama, menjalankan **model MobileFaceNet yang sama** (LiteRT.js) dengan potongan wajah yang identik dengan Android, jadi wajah yang didaftarkan di HP Android langsung dikenali di iPhone.

Web mencakup scan wajah, sesi, absen manual, sinkron, dan uji & kalibrasi. Pendaftaran wajah, impor jamaah, laporan, dan kirim ke EasySabil tetap di Android.

Di iPhone: buka alamat web di **Safari → Bagikan → Tambah ke Layar Utama**, buka dari ikon itu, lalu tekan **Siapkan offline** selagi ada internet.

## Privasi & keamanan

- **Tidak ada foto yang disimpan.** Yang disimpan hanya sidik wajah berupa 192 angka; foto pratinjau saat mendaftar hanya ada di memori.
- **Persetujuan biometrik** wajib sebelum wajah didaftarkan, dan data wajah seorang jamaah bisa dihapus kapan saja (misalnya kalau persetujuannya dicabut) tanpa menghapus data jamaahnya (sesuai semangat UU PDP).
- **Supabase:** semua tabel memakai Row Level Security, hanya user yang terdaftar di tabel `admin` yang bisa membaca/menulis. Aplikasi hanya memakai *publishable key*; pendaftaran user baru dimatikan.
- **Mode coba:** akun yang login tapi tidak ada di tabel `admin` (misalnya akun penguji Google Play) tetap bisa mencoba semua fitur, dengan data hanya di HP itu. App mengecek `is_admin()` saat online dan menyimpan hasilnya per akun, sehingga tetap tahu statusnya saat offline. Sinkron diganti keterangan, bukan error.
- **PIN admin** disimpan sebagai hash PBKDF2-SHA256 (20.000 putaran) + salt, tidak pernah dikirim ke server. Selama dialog PIN terbuka di mode scan, wajah tidak dibaca.
- **EasySabil:** hak tulis tetap ditentukan aturan Firestore EasySabil; aplikasi hanya menyimpan refresh token, bukan password.
- File rahasia (`env.json`, `android/key.properties`, `*.jks`) ada di `.gitignore`.

---

## Rilis

Satu perintah menaikkan versi Android **dan** web secara otomatis, menjalankan tes keduanya, lalu build AAB (Play Store) dan APK (uji di HP):

```bash
scripts/rilis.sh              # 1.1.0 → 1.1.1  perbaikan kecil (bawaan)
scripts/rilis.sh minor        # 1.1.0 → 1.2.0  fitur baru
scripts/rilis.sh major        # 1.1.0 → 2.0.0  perubahan besar
scripts/rilis.sh 1.4.2        # versi tertentu
scripts/rilis.sh minor --coba # lihat versi berikutnya tanpa mengubah apa pun
```

- Kode build (`versionCode` Play Store) selalu naik 1, jadi tidak pernah bentrok dengan upload sebelumnya.
- Tes dijalankan **sebelum** versi dinaikkan; kalau tes gagal, versi tidak berubah.
- Versi baru harus lebih tinggi dari versi sekarang. Kalau versi Android dan web sempat berbeda, keduanya disamakan.
- `WEB_DIR=...` kalau repo web tidak di `../easy-presensi-web`.

Setelah itu:

1. Commit & push kedua repo. Web langsung tayang di Vercel.
2. Upload `build/app/outputs/bundle/release/app-release.aab` ke Play Console, tunggu sampai tayang.
3. Buka app versi baru → **Pengaturan → Terbitkan &lt;versi&gt; sebagai versi terbaru**. Jangan sebelum tayang di Play Store, supaya tombol Update tidak membuka versi lama.

### Kunci tanda tangan

Tanpa pengaturan apa pun, APK rilis ditandatangani **kunci debug** laptop yang mem-build. Cukup untuk dipasang sendiri, tetapi kalau laptop ganti, APK baru tidak bisa memperbarui aplikasi yang sudah terpasang. Untuk rilis yang dibagikan, buat **kunci rilis** sekali saja (password diketik sendiri, simpan baik-baik):

```bash
keytool -genkey -v -keystore ~/absensi-rilis.jks -keyalg RSA -keysize 2048 -validity 10000 -alias absensi
```

Lalu buat `android/key.properties`:

```properties
storeFile=/Users/NAMA/absensi-rilis.jks
storePassword=...
keyAlias=absensi
keyPassword=...
```

Untuk Play Store, kunci ini menjadi *upload key* (aktifkan **Play App Signing**). Build manual tanpa skrip:

```bash
fvm flutter build appbundle --release --dart-define-from-file=env.json     # Play Store
fvm flutter build apk --release --split-per-abi --dart-define-from-file=env.json
```

Versi diatur oleh `scripts/rilis.sh`; jangan ubah `version:` di `pubspec.yaml` secara manual supaya tetap sama dengan web.

> **Pindah dari kunci debug ke kunci rilis / Play Store:** Android menolak update dengan kunci berbeda. Di setiap HP, **kirim dulu sampai "Semua data sudah terkirim"**, lalu hapus aplikasi lama dan pasang APK baru. Data jamaah dan wajah akan terunduh lagi dari server.

---

## Pengembangan

### Struktur

```
lib/
├─ main.dart
├─ app/                 # MaterialApp, gerbang login → PIN → beranda, provider Riverpod
├─ core/
│  ├─ db/               # drift: tabel, migrasi, query jamaah/sesi/laporan
│  ├─ face/             # kamera, ML Kit, MobileFaceNet, pencocokan, alur pose, liveness
│  ├─ impor/            # baca Excel/CSV, impor jamaah, pemilih & bagikan file (MethodChannel)
│  ├─ ekspor/           # penulis .xlsx
│  ├─ sinkron/          # sinkron dua arah dengan Supabase
│  ├─ easysabil/        # klien Firebase REST + layanan kirim ke EasySabil
│  ├─ security/         # PIN admin
│  ├─ versi/            # nomor versi, info versi dari server, laporan perangkat
│  └─ ui/               # komponen tampilan bersama
└─ features/
   ├─ auth/  beranda/  jamaah/  wajah/  sesi/
   ├─ sinkron/  laporan/  pengaturan/  easysabil/  uji_scan/  versi/
android/app/src/main/kotlin/…/MainActivity.kt   # kanal layar tetap nyala, pemilih & bagikan file
assets/models/          # mobilefacenet.tflite + SUMBER.md
scripts/rilis.sh        # naikkan versi Android + web otomatis, tes, build AAB & APK
supabase/migrations/    # SQL server, jalankan berurutan
test/                   # unit test + uji emulator EasySabil
```

### Test

```bash
fvm flutter analyze
fvm flutter test
```

Uji ujung-ke-ujung pengiriman ke EasySabil dengan emulator Firebase dan **aturan Firestore asli EasySabil**. Salin `firestore.rules` dari repo EasySabil ke sebuah folder yang berisi `firebase.json` dengan emulator `auth` (9099) dan `firestore` (8080), lalu dari folder itu:

```bash
firebase emulators:exec --only auth,firestore --project demo-absensi \
  "cd /path/ke/easy-presensi-mobile && FIRESTORE_EMULATOR=1 fvm flutter test test/easysabil_emulator_test.dart"
```

Tanpa `FIRESTORE_EMULATOR=1`, test ini dilewati.

### Mengubah skema database

1. Ubah tabel di `lib/core/db/tables.dart`.
2. Naikkan `schemaVersion` dan tambahkan langkah di `onUpgrade` (`lib/core/db/app_database.dart`).
3. `fvm dart run build_runner build -d`
4. Kalau kolomnya ikut tersinkron: buat file SQL baru di `supabase/migrations/` (pakai `if not exists`), lalu sesuaikan `lib/core/sinkron/sinkron.dart`.
5. Tambahkan kasusnya di `test/migrasi_test.dart` (database versi lama harus naik tanpa kehilangan data).

### Mengganti model wajah

Semua HP harus memakai file model yang sama persis. Kalau `mobilefacenet.tflite` diganti, naikkan `FaceEmbedder.versiModel` dan daftarkan ulang wajah semua jamaah (sampel versi lama otomatis diabaikan).

---

## Pemecahan masalah

| Masalah | Coba |
| --- | --- |
| Wajah sering "tidak dikenali" | Lihat angka di kartu merah. **Nyaris** (mis. 0,70 dari 0,75): cahaya atau posisi berbeda dari saat daftar; ubah jamaah → **Tambah wajah** di tempat itu, menghadap cahaya. **Jauh** (mis. 0,40): kemungkinan data wajahnya belum ada di HP ini; tekan **Kirim sekarang** di HP pendaftar, lalu **Ambil data terbaru** di HP ini. |
| Sering "Kurang yakin" | Dua jamaah wajahnya mirip. Daftar ulang keduanya dengan cahaya baik; jangan turunkan selisih. |
| Absen dari HP lain tidak muncul di laporan | Tekan **Kirim sekarang** di HP itu, lalu **Ambil data terbaru** di HP ini. |
| Gagal kirim: "Server belum siap menerima data ini" | Ada file di `supabase/migrations/` yang belum dijalankan di server. |
| Kirim ke EasySabil: "tidak punya izin untuk kelompok ini" | Akun EasySabil level kelompok hanya bisa mengisi kelompoknya sendiri; pakai akun level desa. |
| Kirim ke EasySabil: "N jamaah tidak punya ID sensus" | Impor ulang Excel sensus yang berisi kolom ID Sensus. |
| `adb install` gagal *INSTALL_FAILED_UPDATE_INCOMPATIBLE* | APK ditandatangani kunci berbeda; lihat [Kunci tanda tangan](#kunci-tanda-tangan). |
| Error kamera / format di HP tertentu | Pastikan izin kamera aktif; laporkan pesan errornya (ada info format frame di layar). |

---

## Atribusi

- Model **MobileFaceNet** (`assets/models/mobilefacenet.tflite`) diambil dari [MCarlomagno/FaceRecognitionAuth](https://github.com/MCarlomagno/FaceRecognitionAuth). Detail dan checksum ada di [`assets/models/SUMBER.md`](assets/models/SUMBER.md).
- Deteksi wajah memakai [Google ML Kit](https://developers.google.com/ml-kit/vision/face-detection).
