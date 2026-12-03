CREATE OR REPLACE FUNCTION public._assert_role(p_role text)
 RETURNS uuid
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_ok  boolean;
begin
  if v_uid is null then
    raise exception 'Silakan login terlebih dahulu.' using errcode = '28000';
  end if;

  select exists (
    select 1 from public.users u
     where u.id_user = v_uid
       and u.role = p_role
       -- tenant, kurir, dan admin wajib terverifikasi; pembeli tidak
       and (p_role = 'pembeli' or u.is_verified is true)
  ) into v_ok;

  if not v_ok then
    raise exception 'Akses ditolak: akun belum terverifikasi atau bukan peran %.', p_role
      using errcode = '42501';
  end if;

  return v_uid;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.admin_verify_user(p_user_id uuid, p_approve boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  c_canteen_ok constant text := 'terverifikasi';  -- samakan dengan checkout.sql
  v_admin uuid := public._assert_role('admin');
  v_role  text;
begin
  update public.users
     set is_verified = coalesce(p_approve, true)
   where id_user = p_user_id and role in ('tenant', 'kurir')
  returning role into v_role;

  if not found then
    raise exception 'Akun tenant/kurir tidak ditemukan.' using errcode = 'P0002';
  end if;

  if v_role = 'tenant' then
    update public.canteens
       set status_verifikasi = case when coalesce(p_approve, true) then c_canteen_ok else 'ditolak' end
     where id_owner = p_user_id;
  end if;

  return jsonb_build_object('user_id', p_user_id, 'role', v_role,
                            'is_verified', coalesce(p_approve, true));
end;
$function$
;

CREATE OR REPLACE FUNCTION public.batalkan_pesanan(p_id_order uuid, p_alasan text DEFAULT 'Dibatalkan oleh pembeli'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid   uuid := auth.uid();
  v_order public.orders%rowtype;
begin
  if v_uid is null then
    raise exception 'Silakan login terlebih dahulu.' using errcode = '28000';
  end if;

  select * into v_order
    from public.orders
   where id_order = p_id_order
   for update;

  -- pesan yang sama untuk "tidak ada" dan "bukan milikmu",
  -- supaya orang lain tidak bisa menebak id pesanan
  if not found or v_order.id_buyer is distinct from v_uid then
    raise exception 'Pesanan tidak ditemukan.' using errcode = 'P0002';
  end if;

  if v_order.status <> 'menunggu_konfirmasi' then
    raise exception 'Pesanan tidak dapat dibatalkan karena sudah diproses.'
      using errcode = '22023';
  end if;

  update public.orders set status = 'dibatalkan' where id_order = p_id_order;

  insert into public.order_status_logs (id_order, status, changed_by, alasan)
  values (p_id_order, 'dibatalkan', v_uid, nullif(trim(p_alasan), ''));

  update public.payments set status = 'dibatalkan' where id_order = p_id_order;

  return jsonb_build_object(
    'success', true,
    'id_order', p_id_order,
    'status', 'dibatalkan',
    'alasan', p_alasan
  );
end;
$function$
;

CREATE OR REPLACE FUNCTION public.checkout(p_canteen_id uuid, p_items jsonb, p_delivery_type text, p_drop_point_id uuid DEFAULT NULL::uuid, p_catatan_lokasi text DEFAULT NULL::text, p_payment_method text DEFAULT 'tunai'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  -- Konfigurasi (ubah di sini kalau skema asli beda)
  c_role_buyer      constant text := 'pembeli';
  c_canteen_ok      constant text := 'verified';
  c_stock_ready     constant text := 'ada';
  c_type_delivery   constant text := 'diantar_kurir';
  c_type_pickup     constant text := 'ambil_sendiri';
  c_status_new      constant text := 'menunggu_konfirmasi';
  c_pay_status_new  constant text := 'pending';
  c_flat_fee        constant int  := 3000;   -- ongkir flat, dihitung di server
  c_max_items       constant int  := 20;     -- maksimum jenis menu per pesanan
  c_max_qty         constant int  := 20;     -- maksimum qty per menu

  v_uid         uuid := auth.uid();
  v_is_buyer    boolean;
  v_canteen     record;
  v_requested   int;
  v_found       int;
  v_subtotal    int;
  v_fee         int;
  v_total       int;
  v_order_id    uuid;
  v_items       jsonb;
begin
  -- 1. Autentikasi dan peran
  if v_uid is null then
    raise exception 'Silakan login terlebih dahulu.' using errcode = '28000';
  end if;

  select exists (
    select 1 from public.users u
    where u.id_user = v_uid and u.role = c_role_buyer
  ) into v_is_buyer;

  if not v_is_buyer then
    raise exception 'Hanya pembeli yang dapat membuat pesanan.' using errcode = '42501';
  end if;

  -- 2. Validasi parameter dasar
  if p_delivery_type not in (c_type_delivery, c_type_pickup) then
    raise exception 'Tipe pengiriman tidak valid.' using errcode = '22023';
  end if;

  if p_payment_method is distinct from 'tunai' then
    raise exception 'Metode pembayaran belum didukung.' using errcode = '22023';
  end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array'
     or jsonb_array_length(p_items) = 0 then
    raise exception 'Keranjang kosong.' using errcode = '22023';
  end if;

  -- 3. Stan harus ada, terverifikasi, dan sedang buka
  select c.id_canteen, c.is_open, c.status_verifikasi
    into v_canteen
    from public.canteens c
   where c.id_canteen = p_canteen_id;

  if not found then
    raise exception 'Stan tidak ditemukan.' using errcode = 'P0002';
  end if;
  if v_canteen.status_verifikasi is distinct from c_canteen_ok then
    raise exception 'Stan belum terverifikasi.' using errcode = '22023';
  end if;
  if v_canteen.is_open is not true then
    raise exception 'Stan sedang tutup.' using errcode = '22023';
  end if;

  -- 4. Drop point (hanya untuk antar)
  if p_delivery_type = c_type_delivery then
    if p_drop_point_id is null or not exists (
         select 1 from public.drop_points d
          where d.id_drop_point = p_drop_point_id and d.is_active
       ) then
      raise exception 'Titik antar tidak valid.' using errcode = '22023';
    end if;
    v_fee := c_flat_fee;
  else
    p_drop_point_id  := null;
    p_catatan_lokasi := null;
    v_fee := 0;
  end if;

  -- 5. Validasi bentuk item, lalu gabungkan (menu yang sama dijumlahkan)
  if exists (
       select 1
         from jsonb_to_recordset(p_items) as x(menu_id uuid, qty int, catatan text)
        where x.menu_id is null or x.qty is null or x.qty < 1
     ) then
    raise exception 'Data item tidak valid.' using errcode = '22023';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'menu_id', g.menu_id, 'qty', g.qty, 'catatan', g.catatan)), '[]'::jsonb),
         count(*)
    into v_items, v_requested
    from (
      select x.menu_id,
             sum(x.qty)::int                         as qty,
             max(nullif(trim(x.catatan), ''))        as catatan
        from jsonb_to_recordset(p_items) as x(menu_id uuid, qty int, catatan text)
       group by x.menu_id
    ) g;

  if v_requested > c_max_items then
    raise exception 'Maksimal % jenis menu per pesanan.', c_max_items using errcode = '22023';
  end if;

  if exists (
       select 1 from jsonb_to_recordset(v_items) as i(menu_id uuid, qty int, catatan text)
        where i.qty > c_max_qty
     ) then
    raise exception 'Jumlah per menu maksimal % porsi.', c_max_qty using errcode = '22023';
  end if;

  -- 6. Semua menu harus milik stan ini, aktif, dan tersedia
  select count(*) into v_found
    from jsonb_to_recordset(v_items) as i(menu_id uuid, qty int, catatan text)
    join public.menus m on m.id_menu = i.menu_id
   where m.id_canteen = p_canteen_id
     and m.is_active
     and m.stok_status = c_stock_ready;

  if v_found <> v_requested then
    raise exception 'Ada menu yang tidak tersedia atau bukan milik stan ini.'
      using errcode = '22023';
  end if;

  -- 7. Hitung harga di server (harga dari tabel menus, bukan dari aplikasi)
  select sum(m.harga * i.qty)::int
    into v_subtotal
    from jsonb_to_recordset(v_items) as i(menu_id uuid, qty int, catatan text)
    join public.menus m on m.id_menu = i.menu_id;

  v_total := v_subtotal + v_fee;

  -- 8. Tulis semuanya dalam satu transaksi (fungsi ini sudah atomik)
  insert into public.orders (
    id_buyer, id_canteen, id_drop_point, catatan_lokasi,
    delivery_type, status, subtotal, delivery_fee, total_price, payment_method
  ) values (
    v_uid, p_canteen_id, p_drop_point_id, nullif(trim(p_catatan_lokasi), ''),
    p_delivery_type, c_status_new, v_subtotal, v_fee, v_total, p_payment_method
  )
  returning id_order into v_order_id;

  insert into public.order_details (
    id_order, id_menu, nama_menu_snapshot, harga_snapshot, qty, subtotal, catatan
  )
  select v_order_id, m.id_menu, m.nama_menu, m.harga, i.qty, m.harga * i.qty, i.catatan
    from jsonb_to_recordset(v_items) as i(menu_id uuid, qty int, catatan text)
    join public.menus m on m.id_menu = i.menu_id;

  insert into public.payments (id_order, metode, status)
  values (v_order_id, p_payment_method, c_pay_status_new);

  insert into public.order_status_logs (id_order, status, changed_by, alasan)
  values (v_order_id, c_status_new, v_uid, null);

  return jsonb_build_object(
    'order_id',      v_order_id,
    'status',        c_status_new,
    'delivery_type', p_delivery_type,
    'subtotal',      v_subtotal,
    'delivery_fee',  v_fee,
    'total',         v_total
  );
end;
$function$
;

CREATE OR REPLACE FUNCTION public.courier_mark_delivered(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid    uuid := public._assert_role('kurir');
  v_fee    int;
  v_total  int;
  v_wallet uuid;
  v_saldo  int;
begin
  update public.orders
     set status = 'selesai'
   where id_order = p_order_id and id_courier = v_uid and status = 'mengantar'
  returning delivery_fee, total_price into v_fee, v_total;

  if not found then
    raise exception 'Job tidak ditemukan atau belum dalam pengantaran.' using errcode = 'P0002';
  end if;

  update public.payments set status = 'lunas', paid_at = now()
   where id_order = p_order_id;

  -- dompet dibuat otomatis kalau belum ada, lalu komisi ditambahkan
  insert into public.courier_wallets (id_courier) values (v_uid)
  on conflict (id_courier) do nothing;

  update public.courier_wallets
     set saldo = saldo + v_fee
   where id_courier = v_uid
  returning id_wallet, saldo into v_wallet, v_saldo;

  insert into public.wallet_transactions (id_wallet, id_order, tipe, jumlah)
  values (v_wallet, p_order_id, 'komisi', v_fee);

  insert into public.order_status_logs (id_order, status, changed_by)
  values (p_order_id, 'selesai', v_uid);

  return jsonb_build_object(
    'order_id',    p_order_id,
    'status',      'selesai',
    'komisi',      v_fee,
    'tagih_tunai', v_total,
    'saldo',       v_saldo
  );
end;
$function$
;

CREATE OR REPLACE FUNCTION public.courier_mark_picked_up(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := public._assert_role('kurir');
begin
  update public.orders
     set status = 'mengantar'
   where id_order = p_order_id and id_courier = v_uid and status = 'diambil';

  if not found then
    raise exception 'Job tidak ditemukan atau bukan milik kamu.' using errcode = 'P0002';
  end if;

  insert into public.order_status_logs (id_order, status, changed_by)
  values (p_order_id, 'mengantar', v_uid);

  return jsonb_build_object('order_id', p_order_id, 'status', 'mengantar');
end;
$function$
;

CREATE OR REPLACE FUNCTION public.courier_request_payout(p_amount integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid    uuid := public._assert_role('kurir');
  v_wallet uuid;
  v_saldo  int;
begin
  if p_amount is null or p_amount <= 0 then
    raise exception 'Jumlah pencairan harus lebih dari 0.' using errcode = '22023';
  end if;

  -- potong saldo hanya kalau cukup (atomik)
  update public.courier_wallets
     set saldo = saldo - p_amount
   where id_courier = v_uid and saldo >= p_amount
  returning id_wallet, saldo into v_wallet, v_saldo;

  if not found then
    raise exception 'Saldo tidak cukup.' using errcode = '22023';
  end if;

  insert into public.wallet_transactions (id_wallet, tipe, jumlah)
  values (v_wallet, 'pencairan', p_amount);

  return jsonb_build_object('dicairkan', p_amount, 'saldo', v_saldo);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.courier_take_job(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := public._assert_role('kurir');
begin
  -- serialisasi per kurir supaya klik ganda tidak lolos cek job aktif
  perform pg_advisory_xact_lock(hashtext(v_uid::text));

  if exists (select 1 from public.orders
              where id_courier = v_uid and status in ('diambil', 'mengantar')) then
    raise exception 'Selesaikan job aktif dulu sebelum mengambil job baru.' using errcode = '22023';
  end if;

  -- UPDATE dengan syarat = hanya satu kurir yang bisa menang
  update public.orders
     set id_courier = v_uid, status = 'diambil'
   where id_order = p_order_id
     and status = 'menunggu_kurir'
     and id_courier is null
     and delivery_type = 'diantar_kurir';

  if not found then
    raise exception 'Job sudah diambil kurir lain atau tidak tersedia.' using errcode = 'P0002';
  end if;

  insert into public.order_status_logs (id_order, status, changed_by)
  values (p_order_id, 'diambil', v_uid);

  return jsonb_build_object('order_id', p_order_id, 'status', 'diambil');
end;
$function$
;

CREATE OR REPLACE FUNCTION public.submit_review(p_order_id uuid, p_rating_tenant integer, p_rating_kurir integer DEFAULT NULL::integer, p_komentar text DEFAULT NULL::text, p_menu_ratings jsonb DEFAULT '[]'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid   uuid := public._assert_role('pembeli');
  v_order record;
  v_kurir int;
begin
  select o.status, o.delivery_type into v_order
    from public.orders o
   where o.id_order = p_order_id and o.id_buyer = v_uid;

  if not found then
    raise exception 'Pesanan tidak ditemukan.' using errcode = 'P0002';
  end if;
  if v_order.status <> 'selesai' then
    raise exception 'Ulasan hanya bisa diberikan setelah pesanan selesai.' using errcode = '22023';
  end if;

  if p_rating_tenant is null or p_rating_tenant not between 1 and 5 then
    raise exception 'Rating stan harus 1 sampai 5.' using errcode = '22023';
  end if;

  if v_order.delivery_type = 'diantar_kurir' then
    if p_rating_kurir is null or p_rating_kurir not between 1 and 5 then
      raise exception 'Rating kurir harus 1 sampai 5.' using errcode = '22023';
    end if;
    v_kurir := p_rating_kurir;
  else
    v_kurir := null;  -- ambil sendiri: tidak ada kurir
  end if;

  if p_menu_ratings is null or jsonb_typeof(p_menu_ratings) <> 'array' then
    raise exception 'Format rating menu tidak valid.' using errcode = '22023';
  end if;
  if exists (
       select 1 from jsonb_to_recordset(p_menu_ratings) as r(menu_id uuid, rating int)
        where r.menu_id is null or r.rating is null or r.rating not between 1 and 5
     ) then
    raise exception 'Rating menu harus 1 sampai 5.' using errcode = '22023';
  end if;

  begin
    insert into public.reviews (id_order, rating_tenant, rating_kurir, komentar)
    values (p_order_id, p_rating_tenant, v_kurir, nullif(trim(p_komentar), ''));
  exception when unique_violation then
    raise exception 'Pesanan ini sudah diulas.' using errcode = '23505';
  end;

  update public.order_details d
     set rating_menu = r.rating
    from jsonb_to_recordset(p_menu_ratings) as r(menu_id uuid, rating int)
   where d.id_order = p_order_id and d.id_menu = r.menu_id;

  return jsonb_build_object('order_id', p_order_id, 'diulas', true);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.tenant_complete_pickup(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := public._assert_role('tenant');
begin
  update public.orders o
     set status = 'selesai'
   where o.id_order = p_order_id
     and o.status = 'siap_diambil'
     and o.delivery_type = 'ambil_sendiri'
     and exists (select 1 from public.canteens c
                  where c.id_canteen = o.id_canteen and c.id_owner = v_uid);

  if not found then
    raise exception 'Pesanan tidak ditemukan atau belum siap diambil.' using errcode = 'P0002';
  end if;

  update public.payments set status = 'lunas', paid_at = now()
   where id_order = p_order_id;

  insert into public.order_status_logs (id_order, status, changed_by)
  values (p_order_id, 'selesai', v_uid);

  return jsonb_build_object('order_id', p_order_id, 'status', 'selesai');
end;
$function$
;

CREATE OR REPLACE FUNCTION public.tenant_mark_ready(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := public._assert_role('tenant');
  v_new text;
begin
  update public.orders o
     set status = case when o.delivery_type = 'diantar_kurir'
                       then 'menunggu_kurir' else 'siap_diambil' end
   where o.id_order = p_order_id
     and o.status = 'diproses'
     and exists (select 1 from public.canteens c
                  where c.id_canteen = o.id_canteen and c.id_owner = v_uid)
  returning o.status into v_new;

  if not found then
    raise exception 'Pesanan tidak ditemukan atau belum berstatus diproses.' using errcode = 'P0002';
  end if;

  insert into public.order_status_logs (id_order, status, changed_by)
  values (p_order_id, v_new, v_uid);

  return jsonb_build_object('order_id', p_order_id, 'status', v_new);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.tenant_respond_order(p_order_id uuid, p_accept boolean, p_alasan text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_uid uuid := public._assert_role('tenant');
  v_new text;
begin
  if p_accept is null then
    raise exception 'Pilihan terima/tolak wajib diisi.' using errcode = '22023';
  end if;
  if not p_accept and nullif(trim(p_alasan), '') is null then
    raise exception 'Alasan penolakan wajib diisi.' using errcode = '22023';
  end if;

  v_new := case when p_accept then 'diproses' else 'ditolak' end;

  update public.orders o
     set status = v_new
   where o.id_order = p_order_id
     and o.status = 'menunggu_konfirmasi'
     and exists (select 1 from public.canteens c
                  where c.id_canteen = o.id_canteen and c.id_owner = v_uid);

  if not found then
    raise exception 'Pesanan tidak ditemukan atau sudah diproses.' using errcode = 'P0002';
  end if;

  insert into public.order_status_logs (id_order, status, changed_by, alasan)
  values (p_order_id, v_new, v_uid, case when p_accept then null else trim(p_alasan) end);

  return jsonb_build_object('order_id', p_order_id, 'status', v_new);
end;
$function$
;
