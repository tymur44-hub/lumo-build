-- Isolated AI quota. No report contents, prompts, or answers are persisted.
create schema if not exists ms_ai_private;
revoke all on schema ms_ai_private from public,anon,authenticated;
grant usage on schema ms_ai_private to service_role;
-- Only the two session columns required for revocation checks; no full session rows.
grant select(id,user_id) on auth.sessions to service_role;
create table if not exists ms_ai_private.usage_daily (
  day date not null, user_id uuid not null references auth.users(id) on delete cascade,
  calls integer not null check(calls between 1 and 10), primary key(day,user_id)
);
alter table ms_ai_private.usage_daily enable row level security;
revoke all on ms_ai_private.usage_daily from public,anon,authenticated;
grant select,insert,update,delete on ms_ai_private.usage_daily to service_role;
create or replace function public.ms_ai_reserve(p_user uuid,p_session uuid)
returns text language plpgsql security invoker set search_path='' as $$
declare today date := (now() at time zone 'UTC')::date;
begin
  if not exists(select 1 from auth.sessions s where s.id=p_session and s.user_id=p_user) then return 'session'; end if;
  if not exists(select 1 from ms_workspace_private.accounts a join ms_billing_private.devices d on a.billing_hash=d.device_hash where a.user_id=p_user and d.plan in ('Business','Pro') and d.expires_at>now()) then return 'plan'; end if;
  perform pg_catalog.pg_advisory_xact_lock(73412901);
  delete from ms_ai_private.usage_daily where day<today-2;
  if coalesce((select sum(calls) from ms_ai_private.usage_daily where day=today),0)>=10 or coalesce((select calls from ms_ai_private.usage_daily where day=today and user_id=p_user),0)>=8 then return 'quota'; end if;
  insert into ms_ai_private.usage_daily(day,user_id,calls) values(today,p_user,1)
  on conflict(day,user_id) do update set calls=ms_ai_private.usage_daily.calls+1;
  return 'ok';
end; $$;
revoke all on function public.ms_ai_reserve(uuid,uuid) from public,anon,authenticated;
grant execute on function public.ms_ai_reserve(uuid,uuid) to service_role;
