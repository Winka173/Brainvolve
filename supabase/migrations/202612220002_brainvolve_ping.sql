-- For .github/workflows/supabase-keepalive.yml: the one function anyone may
-- call without signing in. It reads no table and returns only the time.
create function public.brainvolve_ping()
returns timestamptz language sql stable set search_path = ''
as $$ select pg_catalog.now() $$;

revoke all on function public.brainvolve_ping() from public;
grant execute on function public.brainvolve_ping() to anon, authenticated;
