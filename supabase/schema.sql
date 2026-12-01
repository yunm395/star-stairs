-- 별까지 계단: 랭킹(scores)과 지갑(wallets)
-- Supabase 대시보드 → SQL Editor → New query 에 통째로 붙여 넣고 Run 하세요.
-- 여러 번 실행해도 괜찮아요.

-- 1) 랭킹: 한 계정에 최고 기록 하나
create table if not exists public.scores (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  nick       text not null check (char_length(nick) between 1 and 10),
  best       integer not null check (best between 1 and 100000),
  stars      integer not null default 0 check (stars between 0 and 10000),
  zone       text not null default '' check (char_length(zone) <= 10),
  updated_at timestamptz not null default now()
);
create index if not exists scores_best_idx on public.scores (best desc, updated_at asc);

-- 2) 지갑: 코인, 산 캐릭터·이펙트 (본인만 보고 고칠 수 있음)
create table if not exists public.wallets (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- 2-1) 게임(브라우저)이 표에 접근할 수 있게 권한 주기
--      (새 프로젝트에서 "Grant API access to new tables automatically"를 끈 경우에도 동작하도록)
grant usage on schema public to anon, authenticated;
grant select on public.scores to anon, authenticated;
grant insert, update on public.scores to authenticated;
grant select, insert, update on public.wallets to authenticated;

-- 3) 자물쇠(RLS): 랭킹은 누구나 읽기만, 내 기록·내 지갑은 나만 쓰기
alter table public.scores  enable row level security;
alter table public.wallets enable row level security;

drop policy if exists "scores: anyone can read" on public.scores;
drop policy if exists "scores: insert own"      on public.scores;
drop policy if exists "scores: update own"      on public.scores;
create policy "scores: anyone can read" on public.scores for select using (true);
create policy "scores: insert own" on public.scores for insert to authenticated with check (auth.uid() = user_id);
create policy "scores: update own" on public.scores for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "wallets: read own"   on public.wallets;
drop policy if exists "wallets: insert own" on public.wallets;
drop policy if exists "wallets: update own" on public.wallets;
create policy "wallets: read own"   on public.wallets for select to authenticated using (auth.uid() = user_id);
create policy "wallets: insert own" on public.wallets for insert to authenticated with check (auth.uid() = user_id);
create policy "wallets: update own" on public.wallets for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 4) 기록 올리기: 더 높은 기록일 때만 최고 기록을 바꾸고, 순위를 돌려줘요
create or replace function public.submit_score(p_best integer, p_stars integer, p_zone text, p_nick text)
returns json
language plpgsql
security invoker
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  old_best integer;
  new_best integer;
  my_rank integer;
begin
  if uid is null then
    raise exception 'not logged in';
  end if;
  select best into old_best from scores where user_id = uid;
  insert into scores (user_id, nick, best, stars, zone, updated_at)
  values (uid,
          left(coalesce(nullif(trim(p_nick), ''), '익명 등반가'), 10),
          p_best,
          greatest(0, least(coalesce(p_stars, 0), 10000)),
          left(coalesce(p_zone, ''), 10),
          now())
  on conflict (user_id) do update set
    nick       = excluded.nick,
    best       = greatest(scores.best, excluded.best),
    stars      = case when excluded.best > scores.best then excluded.stars else scores.stars end,
    zone       = case when excluded.best > scores.best then excluded.zone  else scores.zone  end,
    updated_at = case when excluded.best > scores.best then now()          else scores.updated_at end
  returning best into new_best;
  select count(*) + 1 into my_rank from scores where best > new_best;
  return json_build_object('best', new_best, 'improved', old_best is null or new_best > old_best, 'rank', my_rank);
end;
$$;

revoke execute on function public.submit_score(integer, integer, text, text) from public, anon;
grant  execute on function public.submit_score(integer, integer, text, text) to authenticated;
