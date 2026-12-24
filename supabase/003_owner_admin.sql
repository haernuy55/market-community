-- 2026-12-24 : 운영자(owner) 이메일 자동 관리자 부여 + Google 로그인 연결에 따른 트리거 보강
-- 저장소에는 개인 이메일을 넣지 않으므로, 아래 '<OWNER_EMAIL>' 자리를
-- 실제 운영자 이메일로 바꿔 Supabase SQL Editor에서 한 번 실행합니다.
-- (auth.users 에 이미 계정이 있는 경우는 맨 아래 4번 UPDATE도 함께 실행)

-- 1) 가입 시 프로필 생성 + 운영자 이메일이면서 이메일 인증이 끝난 경우만 is_admin = true
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into public.profiles (id, nickname, is_admin)
  values (
    new.id,
    '여행자-' || substr(new.id::text, 1, 6),
    (new.email_confirmed_at is not null and lower(coalesce(new.email, '')) = lower('<OWNER_EMAIL>'))
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

-- 2) 이메일 인증이 나중에 완료되거나 이메일이 바뀐 경우에도 운영자면 is_admin = true
create or replace function public.grant_owner_admin()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if new.email_confirmed_at is not null
     and lower(coalesce(new.email, '')) = lower('<OWNER_EMAIL>') then
    update public.profiles set is_admin = true where id = new.id and is_admin = false;
  end if;
  return new;
end;
$$;

-- 3) 클라이언트가 이 함수들을 직접 호출하지 못하게 막는다 (트리거로만 실행)
revoke all on function public.handle_new_user() from public;
revoke all on function public.handle_new_user() from anon, authenticated;
revoke all on function public.grant_owner_admin() from public;
revoke all on function public.grant_owner_admin() from anon, authenticated;

drop trigger if exists on_auth_user_owner_admin on auth.users;
create trigger on_auth_user_owner_admin
  after insert or update of email, email_confirmed_at on auth.users
  for each row execute function public.grant_owner_admin();

-- 4) 이미 계정이 있는 운영자는 한 번 지정 (필요한 경우만)
-- update public.profiles
--    set is_admin = true
--  where id = (select id from auth.users where lower(email) = lower('<OWNER_EMAIL>'));
