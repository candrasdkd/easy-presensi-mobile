-- Asal sampel wajah: 'daftar' (pendaftaran) atau 'otomatis' (dipelajari
-- dari scan absensi yang sangat yakin; maksimal 5 per jamaah, diganti bergilir).
alter table public.wajah
  add column if not exists sumber text not null default 'daftar';

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'wajah_sumber_check'
  ) then
    alter table public.wajah
      add constraint wajah_sumber_check check (sumber in ('daftar', 'otomatis'));
  end if;
end $$;
