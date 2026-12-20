-- Brainvolve cloud: optional accounts, progress sync and score percentiles.
-- Client writes go through RPCs. Direct table access is denied, including
-- from authenticated accounts. The schema is intentionally absent from API
-- config, following the Miyori pattern.
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;
create schema brainvolve_cloud;
revoke all on schema brainvolve_cloud from public, anon, authenticated;

-- One row per account: the latest backup payload (the app's v18 backup
-- document) with an optimistic-concurrency revision.
create table brainvolve_cloud.progress_snapshots (
  account_id uuid primary key references auth.users on delete cascade,
  revision integer not null check (revision > 0),
  -- 6 MiB: the app's largest single-file backup (4 MiB) after base64.
  payload jsonb not null check (octet_length(payload::text) <= 6291456),
  updated_at timestamptz not null default now()
);

-- Score events feeding percentile distributions. One row per finished
-- session; shares are score/maximum in [0, 1].
create table brainvolve_cloud.score_entries (
  id bigint generated always as identity primary key,
  account_id uuid not null references auth.users on delete cascade,
  game text not null check (octet_length(game) <= 16),
  tier text not null check (octet_length(tier) <= 16),
  share real not null check (share between 0 and 1),
  played_at timestamptz not null,
  submitted_at timestamptz not null default now()
);
create index brainvolve_scores_distribution
  on brainvolve_cloud.score_entries (game, tier, share);

-- Rate limiting for score submission: at most eight batches per minute.
-- The counter saturates at 9 so an over-limit call is refused, not an error.
create table brainvolve_cloud.submit_windows (
  account_id uuid primary key references auth.users on delete cascade,
  window_started timestamptz not null default now(),
  batches smallint not null check (batches between 1 and 9)
);

alter table brainvolve_cloud.progress_snapshots enable row level security;
alter table brainvolve_cloud.score_entries enable row level security;
alter table brainvolve_cloud.submit_windows enable row level security;

-- Push the newest snapshot. Returns the new revision, or null when the
-- server holds a different revision (the caller restores first, then pushes).
-- Both paths are single atomic statements, so two concurrent pushes with the
-- same expected revision can never both succeed.
create or replace function public.brainvolve_sync_push(
  payload jsonb,
  expected_revision integer
) returns integer
language plpgsql security definer set search_path = brainvolve_cloud as $$
declare
  next_revision integer;
begin
  if auth.uid() is null then return null; end if;
  if expected_revision = 0 then
    insert into brainvolve_cloud.progress_snapshots (account_id, revision, payload)
      values (auth.uid(), 1, brainvolve_sync_push.payload)
      on conflict (account_id) do nothing
      returning revision into next_revision;
    return next_revision;
  end if;
  update brainvolve_cloud.progress_snapshots s
    set revision = s.revision + 1,
        payload = brainvolve_sync_push.payload,
        updated_at = now()
    where s.account_id = auth.uid() and s.revision = expected_revision
    returning s.revision into next_revision;
  return next_revision;
end;
$$;

create or replace function public.brainvolve_sync_pull()
returns jsonb
language plpgsql security definer set search_path = brainvolve_cloud as $$
begin
  if auth.uid() is null then return null; end if;
  return (
    select jsonb_build_object(
      'revision', revision, 'payload', payload, 'updatedAt', updated_at)
    from brainvolve_cloud.progress_snapshots
    where account_id = auth.uid()
  );
end;
$$;

-- Submit a batch of score events, e.g. [{"game":"PRB02","tier":"starter",
-- "share":0.8,"playedAt":"..."}]. Bounded and rate-limited.
create or replace function public.brainvolve_submit_scores(entries jsonb)
returns integer
language plpgsql security definer set search_path = brainvolve_cloud as $$
declare
  entry jsonb;
  inserted integer := 0;
begin
  if auth.uid() is null then return -1; end if;
  if jsonb_typeof(entries) <> 'array' or jsonb_array_length(entries) > 50 then
    return -1;
  end if;
  insert into brainvolve_cloud.submit_windows (account_id, batches)
    values (auth.uid(), 1)
    on conflict (account_id) do update set
      window_started = case
        when brainvolve_cloud.submit_windows.window_started < now() - interval '1 minute'
          then now() else brainvolve_cloud.submit_windows.window_started end,
      batches = case
        when brainvolve_cloud.submit_windows.window_started < now() - interval '1 minute'
          then 1 else least(brainvolve_cloud.submit_windows.batches + 1, 9) end;
  if (select batches from brainvolve_cloud.submit_windows
      where account_id = auth.uid()) > 8 then
    return 0;
  end if;
  for entry in select * from jsonb_array_elements(entries) loop
    if entry ? 'game' and entry ? 'tier' and entry ? 'share'
       and entry ? 'playedAt'
       and jsonb_typeof(entry->'game') = 'string'
       and jsonb_typeof(entry->'tier') = 'string'
       and jsonb_typeof(entry->'share') = 'number'
       and jsonb_typeof(entry->'playedAt') = 'string'
       and (entry->>'share')::real between 0 and 1 then
      -- One malformed timestamp skips that entry, not the whole batch.
      begin
        insert into brainvolve_cloud.score_entries
          (account_id, game, tier, share, played_at)
          values (
            auth.uid(),
            left(entry->>'game', 16),
            left(entry->>'tier', 16),
            (entry->>'share')::real,
            least((entry->>'playedAt')::timestamptz, now()));
        inserted := inserted + 1;
      exception when invalid_datetime_format or datetime_field_overflow then
        null;
      end;
    end if;
  end loop;
  return inserted;
end;
$$;

-- The fraction of players this score beats, 0..1, plus how many players
-- that is. Each account counts once (its average share), so one account
-- submitting many sessions cannot skew the distribution. The client hides the
-- comparison below twenty players.
create or replace function public.brainvolve_percentile(
  for_game text, for_tier text, for_share real
) returns jsonb
language plpgsql security definer set search_path = brainvolve_cloud as $$
declare
  total integer;
  below integer;
begin
  select count(*), count(*) filter (where p.share < for_share)
    into total, below
    from (
      select avg(s.share) as share
        from brainvolve_cloud.score_entries s
        where s.game = for_game and (for_tier = 'all' or s.tier = for_tier)
        group by s.account_id
    ) p;
  return jsonb_build_object(
    'samples', total,
    'beats', case when total = 0 then null else below::real / total end);
end;
$$;

-- Remove every trace of the caller. The auth user itself is deleted by the
-- delete-brainvolve-account edge function with the service role.
create or replace function public.brainvolve_purge_own_data()
returns void
language plpgsql security definer set search_path = brainvolve_cloud as $$
begin
  if auth.uid() is null then return; end if;
  delete from brainvolve_cloud.score_entries where account_id = auth.uid();
  delete from brainvolve_cloud.submit_windows where account_id = auth.uid();
  delete from brainvolve_cloud.progress_snapshots where account_id = auth.uid();
end;
$$;

revoke all on function public.brainvolve_sync_push(jsonb, integer) from public, anon;
revoke all on function public.brainvolve_sync_pull() from public, anon;
revoke all on function public.brainvolve_submit_scores(jsonb) from public, anon;
revoke all on function public.brainvolve_percentile(text, text, real) from public, anon;
revoke all on function public.brainvolve_purge_own_data() from public, anon;
grant execute on function public.brainvolve_sync_push(jsonb, integer) to authenticated;
grant execute on function public.brainvolve_sync_pull() to authenticated;
grant execute on function public.brainvolve_submit_scores(jsonb) to authenticated;
grant execute on function public.brainvolve_percentile(text, text, real) to authenticated;
grant execute on function public.brainvolve_purge_own_data() to authenticated;
