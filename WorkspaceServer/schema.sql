begin;
create schema if not exists ms_workspace_private;
revoke all on schema ms_workspace_private from public,anon,authenticated;
grant usage on schema ms_workspace_private to service_role;
create table if not exists ms_workspace_private.accounts(
 user_id uuid primary key references auth.users(id) on delete cascade,
 billing_hash text not null unique check(billing_hash ~ '^[0-9a-f]{64}$'),
 profile jsonb not null check(jsonb_typeof(profile)='object' and octet_length(profile::text)<=12000),
 tutorial_done boolean not null default false,
 created_at timestamptz not null default now()
);
alter table ms_workspace_private.accounts enable row level security;
revoke all on ms_workspace_private.accounts from public,anon,authenticated;
grant select,insert,update on ms_workspace_private.accounts to service_role;
create or replace function public.ms_workspace_get(p_user uuid)
returns jsonb language sql security invoker set search_path='' as $$
 select jsonb_build_object('profile',profile,'tutorialDone',tutorial_done,'billingHash',billing_hash) from ms_workspace_private.accounts where user_id=p_user
$$;
create or replace function public.ms_workspace_setup(p_user uuid,p_hash text,p_legacy text,p_profile jsonb)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare chosen text := p_hash;
begin
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user::text,0));
 if exists(select 1 from ms_workspace_private.accounts where user_id=p_user) then return public.ms_workspace_get(p_user); end if;
 if p_legacy is not null then
   perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_legacy,1));
   if exists(select 1 from ms_billing_private.devices where device_hash=p_legacy)
     and not exists(select 1 from ms_workspace_private.accounts where billing_hash=p_legacy) then chosen:=p_legacy;
   end if;
 end if;
 perform public.ms_billing_status(chosen);
 insert into ms_workspace_private.accounts(user_id,billing_hash,profile) values(p_user,chosen,p_profile);
 return public.ms_workspace_get(p_user);
end; $$;
create or replace function public.ms_workspace_update(p_user uuid,p_profile jsonb,p_tutorial boolean)
returns jsonb language plpgsql security invoker set search_path='' as $$
begin
 update ms_workspace_private.accounts set profile=coalesce(p_profile,profile),tutorial_done=tutorial_done or coalesce(p_tutorial,false) where user_id=p_user;
 return public.ms_workspace_get(p_user);
end; $$;
create or replace function public.ms_workspace_legacy_allowed(p_hash text)
returns boolean language sql security invoker set search_path='' as $$
 select not exists(select 1 from ms_workspace_private.accounts where billing_hash=p_hash)
$$;
revoke all on function public.ms_workspace_get(uuid),public.ms_workspace_setup(uuid,text,text,jsonb),public.ms_workspace_update(uuid,jsonb,boolean),public.ms_workspace_legacy_allowed(text) from public,anon,authenticated;
grant execute on function public.ms_workspace_get(uuid),public.ms_workspace_setup(uuid,text,text,jsonb),public.ms_workspace_update(uuid,jsonb,boolean),public.ms_workspace_legacy_allowed(text) to service_role;
commit;