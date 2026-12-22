-- Tahap 3: kolom tambahan dari data Excel jamaah.
alter table public.jamaah
  add column if not exists kelompok text,
  add column if not exists jenjang  text;
