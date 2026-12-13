-- Isolated M.S billing data. No access for anonymous or authenticated API roles.
begin;
create schema if not exists ms_billing_private;
revoke all on schema ms_billing_private from public, anon, authenticated;
grant usage on schema ms_billing_private to service_role;
create table if not exists ms_billing_private.devices (
  device_hash text primary key check (device_hash ~ '^[0-9a-f]{64}$'),
  created_at timestamptz not null default now(),
  trial_until timestamptz not null default (now()+interval '14 days'),
  plan text check (plan in ('Start','Business','Pro')),
  expires_at timestamptz,
  paid_order uuid
);
create table if not exists ms_billing_private.orders (
  id uuid primary key default gen_random_uuid(),
  device_hash text not null references ms_billing_private.devices(device_hash),
  plan text not null check (plan in ('Start','Business','Pro')),
  amount integer not null check ((plan='Start' and amount=150000) or (plan='Business' and amount in (200,250000)) or (plan='Pro' and amount=350000)),
  created_at timestamptz not null default now(),
  operation_id text unique,
  paid_at timestamptz,
  status text not null default 'pending' check(status in ('pending','paid','review'))
);
alter table ms_billing_private.devices enable row level security;
alter table ms_billing_private.orders enable row level security;
grant select,insert,update on ms_billing_private.devices,ms_billing_private.orders to service_role;
revoke all on ms_billing_private.devices,ms_billing_private.orders from public,anon,authenticated;
create or replace function public.ms_billing_status(p_hash text)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare d ms_billing_private.devices%rowtype;
begin
  insert into ms_billing_private.devices(device_hash) values(p_hash) on conflict do nothing;
  select * into strict d from ms_billing_private.devices where device_hash=p_hash;
  return jsonb_build_object('plan',case when d.expires_at>now() then d.plan else null end,
    'trialUntil',extract(epoch from d.trial_until),'expiresAt',extract(epoch from d.expires_at),
    'serverTime',extract(epoch from now()),'paidOrder',d.paid_order);
end; $$;
create or replace function public.ms_billing_order(p_hash text,p_plan text)
returns uuid language plpgsql security invoker set search_path = '' as $$
declare d ms_billing_private.devices%rowtype; o uuid; a integer;
begin
  a := case p_plan when 'Start' then 150000 when 'Business' then 250000 when 'Pro' then 350000 else null end;
  if a is null then raise exception 'invalid plan'; end if;
  perform public.ms_billing_status(p_hash);
  select * into strict d from ms_billing_private.devices where device_hash=p_hash for update;
  if d.expires_at>now() and d.plan<>p_plan then raise exception 'active plan'; end if;
  select id into o from ms_billing_private.orders where device_hash=p_hash and plan=p_plan and status='pending' and created_at>now()-interval '1 hour' order by created_at desc limit 1;
  if o is null then
    insert into ms_billing_private.orders(device_hash,plan,amount) values(p_hash,p_plan,a) returning id into o;
  end if;
  return o;
end; $$;
create or replace function public.ms_billing_checkout(p_order uuid)
returns jsonb language sql security invoker set search_path = '' as $$
  select jsonb_build_object('plan',plan,'amount',amount) from ms_billing_private.orders where id=p_order and status='pending' and created_at>now()-interval '1 hour'
$$;
create or replace function public.ms_billing_confirm(p_order uuid,p_operation text,p_amount integer)
returns text language plpgsql security invoker set search_path = '' as $$
declare o ms_billing_private.orders%rowtype; d ms_billing_private.devices%rowtype;
begin
  select * into o from ms_billing_private.orders where id=p_order;
  if not found then return 'unknown'; end if;
  select * into strict d from ms_billing_private.devices where device_hash=o.device_hash for update;
  select * into strict o from ms_billing_private.orders where id=p_order for update;
  if o.status='paid' then
    if o.operation_id=p_operation and o.amount=p_amount then return 'duplicate'; end if;
    return 'review';
  end if;
  if o.status<>'pending' or o.amount<>p_amount then return 'review'; end if;
  if exists(select 1 from ms_billing_private.orders where operation_id=p_operation) then return 'review'; end if;
  if d.expires_at>now() and d.plan<>o.plan then
    update ms_billing_private.orders set status='review', operation_id=p_operation where id=o.id;
    return 'review';
  end if;
  update ms_billing_private.orders set status='paid', operation_id=p_operation,paid_at=now() where id=o.id;
  update ms_billing_private.devices set plan=o.plan,expires_at=greatest(now(),coalesce(expires_at,now()))+interval '1 month',paid_order=o.id where device_hash=o.device_hash;
  return 'paid';
end; $$;
revoke all on function public.ms_billing_status(text),public.ms_billing_order(text,text),public.ms_billing_checkout(uuid),public.ms_billing_confirm(uuid,text,integer) from public,anon,authenticated;
grant execute on function public.ms_billing_status(text),public.ms_billing_order(text,text),public.ms_billing_checkout(uuid),public.ms_billing_confirm(uuid,text,integer) to service_role;
commit;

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
begin;
create table if not exists ms_billing_private.apple_links (user_id uuid primary key references auth.users(id) on delete cascade, original_id text not null unique check(original_id ~ '^[0-9]{1,32}$'));
alter table ms_billing_private.apple_links enable row level security;
revoke all on ms_billing_private.apple_links from public,anon,authenticated;
grant select,insert,update on ms_billing_private.apple_links to service_role;
CREATE OR REPLACE FUNCTION public.ms_billing_apple_link(p_user uuid, p_original text)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$ begin if p_original is not null then insert into ms_billing_private.apple_links(user_id,original_id) values(p_user,p_original) on conflict(user_id) do update set original_id=excluded.original_id; end if; return (select original_id from ms_billing_private.apple_links where user_id=p_user); end; $function$;
revoke all on function public.ms_billing_apple_link(p_user uuid, p_original text) from public,anon,authenticated;
grant execute on function public.ms_billing_apple_link(p_user uuid, p_original text) to service_role;
CREATE OR REPLACE FUNCTION public.ms_billing_checkout(p_order uuid)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$
  select jsonb_build_object('plan',plan,'amount',amount) from ms_billing_private.orders where id=p_order and status='pending' and created_at>now()-interval '1 hour'
$function$;
revoke all on function public.ms_billing_checkout(p_order uuid) from public,anon,authenticated;
grant execute on function public.ms_billing_checkout(p_order uuid) to service_role;
CREATE OR REPLACE FUNCTION public.ms_billing_confirm(p_order uuid, p_operation text, p_amount integer)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare o ms_billing_private.orders%rowtype; d ms_billing_private.devices%rowtype;
begin
  select * into o from ms_billing_private.orders where id=p_order;
  if not found then return 'unknown'; end if;
  select * into strict d from ms_billing_private.devices where device_hash=o.device_hash for update;
  select * into strict o from ms_billing_private.orders where id=p_order for update;
  if o.status='paid' then
    if o.operation_id=p_operation and o.amount=p_amount then return 'duplicate'; end if;
    return 'review';
  end if;
  if o.status<>'pending' or o.amount<>p_amount then return 'review'; end if;
  if exists(select 1 from ms_billing_private.orders where operation_id=p_operation) then return 'review'; end if;
  if d.expires_at>now() and d.plan<>o.plan then
    update ms_billing_private.orders set status='review', operation_id=p_operation where id=o.id;
    return 'review';
  end if;
  update ms_billing_private.orders set status='paid', operation_id=p_operation,paid_at=now() where id=o.id;
  update ms_billing_private.devices set plan=o.plan,expires_at=greatest(now(),coalesce(expires_at,now()))+interval '1 month',paid_order=o.id where device_hash=o.device_hash;
  return 'paid';
end; $function$;
revoke all on function public.ms_billing_confirm(p_order uuid, p_operation text, p_amount integer) from public,anon,authenticated;
grant execute on function public.ms_billing_confirm(p_order uuid, p_operation text, p_amount integer) to service_role;
CREATE OR REPLACE FUNCTION public.ms_billing_order(p_hash text, p_plan text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare d ms_billing_private.devices%rowtype; o uuid; a integer;
begin
a := case p_plan when 'Start' then 150000 when 'Business' then 250000 when 'Pro' then 350000 else null end;
if a is null then raise exception 'invalid plan'; end if;
if p_plan='Business' and exists(select 1 from ms_workspace_private.accounts where user_id='8947c0be-5cdb-41bd-a9f4-dbb9e119cd0d' and billing_hash=p_hash) and not exists(select 1 from ms_billing_private.orders where device_hash=p_hash and plan='Business' and amount=200 and status='paid') then a:=200; end if;
perform public.ms_billing_status(p_hash);
select * into strict d from ms_billing_private.devices where device_hash=p_hash for update;
if d.expires_at>now() and d.plan<>p_plan then raise exception 'active plan'; end if;
select id into o from ms_billing_private.orders where device_hash=p_hash and plan=p_plan and amount=a and status='pending' and created_at>now()-interval '1 hour' order by created_at desc limit 1;
if o is null then insert into ms_billing_private.orders(device_hash,plan,amount) values(p_hash,p_plan,a) returning id into o; end if;
return o;
end; $function$;
revoke all on function public.ms_billing_order(p_hash text, p_plan text) from public,anon,authenticated;
grant execute on function public.ms_billing_order(p_hash text, p_plan text) to service_role;
CREATE OR REPLACE FUNCTION public.ms_billing_status(p_hash text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare d ms_billing_private.devices%rowtype;
begin
  insert into ms_billing_private.devices(device_hash) values(p_hash) on conflict do nothing;
  select * into strict d from ms_billing_private.devices where device_hash=p_hash;
  return jsonb_build_object('plan',case when d.expires_at>now() then d.plan else null end,
    'trialUntil',extract(epoch from d.trial_until),'expiresAt',extract(epoch from d.expires_at),
    'serverTime',extract(epoch from now()),'paidOrder',d.paid_order);
end; $function$;
revoke all on function public.ms_billing_status(p_hash text) from public,anon,authenticated;
grant execute on function public.ms_billing_status(p_hash text) to service_role;
CREATE OR REPLACE FUNCTION public.ms_workspace_get(p_user uuid)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$
 select jsonb_build_object('profile',profile,'tutorialDone',tutorial_done,'billingHash',billing_hash) from ms_workspace_private.accounts where user_id=p_user
$function$;
revoke all on function public.ms_workspace_get(p_user uuid) from public,anon,authenticated;
grant execute on function public.ms_workspace_get(p_user uuid) to service_role;
CREATE OR REPLACE FUNCTION public.ms_workspace_legacy_allowed(p_hash text)
 RETURNS boolean
 LANGUAGE sql
 SET search_path TO ''
AS $function$
 select not exists(select 1 from ms_workspace_private.accounts where billing_hash=p_hash)
$function$;
revoke all on function public.ms_workspace_legacy_allowed(p_hash text) from public,anon,authenticated;
grant execute on function public.ms_workspace_legacy_allowed(p_hash text) to service_role;
CREATE OR REPLACE FUNCTION public.ms_workspace_setup(p_user uuid, p_hash text, p_legacy text, p_profile jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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
end; $function$;
revoke all on function public.ms_workspace_setup(p_user uuid, p_hash text, p_legacy text, p_profile jsonb) from public,anon,authenticated;
grant execute on function public.ms_workspace_setup(p_user uuid, p_hash text, p_legacy text, p_profile jsonb) to service_role;
CREATE OR REPLACE FUNCTION public.ms_workspace_update(p_user uuid, p_profile jsonb, p_tutorial boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 update ms_workspace_private.accounts set profile=coalesce(p_profile,profile),tutorial_done=tutorial_done or coalesce(p_tutorial,false) where user_id=p_user;
 return public.ms_workspace_get(p_user);
end; $function$;
revoke all on function public.ms_workspace_update(p_user uuid, p_profile jsonb, p_tutorial boolean) from public,anon,authenticated;
grant execute on function public.ms_workspace_update(p_user uuid, p_profile jsonb, p_tutorial boolean) to service_role;
commit;
