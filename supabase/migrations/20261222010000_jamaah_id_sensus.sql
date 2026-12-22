-- ID jamaah dari aplikasi sensus (EasySabil), untuk mencocokkan impor ulang.
alter table public.jamaah add column if not exists id_sensus text;
create unique index if not exists jamaah_id_sensus_key on public.jamaah (id_sensus);
