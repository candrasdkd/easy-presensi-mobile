#!/usr/bin/env bash
# Naikkan versi app Android & web bersamaan, lalu tes dan build.
#
#   scripts/rilis.sh            1.1.0 → 1.1.1  (patch: perbaikan kecil)
#   scripts/rilis.sh minor      1.1.0 → 1.2.0  (fitur baru)
#   scripts/rilis.sh major      1.1.0 → 2.0.0  (perubahan besar)
#   scripts/rilis.sh 1.4.2      versi tertentu
#   scripts/rilis.sh --coba     hanya tampilkan versi berikutnya, tidak mengubah apa pun
#
# Kode build (versionCode Play Store) selalu naik 1 otomatis.
#
# Yang diubah:
#   pubspec.yaml                     version: <versi>+<kode build +1>
#   lib/core/versi/versi_lokal.dart  versiRilis = '<versi>'
#   ../easy-presensi-web/package.json "version": "<versi>"
# Lalu tes kedua proyek dan build AAB untuk Play Store (+ APK untuk uji di HP).
# Commit, push, upload Play Store, dan "Terbitkan" di halaman Sinkron
# tetap dilakukan sendiri.
set -euo pipefail

COBA=0
ARG=""
for a in "$@"; do
  case "$a" in
    --coba|-n) COBA=1 ;;
    *) ARG="$a" ;;
  esac
done
ARG="${ARG:-patch}"

AKAR="$(cd "$(dirname "$0")/.." && pwd)"
WEB="${WEB_DIR:-$AKAR/../easy-presensi-web}"
[[ -f "$WEB/package.json" ]] || { echo "Proyek web tidak ditemukan di $WEB (atur WEB_DIR)" >&2; exit 1; }

cd "$AKAR"
SEKARANG="$(sed -n "s/^const versiRilis = '\(.*\)';/\1/p" lib/core/versi/versi_lokal.dart)"
VERSI_WEB="$(cd "$WEB" && node -p "require('./package.json').version")"
if [[ "$SEKARANG" != "$VERSI_WEB" ]]; then
  echo "Peringatan: versi Android ($SEKARANG) beda dengan web ($VERSI_WEB). Keduanya disamakan ke versi baru." >&2
fi

IFS=. read -r MA MI PA <<<"$SEKARANG"
case "$ARG" in
  patch) VERSI="$MA.$MI.$((PA + 1))" ;;
  minor) VERSI="$MA.$((MI + 1)).0" ;;
  major) VERSI="$((MA + 1)).0.0" ;;
  *)
    if [[ ! "$ARG" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "Pakai: scripts/rilis.sh [patch|minor|major|x.y.z] [--coba]" >&2
      exit 1
    fi
    VERSI="$ARG"
    ;;
esac

lebih_baru() { # $1 > $2 ?
  [[ "$1" != "$2" && "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -1)" == "$1" ]]
}
if ! lebih_baru "$VERSI" "$SEKARANG"; then
  echo "Versi baru ($VERSI) harus lebih tinggi dari versi sekarang ($SEKARANG)." >&2
  exit 1
fi

cd "$AKAR"
KODE_LAMA="$(sed -n 's/^version: .*+\([0-9]*\)$/\1/p' pubspec.yaml)"
KODE=$((KODE_LAMA + 1))
echo "Versi $SEKARANG → $VERSI, kode build $KODE_LAMA → $KODE"
if [[ $COBA == 1 ]]; then
  echo "(--coba: tidak ada yang diubah)"
  exit 0
fi

# Tes dulu sebelum mengubah versi, supaya rilis yang gagal tes tidak
# meninggalkan nomor versi yang sudah naik.
echo "== Tes Android"
fvm flutter test
echo "== Tes web"
(cd "$WEB" && npm test --silent)

sed -i '' "s/^version: .*/version: $VERSI+$KODE/" pubspec.yaml
sed -i '' "s/^const versiRilis = .*/const versiRilis = '$VERSI';/" lib/core/versi/versi_lokal.dart
(cd "$WEB" && npm pkg set version="$VERSI" >/dev/null)
echo "Versi $VERSI (kode build $KODE) di Android & web"

echo "== Build web"
(cd "$WEB" && npm run build --silent)

echo "== Build Android"
fvm flutter build appbundle --release --dart-define-from-file=env.json
fvm flutter build apk --release --target-platform android-arm64 --dart-define-from-file=env.json

cat <<SELESAI

Selesai. Langkah berikutnya:
  1. Commit & push kedua repo (web otomatis tayang di Vercel).
  2. Upload build/app/outputs/bundle/release/app-release.aab ke Play Console
     dan tunggu sampai lolos review & tayang.
  3. Setelah tayang: buka app Android versi $VERSI → Sinkron → "Terbitkan
     $VERSI sebagai versi terbaru". Perangkat yang lebih lama mendapat
     spanduk dengan tombol Update yang membuka Play Store.
     (Jangan terbitkan sebelum tayang, nanti tombolnya membuka versi lama.)
SELESAI
