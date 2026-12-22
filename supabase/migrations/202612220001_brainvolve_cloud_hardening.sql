-- Hardening found by the backend test of 2026-12-22
-- (docs/CLOUD_TEST_REPORT_2026-12-22.md). A second migration instead of an
-- edit of the first one, so it is right whether or not 202612200001 was ever
-- applied to a hosted project.

-- Free plan: 500 MB for everybody. The app now sends gzip, so a full
-- single-file backup needs far less than the old 6 MiB; see the report for
-- the measured sizes. The client refuses larger payloads before uploading.
alter table brainvolve_cloud.progress_snapshots
  drop constraint progress_snapshots_payload_check;
alter table brainvolve_cloud.progress_snapshots
  add constraint progress_snapshots_payload_check check (
    jsonb_typeof(payload) = 'object'
    and octet_length(payload::text) <= 4194304);

-- A retried upload, or a second device that restored the same history, must
-- not count a session twice. The index also serves deletion by account.
delete from brainvolve_cloud.score_entries a
  using brainvolve_cloud.score_entries b
  where a.account_id = b.account_id and a.game = b.game
    and a.played_at = b.played_at and a.id > b.id;
create unique index brainvolve_scores_once
  on brainvolve_cloud.score_entries (account_id, game, played_at);

create or replace function public.brainvolve_sync_push(
  payload jsonb,
  expected_revision integer
) returns integer
language plpgsql security definer set search_path = '' as $$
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

alter function public.brainvolve_sync_pull() set search_path = '';
alter function public.brainvolve_purge_own_data() set search_path = '';

-- Returns how many new entries were stored (0 when all were known or
-- invalid), -1 when the call is refused, -2 when the caller must wait a
-- minute and send the same batch again.
create or replace function public.brainvolve_submit_scores(entries jsonb)
returns integer
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := auth.uid();
  entry jsonb;
  used integer;
  added integer;
  inserted integer := 0;
begin
  if me is null or entries is null then return -1; end if;
  if jsonb_typeof(entries) <> 'array' then return -1; end if;
  if jsonb_array_length(entries) > 50 then return -1; end if;
  insert into brainvolve_cloud.submit_windows as w (account_id, batches)
    values (me, 1)
    on conflict (account_id) do update set
      window_started = case
        when w.window_started < now() - interval '1 minute'
          then now() else w.window_started end,
      batches = case
        when w.window_started < now() - interval '1 minute'
          then 1 else least(w.batches + 1, 9) end
    returning batches into used;
  if used > 8 then return -2; end if;
  for entry in select value from jsonb_array_elements(entries) loop
    -- The shapes the app can send: catalogue ids such as PRB02 and tier names
    -- such as starter ('all' is reserved for the percentile query).
    continue when jsonb_typeof(entry) <> 'object'
      or jsonb_typeof(entry->'game') is distinct from 'string'
      or jsonb_typeof(entry->'tier') is distinct from 'string'
      or jsonb_typeof(entry->'share') is distinct from 'number'
      or jsonb_typeof(entry->'playedAt') is distinct from 'string'
      or (entry->>'game') !~ '^[A-Z]{3}[0-9]{2}$'
      or (entry->>'tier') !~ '^[a-z][a-zA-Z0-9]{0,15}$'
      or (entry->>'tier') = 'all';
    -- Compared as numeric: 1e400 does not fit a real and would have raised.
    continue when not ((entry->>'share')::numeric between 0 and 1);
    begin
      -- A date before the app existed is a device with a broken clock.
      continue when (entry->>'playedAt')::timestamptz < '2026-01-01T00:00:00Z';
      insert into brainvolve_cloud.score_entries
        (account_id, game, tier, share, played_at)
        values (
          me, entry->>'game', entry->>'tier',
          round((entry->>'share')::numeric, 6)::real,
          least((entry->>'playedAt')::timestamptz, now()))
        on conflict (account_id, game, played_at) do nothing;
      get diagnostics added = row_count;
      inserted := inserted + added;
    exception when data_exception then
      -- Any malformed time (also an unknown zone name) skips this entry only.
      null;
    end;
  end loop;
  -- Free plan: keep the newest 2,000 sessions of an account, so nobody can
  -- fill the database by submitting invented scores.
  if inserted > 0 then
    delete from brainvolve_cloud.score_entries s
      where s.account_id = me and s.id in (
        select o.id from brainvolve_cloud.score_entries o
          where o.account_id = me
          order by o.played_at desc, o.id desc offset 2000);
  end if;
  return inserted;
end;
$$;

-- The fraction of OTHER players this score beats and how many there are. The
-- caller's own average is left out: nobody ranks against themselves. Averages
-- are rounded so that equal scores tie instead of differing in the last bit.
create or replace function public.brainvolve_percentile(
  for_game text, for_tier text, for_share real
) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  me uuid := auth.uid();
  total integer;
  below integer;
begin
  if me is null or for_share is null or not (for_share between 0 and 1) then
    return jsonb_build_object('samples', 0, 'beats', null);
  end if;
  select count(*), count(*) filter (
      where p.share < round(for_share::numeric, 4))
    into total, below
    from (
      select round(avg(s.share)::numeric, 4) as share
        from brainvolve_cloud.score_entries s
        where s.game = for_game and (for_tier = 'all' or s.tier = for_tier)
          and s.account_id <> me
        group by s.account_id
    ) p;
  return jsonb_build_object(
    'samples', total,
    'beats', case when total = 0 then null else below::real / total end);
end;
$$;

-- create or replace keeps the grants of the first migration; repeated here so
-- the final state does not depend on that.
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
