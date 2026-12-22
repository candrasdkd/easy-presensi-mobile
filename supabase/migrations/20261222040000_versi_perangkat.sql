-- Satu nomor versi untuk app Android dan web, plus daftar perangkat.
--
-- versi_aplikasi (satu baris):
--   versi_terbaru  aplikasi yang lebih lama menampilkan spanduk "Versi baru".
--   versi_minimal  aplikasi di bawah ini tidak boleh scan / sinkron
--                  (dipakai kalau format data atau model wajah berubah).
--   url_android    opsional. Kosong = tombol Update membuka halaman app di
--                  Play Store; isi kalau perlu link lain (mis. uji tertutup).
-- perangkat: setiap HP / browser melapor versinya saat sinkron, supaya
-- kelihatan perangkat mana yang belum update.

create table if not exists public.versi_aplikasi (
  id smallint primary key default 1 check (id = 1),
  versi_terbaru text not null,
  versi_minimal text not null default '1.0.0',
  catatan text,
  url_android text,
  updated_at timestamptz not null default now()
);

insert into public.versi_aplikasi (id, versi_terbaru, versi_minimal)
values (1, '1.1.0', '1.0.0')
on conflict (id) do nothing;

create table if not exists public.perangkat (
  id_hp text primary key,
  platform text not null check (platform in ('android', 'web')),
  versi text not null,
  keterangan text,
  terakhir_aktif timestamptz not null default now(),
  diperbarui_oleh uuid references auth.users (id) default auth.uid()
);

drop trigger if exists versi_aplikasi_updated_at on public.versi_aplikasi;
create trigger versi_aplikasi_updated_at before update on public.versi_aplikasi
  for each row execute function public.set_updated_at();

alter table public.versi_aplikasi enable row level security;
alter table public.perangkat enable row level security;

drop policy if exists versi_admin on public.versi_aplikasi;
create policy versi_admin on public.versi_aplikasi
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists perangkat_admin on public.perangkat;
create policy perangkat_admin on public.perangkat
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
