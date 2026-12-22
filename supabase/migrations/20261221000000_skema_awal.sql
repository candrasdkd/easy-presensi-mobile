-- Skema awal absensi pengajian.
-- Jalankan di Supabase: Dashboard > SQL Editor, atau `supabase db push`.

-- ---------- Admin ----------
-- Hanya user yang terdaftar di tabel ini yang boleh membaca/menulis data.
-- Akun dibuat manual di Dashboard > Authentication, lalu id-nya dimasukkan ke sini.
create table public.admin (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  nama       text not null,
  created_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.admin where user_id = auth.uid());
$$;

-- ---------- Data master ----------
create table public.jamaah (
  id               uuid primary key,
  kode             text unique,
  nama             text not null,
  jenis_kelamin    text,
  no_hp            text,
  setuju_biometrik boolean not null default false,
  deleted          boolean not null default false,
  updated_at       timestamptz not null default now()
);

create table public.wajah (
  id          uuid primary key,
  id_jamaah   uuid not null references public.jamaah(id) on delete cascade,
  embedding   real[] not null check (array_length(embedding, 1) = 192),
  versi_model text not null,
  deleted     boolean not null default false,
  updated_at  timestamptz not null default now()
);

create index wajah_id_jamaah_idx on public.wajah (id_jamaah);
create index jamaah_updated_at_idx on public.jamaah (updated_at);
create index wajah_updated_at_idx on public.wajah (updated_at);

-- updated_at selalu diisi jam server, supaya sinkron inkremental
-- (`updated_at > last_sync_at`) tidak bergantung pada jam HP.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger jamaah_updated_at before insert or update on public.jamaah
  for each row execute function public.set_updated_at();
create trigger wajah_updated_at before insert or update on public.wajah
  for each row execute function public.set_updated_at();

-- ---------- Rekap ----------
create table public.sesi (
  id               uuid primary key,
  tanggal          date not null,
  jam_buka         timestamptz not null,
  jam_tutup        timestamptz,
  dibuka_oleh      uuid references auth.users(id),
  id_hp            text not null,
  ditutup_otomatis boolean not null default false
);

create table public.absensi (
  id_jamaah uuid not null references public.jamaah(id),
  tanggal   date not null,
  id_sesi   uuid not null references public.sesi(id),
  jam_masuk timestamptz not null,
  cara      text not null check (cara in ('wajah', 'manual')),
  skor      real,
  id_hp     text not null,
  primary key (id_jamaah, tanggal)  -- kunci anti-duplikat antar-HP
);

create index absensi_tanggal_idx on public.absensi (tanggal);

-- ---------- Row Level Security ----------
alter table public.admin   enable row level security;
alter table public.jamaah  enable row level security;
alter table public.wajah   enable row level security;
alter table public.sesi    enable row level security;
alter table public.absensi enable row level security;

-- Admin hanya bisa melihat daftar admin; tambah/hapus admin lewat dashboard.
create policy admin_baca on public.admin
  for select to authenticated using (public.is_admin());

create policy jamaah_admin on public.jamaah
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy wajah_admin on public.wajah
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy sesi_admin on public.sesi
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy absensi_admin on public.absensi
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Role `anon` (tanpa login) sengaja tidak diberi policy apa pun: tidak ada akses.
