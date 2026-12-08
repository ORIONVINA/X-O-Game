-- XO Game → Supabase
-- Dán toàn bộ file này vào Supabase: SQL Editor → New query → Run. Chạy lại nhiều lần cũng không sao (không mất data).
-- Game KHÔNG được đọc hay ghi thẳng vào bảng. Nó chỉ được gọi các hàm ở cuối file:
--   ghi() và bang_vang_hom_nay() cho game; bao_cao() cho trang báo cáo (cần mật khẩu).
-- Sau khi chạy file này lần đầu, đặt mật khẩu xem báo cáo bằng lệnh ở cuối file (đoạn "ĐẶT MẬT KHẨU").

create table if not exists public.khao_sat (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  rid text unique,            -- mã của từng dòng, để gửi lại không bị trùng
  uid text, src text, team text, device text,
  age text, gender text, rate_x text, rate_o text
);
create table if not exists public.van_dau (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  rid text unique,
  uid text, src text, team text, device text,
  mode text, arena text, size text, result text, winner text,
  moves int, seconds int, plays int, streak int,
  sid text                    -- mã lượt vào game (mỗi lần mở trang một mã)
);
create table if not exists public.su_kien (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  rid text unique,
  uid text, src text, team text, device text,
  event text, role text,
  sid text,                   -- mã lượt vào game
  seconds int                 -- với sự kiện 'phien': số giây đã ở trong game
);
-- Cập nhật bảng đã có từ trước (an toàn khi chạy lại)
alter table public.van_dau add column if not exists sid text;
alter table public.su_kien add column if not exists sid text;
alter table public.su_kien add column if not exists seconds int;
-- Bảng vàng: mỗi ngày (giờ Việt Nam) một dòng, số trận thắng của mỗi phe
create table if not exists public.bang_vang (
  ngay date primary key,
  x int not null default 0,
  o int not null default 0
);
create index if not exists van_dau_created_at on public.van_dau (created_at);
create index if not exists khao_sat_created_at on public.khao_sat (created_at);
create index if not exists su_kien_created_at on public.su_kien (created_at);

-- Khóa các bảng: người ngoài không đọc, không sửa, không xóa được
alter table public.khao_sat  enable row level security;
alter table public.van_dau   enable row level security;
alter table public.su_kien   enable row level security;
alter table public.bang_vang enable row level security;

-- Chuyển chữ thành số an toàn (rỗng hoặc sai thì để trống)
create or replace function public.so_(t text) returns int language sql immutable as $$
  select case when t ~ '^[0-9]{1,7}$' then t::int else null end
$$;

-- Game gọi hàm này để gửi một loạt sự kiện. Trả về 'ok' khi đã lưu xong.
create or replace function public.ghi(rows jsonb) returns text
language plpgsql security definer set search_path = public as $$
declare
  r jsonb; n int; ax int := 0; ao int := 0;
  d date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if rows is null or jsonb_typeof(rows) <> 'array' then return 'bad'; end if;
  for r in select value from jsonb_array_elements(rows) limit 200 loop
    if r->>'event' = 'khao_sat' then
      insert into khao_sat (rid, uid, src, team, device, age, gender, rate_x, rate_o)
      values (left(r->>'rid',60), left(r->>'uid',40), left(r->>'src',100), left(r->>'team',2), left(r->>'device',20),
              left(r->>'age',10), left(r->>'gender',10), left(r->>'rateX',12), left(r->>'rateO',12))
      on conflict (rid) do nothing;
    elsif r->>'event' = 'van_dau' then
      insert into van_dau (rid, uid, src, team, device, mode, arena, size, result, winner, moves, seconds, plays, streak, sid)
      values (left(r->>'rid',60), left(r->>'uid',40), left(r->>'src',100), left(r->>'team',2), left(r->>'device',20),
              left(r->>'mode',20), left(r->>'arena',20), left(r->>'size',20), left(r->>'result',10), left(r->>'winner',2),
              so_(r->>'moves'), so_(r->>'seconds'), so_(r->>'plays'), so_(r->>'streak'), left(r->>'sid',40))
      on conflict (rid) do nothing;
      get diagnostics n = row_count;                       -- chỉ cộng bảng vàng khi dòng thật sự mới
      if n > 0 and r->>'result' = 'win' then
        if r->>'team' = 'X' then ax := ax + 1; elsif r->>'team' = 'O' then ao := ao + 1; end if;
      end if;
    else
      insert into su_kien (rid, uid, src, team, device, event, role, sid, seconds)
      values (left(r->>'rid',60), left(r->>'uid',40), left(r->>'src',100), left(r->>'team',2), left(r->>'device',20),
              left(r->>'event',30), left(r->>'role',30), left(r->>'sid',40), so_(r->>'seconds'))
      on conflict (rid) do nothing;
    end if;
  end loop;
  if ax + ao > 0 then
    insert into bang_vang (ngay, x, o) values (d, ax, ao)
    on conflict (ngay) do update set x = bang_vang.x + excluded.x, o = bang_vang.o + excluded.o;
  end if;
  return 'ok';
end $$;

-- Game gọi hàm này để lấy số trận thắng hôm nay của hai phe: {"X": 12, "O": 9}
create or replace function public.bang_vang_hom_nay() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object('X', coalesce(max(x), 0), 'O', coalesce(max(o), 0))
  from bang_vang where ngay = (now() at time zone 'Asia/Ho_Chi_Minh')::date
$$;

revoke all on function public.ghi(jsonb) from public;
revoke all on function public.bang_vang_hom_nay() from public;
grant execute on function public.ghi(jsonb) to anon, authenticated;
grant execute on function public.bang_vang_hom_nay() to anon, authenticated;


-- =====================================================================
-- BÁO CÁO (trang bao-cao/ trên link game gọi hàm bao_cao, cần mật khẩu)
-- =====================================================================
create table if not exists public.bao_cao_khoa (
  id int primary key default 1 check (id = 1),
  muoi text not null,          -- chuỗi ngẫu nhiên trộn vào mật khẩu
  bam text not null            -- mật khẩu đã băm, không lưu mật khẩu thật
);
create table if not exists public.bao_cao_thu (          -- ghi lại các lần nhập sai mật khẩu để chặn đoán mò
  id bigint generated always as identity primary key,
  luc timestamptz not null default now()
);
alter table public.bao_cao_khoa enable row level security;
alter table public.bao_cao_thu  enable row level security;

-- Đặt hoặc đổi mật khẩu xem báo cáo. Chỉ chạy được từ SQL Editor của bạn, game và người ngoài không gọi được.
create or replace function public.dat_mat_khau_bao_cao(mk text) returns text
language plpgsql security definer set search_path = public as $$
declare m text := md5(random()::text || clock_timestamp()::text);
begin
  if mk is null or length(mk) < 8 then raise exception 'Mật khẩu cần ít nhất 8 ký tự'; end if;
  insert into bao_cao_khoa (id, muoi, bam) values (1, m, encode(sha256(convert_to(m || mk, 'UTF8')), 'hex'))
  on conflict (id) do update set muoi = excluded.muoi, bam = excluded.bam;
  delete from bao_cao_thu;
  return 'ok';
end $$;

-- Mọi dấu vết của một người: mở trang (chỉ có từ khi game ghi lượt vào), chơi ván, trả lời khảo sát.
-- Người đã chơi hay trả lời khảo sát chắc chắn đã mở trang, nên được tính là đã vào game kể cả khi lúc đó game chưa ghi lượt mở trang.
create or replace function public.da_thay_() returns table(uid text, created_at timestamptz)
language sql stable security definer set search_path = public as $$
  select uid, created_at from su_kien  where event = 'vao_game' and coalesce(uid,'') <> ''
  union all select uid, created_at from van_dau   where coalesce(uid,'') <> ''
  union all select uid, created_at from khao_sat  where coalesce(uid,'') <> ''
$$;
revoke all on function public.da_thay_() from public, anon, authenticated;

-- tu: chỉ tính từ ngày này trở đi (giờ Việt Nam), để trống là tính từ đầu.
create or replace function public.bao_cao(mat_khau text, tu date default null) returns json
language plpgsql security definer set search_path = public as $$
declare
  k record; thu int; kq json;
  tz text := 'Asia/Ho_Chi_Minh';
  hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  t0 timestamptz;
  d0 date;
  j_tong json; j_ngay json; j_gio json; j_nguon json; j_thietbi json; j_teaser json; j_matran json;
  j_diem json; j_tuoi json; j_gan json; j_quay json; j_mucdo json; j_sanban json; j_phe json;
begin
  select * into k from bao_cao_khoa where id = 1;
  if not found then return json_build_object('loi', 'chua_dat_mat_khau'); end if;
  delete from bao_cao_thu where luc < now() - interval '1 day';
  select count(*) into thu from bao_cao_thu where luc > now() - interval '15 minutes';
  if thu >= 30 then return json_build_object('loi', 'khoa'); end if;
  if mat_khau is null or encode(sha256(convert_to(k.muoi || mat_khau, 'UTF8')), 'hex') <> k.bam then
    insert into bao_cao_thu default values;
    return json_build_object('loi', 'sai_mat_khau');
  end if;

  t0 := (coalesce(tu, date '2000-01-01')::timestamp at time zone tz);
  d0 := greatest(coalesce(tu, hom - 29), hom - 29);          -- biểu đồ theo ngày: tối đa 30 ngày gần nhất

  -- 1. Tổng quan
  select json_build_object(
    'luot_vao',   (select count(*) from su_kien where event = 'vao_game' and created_at >= t0),
    'nguoi_vao',  (select count(distinct uid) from public.da_thay_() where created_at >= t0),
    'nguoi_moi',  (select count(*) from (select uid, min(created_at) as f from public.da_thay_() group by uid) x where f >= t0),   -- lần đầu thấy nằm trong khoảng đang xem
    'luot_quay_lai', (select count(*) from su_kien where event = 'vao_game' and role = 'quay_lai' and created_at >= t0),
    'nguoi_choi', (select count(distinct uid) from van_dau where created_at >= t0 and coalesce(uid,'') <> ''),
    'so_van',     (select count(*) from van_dau where created_at >= t0),
    'tra_loi_khao_sat', (select count(*) from khao_sat where created_at >= t0),
    'tb_phien_giay', (select round(avg(s)) from (select least(max(seconds), 3600) s from su_kien
                       where event = 'phien' and sid is not null and seconds > 0 and created_at >= t0 group by sid) x),
    'trung_vi_phien_giay', (select round(percentile_cont(0.5) within group (order by s)::numeric) from (select least(max(seconds), 3600) s from su_kien
                       where event = 'phien' and sid is not null and seconds > 0 and created_at >= t0 group by sid) x),
    'so_phien_do_duoc', (select count(distinct sid) from su_kien where event = 'phien' and sid is not null and seconds > 0 and created_at >= t0),
    'tb_giay_choi_moi_nguoi', (select round(avg(t)) from (select sum(least(coalesce(seconds,0), 1800)) t from van_dau
                       where created_at >= t0 and coalesce(uid,'') <> '' group by uid) x),
    'tb_van_moi_nguoi', (select round(avg(n)::numeric, 1) from (select count(*) n from van_dau
                       where created_at >= t0 and coalesce(uid,'') <> '' group by uid) x),
    'nguoi_choi_tu_3_van', (select count(*) from (select uid from van_dau where created_at >= t0 and coalesce(uid,'') <> '' group by uid having count(*) >= 3) x)
  ) into j_tong;

  -- 2. Theo ngày (30 ngày gần nhất) và theo giờ (24 giờ gần nhất), giờ Việt Nam
  with s as materialized (select (created_at at time zone tz)::date as d, count(distinct uid) as n from public.da_thay_() group by 1)
  select json_agg(json_build_object('ngay', to_char(g.d, 'YYYY-MM-DD'),
      'nguoi_vao', coalesce((select n from s where s.d = g.d), 0),
      'nguoi_choi', (select count(distinct uid) from van_dau where (created_at at time zone tz)::date = g.d and coalesce(uid,'') <> ''),
      'so_van', (select count(*) from van_dau where (created_at at time zone tz)::date = g.d)) order by g.d)
    into j_ngay from generate_series(d0, hom, interval '1 day') as g(d);
  with sh as materialized (select date_trunc('hour', created_at at time zone tz) as hr, count(distinct uid) as n from public.da_thay_() group by 1)
  select json_agg(json_build_object('gio', to_char(h.t, 'DD/MM HH24"h"'),
      'nguoi_vao', coalesce((select n from sh where sh.hr = h.t), 0),
      'so_van', (select count(*) from van_dau where date_trunc('hour', created_at at time zone tz) = h.t)) order by h.t)
    into j_gio from generate_series(date_trunc('hour', now() at time zone tz) - interval '23 hours', date_trunc('hour', now() at time zone tz), interval '1 hour') as h(t);

  -- 3. Nguồn vào (mỗi lượt vào ghi nguồn của chính lượt đó: ?src=... trên link, hoặc trang giới thiệu, hoặc direct)
  select json_agg(x) into j_nguon from (select lower(coalesce(nullif(src,''),'direct')) as nguon, count(distinct uid) as nguoi, count(*) as luot
    from su_kien where event = 'vao_game' and created_at >= t0 group by 1 order by 2 desc, 3 desc limit 12) x;
  select json_agg(x) into j_thietbi from (select coalesce(nullif(device,''),'khac') as thiet_bi, count(distinct uid) as nguoi
    from su_kien where event = 'vao_game' and created_at >= t0 group by 1 order by 2 desc) x;

  -- 4. Teaser: xem hết / bỏ qua / vào qua link mời / rời giữa chừng
  select json_build_object(
    'xem_het',  (select count(*) from su_kien where event = 'mo_dau' and role = 'xem_het' and created_at >= t0),
    'bo_qua',   (select count(*) from su_kien where event = 'mo_dau' and role = 'bo_qua' and created_at >= t0),
    'link_moi', (select count(*) from su_kien where event = 'mo_dau' and role = 'link_moi' and created_at >= t0),
    'roi_giua_chung', (select count(distinct v.sid) from su_kien v where v.event = 'vao_game' and v.sid is not null and v.created_at >= t0
                        and not exists (select 1 from su_kien m where m.event = 'mo_dau' and m.sid = v.sid)),
    'phien_vao', (select count(distinct sid) from su_kien where event = 'vao_game' and sid is not null and created_at >= t0)
  ) into j_teaser;

  -- 5. Khảo sát: ma trận giới tính x tuổi, điểm Tayo X / Tayo O
  select json_agg(x) into j_matran from (select coalesce(age,'?') as tuoi, coalesce(gender,'?') as gioi, count(*) as n
    from khao_sat where created_at >= t0 group by 1, 2) x;
  select json_build_object(
    'x', json_build_object(
        'n', count(*) filter (where rate_x ~ '^[1-5]$'), 'chua_thu', count(*) filter (where rate_x = 'chưa thử'),
        'tb', round(avg(rate_x::numeric) filter (where rate_x ~ '^[1-5]$'), 2),
        'phan_bo', json_build_array(count(*) filter (where rate_x = '1'), count(*) filter (where rate_x = '2'), count(*) filter (where rate_x = '3'),
                                    count(*) filter (where rate_x = '4'), count(*) filter (where rate_x = '5'))),
    'o', json_build_object(
        'n', count(*) filter (where rate_o ~ '^[1-5]$'), 'chua_thu', count(*) filter (where rate_o = 'chưa thử'),
        'tb', round(avg(rate_o::numeric) filter (where rate_o ~ '^[1-5]$'), 2),
        'phan_bo', json_build_array(count(*) filter (where rate_o = '1'), count(*) filter (where rate_o = '2'), count(*) filter (where rate_o = '3'),
                                    count(*) filter (where rate_o = '4'), count(*) filter (where rate_o = '5')))
  ) into j_diem from khao_sat where created_at >= t0;
  select json_agg(x) into j_tuoi from (select coalesce(age,'?') as tuoi, count(*) as n,
      round(avg(rate_x::numeric) filter (where rate_x ~ '^[1-5]$'), 2) as tb_x, round(avg(rate_o::numeric) filter (where rate_o ~ '^[1-5]$'), 2) as tb_o
    from khao_sat where created_at >= t0 group by 1) x;

  -- 6. Quay lại: một "người" là một trình duyệt trên một thiết bị. Hoạt động = mở game hoặc chơi ván.
  with hd as (
    select distinct uid, (created_at at time zone tz)::date as d from public.da_thay_() where created_at >= t0
  ), dau as (select uid, min(d) as f, count(distinct d) as so_ngay from hd group by uid)
  select json_build_object(
    'tong_nguoi', (select count(*) from dau),
    'nhieu_ngay', (select count(*) from dau where so_ngay >= 2),
    'd1_mau',  (select count(*) from dau where f <= hom - 1),
    'd1',      (select count(*) from dau where f <= hom - 1 and exists (select 1 from hd where hd.uid = dau.uid and hd.d = dau.f + 1)),
    'd7_mau',  (select count(*) from dau where f <= hom - 7),
    'd7',      (select count(*) from dau where f <= hom - 7 and exists (select 1 from hd where hd.uid = dau.uid and hd.d between dau.f + 1 and dau.f + 7))
  ) into j_quay;

  -- 7. Cân bằng thắng thua theo mức độ máy, theo sân và bàn cờ
  select json_agg(x) into j_mucdo from (select mode as muc, count(*) as van, count(*) filter (where result = 'win') as thang
    from van_dau where mode like 'may\_%' and created_at >= t0 group by mode order by mode) x;
  select json_agg(x) into j_sanban from (select arena as san, size as ban, count(*) as van, count(*) filter (where result = 'win') as thang
    from van_dau where mode like 'may\_%' and created_at >= t0 group by arena, size order by van desc limit 12) x;
  select json_agg(x) into j_phe from (select team as phe, count(distinct uid) as nguoi, count(*) as van, count(*) filter (where result = 'win') as thang
    from van_dau where team in ('X','O') and created_at >= t0 group by team order by team) x;

  select json_build_object('cap_nhat', now(), 'tu', tu, 'vao_game_tu', (select min(created_at) from su_kien where event = 'vao_game'), 'hom_nay', hom, 'tong', j_tong, 'ngay', coalesce(j_ngay, '[]'::json), 'gio', coalesce(j_gio, '[]'::json),
    'nguon', coalesce(j_nguon, '[]'::json), 'thiet_bi', coalesce(j_thietbi, '[]'::json), 'teaser', j_teaser,
    'ma_tran', coalesce(j_matran, '[]'::json), 'diem', j_diem, 'diem_theo_tuoi', coalesce(j_tuoi, '[]'::json),
    'quay_lai', j_quay, 'muc_do', coalesce(j_mucdo, '[]'::json), 'san_ban', coalesce(j_sanban, '[]'::json), 'phe', coalesce(j_phe, '[]'::json)) into kq;
  return kq;
end $$;

-- Hai hàm quản trị chỉ chạy từ SQL Editor; trang báo cáo chỉ gọi được bao_cao() và phải đúng mật khẩu
revoke all on function public.dat_mat_khau_bao_cao(text) from public, anon, authenticated;
revoke all on function public.bao_cao(text, date) from public;
grant execute on function public.bao_cao(text, date) to anon, authenticated;


-- =====================================================================
-- ĐẶT MẬT KHẨU XEM BÁO CÁO (làm một lần, rồi chạy lại khi muốn đổi)
-- Xóa dấu -- ở đầu dòng dưới, thay chữ trong ngoặc kép bằng mật khẩu bạn muốn (ít nhất 8 ký tự, nên dài hơn), rồi bấm Run riêng dòng đó.
-- =====================================================================
-- select public.dat_mat_khau_bao_cao('THAY-BANG-MAT-KHAU-CUA-BAN');
