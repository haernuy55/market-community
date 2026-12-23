-- ============================================================
-- market-community : 공개 시장 리뷰 커뮤니티 스키마 + RLS
--   1) profiles            (닉네임·관리자 여부, 이메일 컬럼 없음)
--   2) handle_new_user()   (가입 시 익명 닉네임 자동 생성)
--   3) market_reviews      (누구나 읽는 공개 리뷰)
--   4) my_market_logs      (본인만 보는 비공개 방문 이력)
--   5) updated_at 자동 갱신 트리거
-- ============================================================

-- 0) 공통: updated_at 자동 갱신 함수
create or replace function public.set_updated_at()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- 1) profiles
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nickname text not null default '시장여행자' check (char_length(btrim(nickname)) between 1 and 24),
  is_admin boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists profiles_select_all on public.profiles;
create policy profiles_select_all on public.profiles
  for select using (true);

drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles
  for insert with check (auth.uid() = id and is_admin = false);

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update using (auth.uid() = id)
  with check (
    auth.uid() = id
    and is_admin = (select p.is_admin from public.profiles p where p.id = auth.uid())
  );

grant select on public.profiles to anon, authenticated;
grant insert, update on public.profiles to authenticated;
revoke insert, update, delete, truncate, references, trigger on public.profiles from anon;

-- 2) auth.users INSERT -> public.profiles 자동 생성
--    이메일 앞부분이 노출되지 않도록 '여행자-' + uuid 앞 6자 사용
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, nickname)
  values (new.id, '여행자-' || substr(new.id::text, 1, 6))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 3) market_reviews
create table if not exists public.market_reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  author_nickname text not null default '시장여행자' check (char_length(btrim(author_nickname)) between 1 and 24),
  market_name text not null check (char_length(btrim(market_name)) between 1 and 80),
  region text not null default '',
  visited_on date,
  rating int not null check (rating between 1 and 5),
  title text not null check (char_length(btrim(title)) between 1 and 120),
  body text not null check (char_length(btrim(body)) between 1 and 5000),
  tags text not null default '' check (char_length(tags) <= 300),
  role_tag text not null default '구경·답사' check (role_tag in ('소비자', '판매자', '구경·답사')),
  variety_price_note text not null default '' check (char_length(variety_price_note) <= 500),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists market_reviews_created_at_idx on public.market_reviews (created_at desc);
create index if not exists market_reviews_market_name_idx on public.market_reviews (market_name);
create index if not exists market_reviews_user_id_idx on public.market_reviews (user_id);

alter table public.market_reviews enable row level security;

drop policy if exists market_reviews_select_all on public.market_reviews;
create policy market_reviews_select_all on public.market_reviews
  for select using (true);

drop policy if exists market_reviews_insert_own on public.market_reviews;
create policy market_reviews_insert_own on public.market_reviews
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists market_reviews_update_own on public.market_reviews;
create policy market_reviews_update_own on public.market_reviews
  for update to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists market_reviews_delete_own_or_admin on public.market_reviews;
create policy market_reviews_delete_own_or_admin on public.market_reviews
  for delete to authenticated
  using (
    auth.uid() = user_id
    or exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.is_admin = true
    )
  );

grant select on public.market_reviews to anon, authenticated;
grant insert, update, delete on public.market_reviews to authenticated;
revoke insert, update, delete, truncate, references, trigger on public.market_reviews from anon;

-- 4) my_market_logs : 오직 본인만 (관리자도 남의 이력 열람 불가)
create table if not exists public.my_market_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  market_name text not null check (char_length(btrim(market_name)) between 1 and 80),
  visited_on date,
  bought_items text not null default '',
  vendor_memo text not null default '',
  revisit_note text not null default '',
  spent_krw int check (spent_krw is null or spent_krw >= 0),
  role_tag text not null default '구경·답사' check (role_tag in ('소비자', '판매자', '구경·답사')),
  variety_price_note text not null default '' check (char_length(variety_price_note) <= 500),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists my_market_logs_user_id_idx on public.my_market_logs (user_id, visited_on desc);

alter table public.my_market_logs enable row level security;

drop policy if exists my_market_logs_select_own on public.my_market_logs;
create policy my_market_logs_select_own on public.my_market_logs
  for select to authenticated using (auth.uid() = user_id);

drop policy if exists my_market_logs_insert_own on public.my_market_logs;
create policy my_market_logs_insert_own on public.my_market_logs
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists my_market_logs_update_own on public.my_market_logs;
create policy my_market_logs_update_own on public.my_market_logs
  for update to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists my_market_logs_delete_own on public.my_market_logs;
create policy my_market_logs_delete_own on public.my_market_logs
  for delete to authenticated using (auth.uid() = user_id);

grant select, insert, update, delete on public.my_market_logs to authenticated;
revoke all on public.my_market_logs from anon;

-- 5) updated_at 자동 갱신 트리거
drop trigger if exists set_market_reviews_updated_at on public.market_reviews;
create trigger set_market_reviews_updated_at
  before update on public.market_reviews
  for each row execute function public.set_updated_at();

drop trigger if exists set_my_market_logs_updated_at on public.my_market_logs;
create trigger set_my_market_logs_updated_at
  before update on public.my_market_logs
  for each row execute function public.set_updated_at();
