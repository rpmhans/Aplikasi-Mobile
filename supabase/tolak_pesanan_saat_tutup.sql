-- OPSIONAL tapi disarankan: server menolak pesanan baru kalau stan tutup,
-- jadi aturan tidak bisa dilewati lewat aplikasi lain.
-- Jalankan SETELAH jadwal_mingguan.sql. Zona waktu: Asia/Jakarta (WIB).
-- Anggapan: id_canteen bertipe uuid. Kalau text, ganti p_canteen uuid -> text.

create or replace function public.stan_buka_sekarang(p_canteen uuid)
returns boolean
language plpgsql
stable
as $$
declare
  c record;
  sekarang timestamp := (now() at time zone 'Asia/Jakarta');
  n int := extract(hour from (now() at time zone 'Asia/Jakarta'))::int * 60
         + extract(minute from (now() at time zone 'Asia/Jakarta'))::int;
  hari int := extract(isodow from (now() at time zone 'Asia/Jakarta'))::int - 1; -- Senin = 0
  kemarin int := (extract(isodow from (now() at time zone 'Asia/Jakarta'))::int + 5) % 7;
  h jsonb;
  k jsonb;
  b int;
  t int;
begin
  select is_open, jam_buka, jam_tutup, jadwal_mingguan
    into c
    from public.canteens
   where id_canteen = p_canteen;

  if not found then return false; end if;
  if c.is_open is not true then return false; end if;

  -- Tanpa jadwal per hari: pakai jam_buka / jam_tutup
  if c.jadwal_mingguan is null
     or jsonb_typeof(c.jadwal_mingguan) <> 'array'
     or jsonb_array_length(c.jadwal_mingguan) <> 7 then
    if c.jam_buka is null or c.jam_tutup is null then return true; end if;
    b := extract(hour from c.jam_buka)::int * 60 + extract(minute from c.jam_buka)::int;
    t := extract(hour from c.jam_tutup)::int * 60 + extract(minute from c.jam_tutup)::int;
    if b = t then return true; end if;               -- 24 jam
    if b < t then return n >= b and n < t; end if;
    return n >= b or n < t;                          -- lewat tengah malam
  end if;

  -- Hari ini
  h := c.jadwal_mingguan -> hari;
  if coalesce((h ->> 'buka')::boolean, true) then
    b := split_part(h ->> 'dari', '.', 1)::int * 60 + split_part(h ->> 'dari', '.', 2)::int;
    t := split_part(h ->> 'sampai', '.', 1)::int * 60 + split_part(h ->> 'sampai', '.', 2)::int;
    if b = t then return true; end if;
    if b < t then
      if n >= b and n < t then return true; end if;
    else
      if n >= b then return true; end if;
    end if;
  end if;

  -- Sisa jadwal kemarin yang lewat tengah malam
  k := c.jadwal_mingguan -> kemarin;
  if coalesce((k ->> 'buka')::boolean, true) then
    b := split_part(k ->> 'dari', '.', 1)::int * 60 + split_part(k ->> 'dari', '.', 2)::int;
    t := split_part(k ->> 'sampai', '.', 1)::int * 60 + split_part(k ->> 'sampai', '.', 2)::int;
    if b > t and n < t then return true; end if;
  end if;

  return false;
end;
$$;

create or replace function public.tolak_pesanan_stan_tutup()
returns trigger
language plpgsql
as $$
begin
  if not public.stan_buka_sekarang(new.id_canteen) then
    raise exception 'Stan sedang tutup' using errcode = 'P0001';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_tolak_pesanan_stan_tutup on public.orders;
create trigger trg_tolak_pesanan_stan_tutup
  before insert on public.orders
  for each row execute function public.tolak_pesanan_stan_tutup();
