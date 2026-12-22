-- Nama panggilan jamaah (dari sensus EasySabil), ditampilkan saat scan.
alter table public.jamaah add column if not exists nama_panggilan text;
