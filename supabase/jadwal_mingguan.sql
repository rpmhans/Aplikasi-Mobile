-- 1) Jadwal buka per hari (Senin..Minggu) untuk "Jam operasional".
--    Aplikasi tetap jalan tanpa kolom ini (jam sama setiap hari).
alter table public.canteens
  add column if not exists jadwal_mingguan jsonb;

-- Bentuk isi: array 7 elemen, Senin = indeks 0, contoh:
-- [{"buka": true, "dari": "07.00", "sampai": "16.00"}, ... 6 hari lain ...]
-- Kalau memakai GRANT per kolom, tambahkan:
-- grant update (jadwal_mingguan) on public.canteens to authenticated;

-- 2) Realtime untuk status stan: pembeli langsung melihat Tutup saat tenant
--    mematikan sakelar. Tanpa ini aplikasi tetap memperbarui tiap 15 detik.
do $$
begin
  alter publication supabase_realtime add table public.canteens;
exception
  when duplicate_object then null; -- sudah terdaftar
end $$;
