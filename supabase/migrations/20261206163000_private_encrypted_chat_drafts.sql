create table public.lm_private_drafts (
  owner_id uuid not null,
  chat_id uuid not null,
  stamp bigint not null,
  payload text not null check (length(payload) <= 65536),
  primary key (owner_id, chat_id),
  foreign key (chat_id, owner_id) references public.lm_members(chat_id, user_id) on delete cascade
);
alter table public.lm_private_drafts enable row level security;
revoke all on public.lm_private_drafts from public, anon, authenticated;

create function public.lm_sync_draft(p_owner uuid, p_chat uuid, p_stamp bigint default 0, p_payload text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or auth.uid() is distinct from p_owner then
    raise exception 'Access denied' using errcode = '42501';
  end if;
  if p_payload is not null then
    if p_stamp <= 0 or p_stamp > extract(epoch from clock_timestamp()) * 1000 + 300000 then
      raise exception 'Invalid draft timestamp';
    end if;
    insert into public.lm_private_drafts as d (owner_id,chat_id,stamp,payload)
    values (p_owner,p_chat,p_stamp,p_payload)
    on conflict (owner_id,chat_id) do update set stamp=excluded.stamp,payload=excluded.payload
    where d.stamp < excluded.stamp;
  end if;
  return (select jsonb_build_object('stamp',stamp,'payload',payload)
          from public.lm_private_drafts where owner_id=p_owner and chat_id=p_chat);
end $$;
revoke all on function public.lm_sync_draft(uuid,uuid,bigint,text) from public, anon;
grant execute on function public.lm_sync_draft(uuid,uuid,bigint,text) to authenticated;
