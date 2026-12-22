-- Tahap 5: stempel waktu server untuk sesi & absensi, supaya HP hanya
-- mengunduh yang berubah sejak sinkron terakhir.
alter table public.sesi    add column if not exists updated_at timestamptz not null default now();
alter table public.absensi add column if not exists updated_at timestamptz not null default now();

drop trigger if exists sesi_updated_at on public.sesi;
create trigger sesi_updated_at before insert or update on public.sesi
  for each row execute function public.set_updated_at();

drop trigger if exists absensi_updated_at on public.absensi;
create trigger absensi_updated_at before insert or update on public.absensi
  for each row execute function public.set_updated_at();

create index if not exists sesi_updated_at_idx    on public.sesi (updated_at);
create index if not exists absensi_updated_at_idx on public.absensi (updated_at);
