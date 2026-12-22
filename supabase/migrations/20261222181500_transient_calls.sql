create table public.lm_live_seats (
 room uuid not null, uid uuid not null, inviter uuid not null, ticket uuid unique not null default gen_random_uuid(),
 state text not null check (state in ('waiting','joined','declined','bridge','left')),
 session text, guests uuid[], touched timestamptz not null default now(),
 expires timestamptz not null default now() + interval '6 hours',
 primary key(room,uid)
);
alter table public.lm_live_seats enable row level security;
revoke all on public.lm_live_seats from public, anon, authenticated;
grant select,insert,update,delete on public.lm_live_seats to service_role;
create index lm_live_expiry on public.lm_live_seats(expires);
create index lm_live_invites on public.lm_live_seats(inviter,touched);
select cron.schedule('lm_live_seats_cleanup','*/10 * * * *',
  $$delete from public.lm_live_seats where expires < now()$$);
