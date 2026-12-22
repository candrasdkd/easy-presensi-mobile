#!/usr/bin/env bash
# Naikkan versi app Android & web bersamaan, lalu build.
#
#   scripts/rilis.sh 1.2.0
#
# Yang diubah:
#   pubspec.yaml                     version: 1.2.0+<kode build +1>
#   lib/core/versi/versi_lokal.dart  versiRilis = '1.2.0'
#   ../easy-presensi-web/package.json "version": "1.2.0"
# Lalu tes kedua proyek dan build AAB untuk Play Store (+ APK untuk uji di HP).
# Commit, push, upload Play Store, dan "Terbitkan" di halaman Sinkron
# tetap dilakukan sendiri.
set -euo pipefail

VERSI="${1:-}"
if [[ ! "$VERSI" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Pakai: scripts/rilis.sh <x.y.z>" >&2
  exit 1
fi

AKAR="$(cd "$(dirname "$0")/.." && pwd)"
WEB="${WEB_DIR:-$AKAR/../easy-presensi-web}"
[[ -f "$WEB/package.json" ]] || { echo "Proyek web tidak ditemukan di $WEB (atur WEB_DIR)" >&2; exit 1; }

cd "$AKAR"
KODE_LAMA="$(sed -n 's/^version: .*+\([0-9]*\)$/\1/p' pubspec.yaml)"
KODE=$((KODE_LAMA + 1))
sed -i '' "s/^version: .*/version: $VERSI+$KODE/" pubspec.yaml
sed -i '' "s/^const versiRilis = .*/const versiRilis = '$VERSI';/" lib/core/versi/versi_lokal.dart
(cd "$WEB" && npm pkg set version="$VERSI" >/dev/null)
echo "Versi $VERSI (kode build $KODE) di Android & web"

echo "== Tes Android"
fvm flutter test
echo "== Tes web"
(cd "$WEB" && npm test --silent && npm run build --silent)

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
