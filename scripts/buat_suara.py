#!/usr/bin/env python3
"""Membuat nada absen di android/app/src/main/res/raw (hanya butuh Python).

Jalankan ulang kalau nadanya ingin diubah. Nada yang sama dipakai web di
src/lib/suara.ts.
"""
import math
import struct
import wave
from pathlib import Path

LAJU = 22050
TUJUAN = Path(__file__).parent.parent / "android/app/src/main/res/raw"

# nama: (harmonik, [(Hz, mulai detik, lama detik)])
LONCENG = [(1, 1.0), (2, 0.35), (3, 0.12)]
TEBAL = [(1, 1.0), (2, 0.6), (3, 0.45), (5, 0.2)]  # nada rendah tetap terdengar di speaker HP
NADA = {
    "absen_berhasil": (LONCENG, [(880.0, 0.0, 0.16), (1318.5, 0.13, 0.42)]),
    "absen_sudah": (LONCENG, [(880.0, 0.0, 0.32)]),
    "absen_gagal": (TEBAL, [(392.0, 0.0, 0.2), (277.2, 0.2, 0.36)]),
}


def buat(harmonik, daftar):
    isi = [0.0] * int(LAJU * (max(m + l for _, m, l in daftar) + 0.02))
    for hz, mulai, lama in daftar:
        n = int(lama * LAJU)
        for i in range(n):
            t = i / LAJU
            # Naik 5 ms, meluruh, lalu tepat nol di ujung supaya tidak "tek".
            keras = min(1, t / 0.005) * math.exp(-3.5 * t / lama) * min(1, (n - i) / (0.02 * LAJU))
            isi[int(mulai * LAJU) + i] += keras * sum(
                a * math.sin(2 * math.pi * hz * k * t) for k, a in harmonik
            )
    puncak = max(abs(x) for x in isi)
    return [x / puncak * 0.9 for x in isi]


for nama, (harmonik, daftar) in NADA.items():
    isi = buat(harmonik, daftar)
    with wave.open(str(TUJUAN / f"{nama}.wav"), "wb") as w:
        w.setparams((1, 2, LAJU, 0, "NONE", ""))
        w.writeframes(b"".join(struct.pack("<h", int(x * 32767)) for x in isi))
    print(f"{nama}.wav {len(isi) / LAJU:.2f} detik")
