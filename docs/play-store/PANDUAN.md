# Upload ke Google Play

Semua bahan untuk Play Console ada di folder ini. Urutannya:

1. [Kunci upload](#1-kunci-upload-sekali-saja) (sekali saja)
2. [Build AAB](#2-build-aab)
3. [Buat aplikasi di Play Console](#3-buat-aplikasi-di-play-console)
4. [Isi App content](#4-app-content) (kebijakan privasi, akses reviewer, Data safety, rating, dll.)
5. [Store listing](#5-store-listing)
6. [Rilis lewat Internal testing](#6-rilis)

| Berkas | Untuk |
| --- | --- |
| `ikon-512.png` | App icon (512 × 512) |
| `feature-graphic-1024x500.png` | Feature graphic |
| `screenshot/1-beranda.png` … `5-jamaah.png` | Phone screenshots (1080 × 1920), urut 1–5 |

Kebijakan privasi: **https://easy-presensi-web.vercel.app/privasi.html**

---

## 1. Kunci upload (sekali saja)

Kunci ini menandatangani setiap AAB yang di-upload. **Simpan file `.jks` dan password-nya di dua tempat aman** (misalnya password manager + flashdisk). Kalau hilang, kunci bisa di-reset lewat Play Console, tapi prosesnya lama.

Jalankan di terminal (password diketik sendiri saat diminta):

```bash
keytool -genkey -v -keystore ~/easy-presensi-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Buat `android/key.properties` (sudah di `.gitignore`, jangan di-commit):

```properties
storeFile=/Users/NAMA/easy-presensi-upload.jks
storePassword=PASSWORD
keyAlias=upload
keyPassword=PASSWORD
```

## 2. Build AAB

```bash
fvm flutter build appbundle --release --dart-define-from-file=env.json
```

Hasil: `build/app/outputs/bundle/release/app-release.aab`. Untuk rilis berikutnya cukup `scripts/rilis.sh` (versi naik otomatis, misalnya 1.1.0 → 1.1.1, untuk Android + web sekaligus; `minor`/`major` untuk lompatan lebih besar).

> Sudah dicek: targetSdk 36, semua library native lolos syarat halaman memori 16 KB, izin hanya **Internet** dan **Kamera**.

## 3. Buat aplikasi di Play Console

https://play.google.com/console → **Create app**

| Isian | Jawaban |
| --- | --- |
| App name | `Easy Presensi Pengajian` |
| Default language | Indonesian – id |
| App or game | App |
| Free or paid | Free |

**Play App Signing**: biarkan aktif (Google menyimpan kunci aplikasi, kita hanya memegang kunci upload).

## 4. App content

Menu **Policy and programs → App content**.

### Privacy policy
`https://easy-presensi-web.vercel.app/privasi.html`

### Ads
**No**, aplikasi tidak berisi iklan.

### App access
Pilih **All or some functionality is restricted**, lalu tambah instruksi:

- Name: `Akun penguji`
- Username / Password: akun penguji (cara membuatnya di bawah)
- Instructions:
  > This app is for volunteer administrators of a local religious study group; accounts are created by the organizer. Log in with the account above. The app opens in "Mode coba" (trial mode): every feature works, data stays only on this phone and is not synced. When asked for an admin PIN, create any 6-digit PIN (e.g. 123456). To try face attendance: Jamaah → Tambah (add a person, tick consent) → Daftarkan wajah, then Beranda → Buka sesi → Mulai scan absensi. Manual attendance, reports and Excel export are also available.

**Membuat akun penguji** (sekali saja, di Supabase → Authentication → Users → Add user):

1. Email `projectcsd07+penguji@gmail.com`, password buatan lo sendiri, centang **Auto Confirm User**.
2. **Jangan** masukkan akun ini ke tabel `admin`.

Akun yang bukan admin otomatis masuk **mode coba**: app tetap bisa dipakai penuh, tapi RLS menolak semua akses ke data server, jadi reviewer tidak pernah melihat data jamaah sungguhan. Beranda menampilkan spanduk "Mode coba" dan sinkron diganti keterangan, bukan error. Kalau suatu saat akun itu dijadikan admin, app keluar dari mode coba sendiri saat online.

### Content rating
Isi kuesioner IARC:
- Category: **Utility, Productivity, Communication, or Other**
- Violence, sexuality, language, controlled substances, gambling: **No** semua
- User interaction / sharing content between users: **No**
- Shares user's location: **No**
- Digital purchases: **No**

Hasil yang diharapkan: **Rating 3+ / Semua umur**.

### Target audience
- Age groups: **18 and over** saja (aplikasi untuk pengurus).
- Appeals to children: **No**.

### Data safety

| Pertanyaan | Jawaban |
| --- | --- |
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all of the user data collected by your app encrypted in transit? | **Yes** (HTTPS) |
| Do you provide a way for users to request that their data is deleted? | **Yes**, lewat pengurus / email di kebijakan privasi |

Data types yang **dikumpulkan** (*collected*), semuanya **tidak dibagikan** (*not shared*) kecuali disebut:

| Data type | Collected | Shared | Optional? | Tujuan |
| --- | --- | --- | --- | --- |
| Personal info → **Name** | ✅ | ❌* | Wajib | App functionality |
| Personal info → **Email address** (akun pengurus) | ✅ | ❌ | Wajib | App functionality, Account management |
| Personal info → **Other info** (sidik wajah 192 angka, kelompok, jenjang, ID sensus) | ✅ | ❌ | Opsional (wajah hanya dengan persetujuan) | App functionality |
| App activity → **Other actions** (catatan kehadiran) | ✅ | ❌* | Wajib | App functionality |
| Device or other IDs (ID perangkat acak) | ✅ | ❌ | Wajib | App functionality |

\* Pengiriman ke EasySabil dilakukan atas perintah pengurus ke sistem milik penyelenggara sendiri; menurut definisi Google ini bukan *sharing* ke pihak ketiga (penyedia layanan / transfer atas tindakan pengguna). Kalau ragu, centang **Shared** untuk Name dan Other actions dengan tujuan *App functionality*.

**Photos and videos: tidak dicentang.** Kamera hanya diproses di perangkat, foto tidak disimpan atau dikirim.

Is data processed ephemerally? **No** untuk semua di atas (disimpan).

### Lainnya
- **Government apps**: No
- **Financial features**: None
- **Health**: tidak ada
- **News app**: No

## 5. Store listing

**Main store listing**

**App name** (maks. 30)
```
Easy Presensi Pengajian
```

**Short description** (maks. 80)
```
Absensi pengajian dengan scan wajah. Bisa offline, tanpa duplikat, rekap Excel.
```

**Full description** (maks. 4000)
```
Easy Presensi membantu pengurus mencatat kehadiran jamaah pengajian dengan cepat: jamaah cukup berdiri di depan kamera, nama langsung tercatat hadir.

SCAN WAJAH OTOMATIS
• Kamera menyala terus selama sesi, setiap jamaah yang lewat dikenali dan dicatat.
• Bisa mewajibkan kedip supaya tidak bisa absen memakai foto.
• Jamaah yang belum mendaftarkan wajah tetap bisa diabsen manual.

BISA OFFLINE
• Semua absen dicatat di HP, internet hanya perlu saat sinkron.
• Kartu "Siap offline" menunjukkan apa yang perlu disiapkan sebelum berangkat.

BANYAK HP, TANPA DUPLIKAT
• HP pengurus boleh berganti-ganti. Satu jamaah hanya tercatat sekali per tanggal walau di-scan di dua HP.
• Data jamaah dan wajah tersinkron ke semua HP pengurus.

LAPORAN
• Rekap bulanan per jamaah dan per pertemuan.
• Ekspor Excel dan bagikan ke WhatsApp atau Drive.
• Kirim kehadiran ke absensi EasySabil.

PRIVASI
• Foto wajah tidak disimpan, hanya sidik wajah berupa angka.
• Wajah hanya didaftarkan dengan persetujuan jamaah dan bisa dihapus kapan saja.
• Menu penting dilindungi PIN admin.

Aplikasi ini khusus untuk pengurus. Akun pengurus dibuat oleh pengelola pengajian.
```

**App category**: Productivity
**Contact details**: `projectcsd07@gmail.com` (wajib, tampil publik, sama dengan di kebijakan privasi). Website opsional: `https://easy-presensi-web.vercel.app`

### Screenshot

Sudah tersedia di `screenshot/` (1080 × 1920, rasio 9:16), upload ke **Phone screenshots** sesuai urutan:

| File | Judul |
| --- | --- |
| `1-beranda.png` | Pantau kehadiran hari ini |
| `2-idle.png` | Cukup berdiri di depan kamera |
| `3-sesi.png` | Scan wajah atau absen manual |
| `4-laporan.png` | Rekap bulanan & ekspor Excel |
| `5-jamaah.png` | Kelola jamaah & wajah terdaftar |

Semua nama di screenshot **fiktif**, diambil dari mode demo:

```bash
fvm flutter run -t lib/main_demo.dart --dart-define-from-file=env.json   # emulator
```

Mode demo melewati login, memakai database terpisah berisi 24 jamaah fiktif, PIN `123456`. Tablet screenshot tidak wajib.

## 6. Rilis

**Testing → Internal testing → Create new release**
1. Upload `app-release.aab`.
2. Release name otomatis (`2 (1.1.0)`), isi *Release notes* singkat.
3. **Testers**: buat daftar email (akun Google para pengurus, maks. 100).
4. Save → Review release → **Start rollout**.
5. Bagikan *opt-in link* ke pengurus. Mereka buka link, terima undangan, lalu pasang dari Play Store.

> **HP yang sudah terpasang lewat adb/APK** ditandatangani kunci lain, jadi tidak bisa di-update dari Play Store. Di HP itu: **Sinkron dulu sampai "Belum terupload 0"**, hapus aplikasi, lalu pasang dari Play Store. Jamaah & wajah akan terunduh lagi saat sinkron.

**Mau publik (Production)?** Akun developer **pribadi** yang baru wajib menjalankan **Closed testing dengan minimal 12 tester selama 14 hari** sebelum boleh mengajukan Production. Untuk dipakai pengurus saja, Internal testing sudah cukup dan tidak perlu syarat itu.

Setelah rilis tayang: buka app → **Sinkron → Terbitkan 1.1.0 sebagai versi terbaru** (kalau versi server belum 1.1.0).
