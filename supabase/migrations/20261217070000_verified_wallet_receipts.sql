-- Verified chat receipts: ordinary clients and generic message RPCs cannot create these kinds.
ALTER TABLE public.lm_messages DROP CONSTRAINT lm_messages_kind_check;
ALTER TABLE public.lm_messages ADD CONSTRAINT lm_messages_kind_check CHECK (kind IN ('text','voice','video_note','image','video','file','sticker','system','call','gift','capsule','capsule_open','dice','game','lumen_transfer','premium_gift'));
CREATE OR REPLACE FUNCTION lumo_security_internal.guard_wallet_receipt() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, public AS $$
BEGIN
 IF TG_OP='INSERT' THEN
   IF NEW.kind IN ('lumen_transfer','premium_gift') AND (current_user <> 'postgres' OR coalesce(current_setting('lumo.receipt_write',true),'') <> '1') THEN RAISE EXCEPTION 'Только подтверждённая операция Lumo'; END IF;
 ELSE
   IF OLD.kind IN ('lumen_transfer','premium_gift') AND NOT NEW.deleted THEN
     NEW.kind:=OLD.kind; NEW.body:=OLD.body; NEW.meta:=OLD.meta; NEW.edited_at:=OLD.edited_at; NEW.media_url:=OLD.media_url;
   ELSIF NEW.kind IN ('lumen_transfer','premium_gift') AND OLD.kind NOT IN ('lumen_transfer','premium_gift') THEN RAISE EXCEPTION 'Только подтверждённая операция Lumo'; END IF;
 END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION lumo_security_internal.guard_wallet_receipt() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER lm_00_receipt_guard BEFORE INSERT OR UPDATE ON public.lm_messages FOR EACH ROW EXECUTE FUNCTION lumo_security_internal.guard_wallet_receipt();
CREATE OR REPLACE FUNCTION lumo_security_internal.send_wallet_receipt(sender uuid, recipient uuid, receipt_kind text, receipt_body text, receipt_meta jsonb) RETURNS void LANGUAGE plpgsql SET search_path=pg_catalog,public AS $$
DECLARE cid uuid; dm text; previous_context text;
BEGIN
 IF sender IS NULL OR recipient IS NULL OR sender=recipient OR receipt_kind NOT IN ('lumen_transfer','premium_gift') THEN RAISE EXCEPTION 'Некорректная операция'; END IF;
 dm:=least(sender::text,recipient::text)||':'||greatest(sender::text,recipient::text);
 INSERT INTO public.lm_chats(type,dm_key,created_by) VALUES ('private',dm,sender) ON CONFLICT(dm_key) DO NOTHING;
 SELECT id INTO STRICT cid FROM public.lm_chats WHERE dm_key=dm AND type='private';
 INSERT INTO public.lm_members(chat_id,user_id,role,last_read_at) VALUES (cid,sender,'member',now()-interval '1 second'), (cid,recipient,'member',now()-interval '1 second') ON CONFLICT(chat_id,user_id) DO NOTHING;
 previous_context:=current_setting('lumo.receipt_write',true);
 PERFORM set_config('lumo.receipt_write','1',true);
 INSERT INTO public.lm_messages(chat_id,sender_id,kind,body,meta) VALUES(cid,sender,receipt_kind,receipt_body,receipt_meta);
 PERFORM set_config('lumo.receipt_write',coalesce(previous_context,''),true);
END $$;
REVOKE ALL ON FUNCTION lumo_security_internal.send_wallet_receipt(uuid,uuid,text,text,jsonb) FROM PUBLIC, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.lm_guard_new_message()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare other uuid;
begin
  if new.kind in ('lumen_transfer','premium_gift') then return new; end if; -- validated by lm_00_receipt_guard
  if new.kind = 'system' or new.sender_id is null then return new; end if;
  if exists(select 1 from lm_bots where id = new.sender_id) then return new; end if;
  select m.user_id into other from lm_members m join lm_chats c on c.id = m.chat_id
    where m.chat_id = new.chat_id and c.type = 'private' and m.user_id <> new.sender_id limit 1;
  if other is null then return new; end if;
  if not lm_priv_ok(other, 'messages', new.sender_id)
     and not exists(select 1 from lm_messages x where x.chat_id = new.chat_id and x.sender_id = other) then
    raise exception 'Пользователь ограничил, кто может ему писать';
  end if;
  if (select privacy->>'msg_prem' from lm_profiles where id = other) = 'premium'
     and not lm_is_premium(new.sender_id)
     and not exists(select 1 from lm_staff s where s.user_id = new.sender_id)
     and not exists(select 1 from lm_contacts c where c.owner_id = other and c.contact_id = new.sender_id)
     and not exists(select 1 from lm_messages x where x.chat_id = new.chat_id and x.sender_id = other) then
    raise exception 'Этот пользователь принимает сообщения только от подписчиков Lumo Premium';
  end if;
  if new.kind in ('voice','video_note') and not lm_priv_ok(other, 'voice', new.sender_id) then
    raise exception 'Пользователь ограничил голосовые и видеосообщения';
  end if;
  return new;
end $function$;

CREATE OR REPLACE FUNCTION public.lm_wallet_send(p_user uuid, p_amount integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare me uuid := auth.uid(); w lm_wallets; owner boolean;
begin
  if me is null then raise exception 'Требуется авторизация'; end if;
  owner := exists (select 1 from lm_profiles where id = me and username = 'emelka_karamelka2');
  if not exists (select 1 from public.lm_wallet_limits where id = 1) then raise exception 'Лимит перевода недоступен'; end if;
  if p_amount is null or p_amount < 1 or p_amount > ((select case when owner then owner_transfer_limit else transfer_limit end from public.lm_wallet_limits where id = 1)) then raise exception 'Недопустимая сумма'; end if;
  if p_user is null or p_user = me then raise exception 'Себе отправить нельзя'; end if;
  if not exists (select 1 from lm_profiles where id = p_user and not banned) then raise exception 'Пользователь недоступен'; end if;
  if exists (select 1 from lm_blocks where owner_id = p_user and blocked_id = me) then raise exception 'Отправка недоступна'; end if;
  insert into lm_wallets(user_id) values (me) on conflict do nothing;
  insert into lm_wallets(user_id) values (p_user) on conflict do nothing;
  select * into w from lm_wallets where user_id = me for update;
  if not owner then
    if w.balance < p_amount then raise exception 'Не хватает люменов'; end if;
    update lm_wallets set balance = balance - p_amount where user_id = me;
    insert into lm_ledger(user_id, delta, kind, ref_user) values (me, -p_amount, 'tip_out', p_user);
  end if;
  update lm_wallets set balance = balance + p_amount where user_id = p_user;
  insert into lm_ledger(user_id, delta, kind, ref_user) values (p_user, p_amount, case when owner then 'grant' else 'tip_in' end, me);
  perform lumo_security_internal.send_wallet_receipt(me, p_user, 'lumen_transfer', 'Перевод: '||p_amount||case when p_amount%100 between 11 and 14 then ' люменов' when p_amount%10=1 then ' люмен' when p_amount%10 between 2 and 4 then ' люмена' else ' люменов' end, jsonb_build_object('amount',p_amount));
  return jsonb_build_object('balance', case when owner then w.balance else w.balance - p_amount end);
end $function$;

CREATE OR REPLACE FUNCTION public.lm_ledger_hook()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare sec text; frm text; bal bigint;
begin
  if new.delta is null or new.delta <= 0 or new.kind not in ('grant','tip_in') then return new; end if;
  -- Direct transfers now create a chat receipt in the same wallet transaction.
  if new.ref_user is not null and new.ref_message is null then return new; end if;
  select coalesce(name, '') || case when username is not null then ' (@' || username || ')' else '' end into frm from lm_profiles where id = new.ref_user;
  select balance into bal from lm_wallets where user_id = new.user_id;
  perform lm_pbot_say(new.user_id,
    'Lumo Premium' || E'\n\nВам отправили ' || new.delta || ' люменов.' ||
    E'\nОт: ' || coalesce(nullif(frm, ''), 'Lumo') ||
    case when bal is not null then E'\nБаланс: ' || bal || ' люменов.' else '' end,
    '[[{"text":"Купить люмены","data":"lum"}]]'::jsonb);
  select value into sec from lm_secrets where key = 'hook_secret';
  perform net.http_post(
    url := 'https://foniukmpiukuwpcdvdhp.supabase.co/functions/v1/lumo-premium',
    body := jsonb_build_object('kind', 'lum', 'user_id', new.user_id, 'amount', new.delta, 'balance', bal, 'from', nullif(frm, '')),
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-lumo-hook', sec),
    timeout_milliseconds := 5000);
  return new;
exception when others then return new;
end $function$;

CREATE OR REPLACE FUNCTION public.lm_premium_hook()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
declare sec text; ou timestamptz; ext boolean;
begin
  if new.until is null or new.until <= now() then return new; end if;
  if tg_op = 'UPDATE' then
    ou := old.until;
    if ou is not distinct from new.until then return new; end if;
  end if;
  if new.source = 'yoomoney' and coalesce(current_setting('lumo.gift_premium_recipient',true),'') = new.user_id::text then return new; end if;
  ext := ou is not null and ou > now();
  perform lm_pbot_say(new.user_id,
    'Lumo Premium' || E'\n\n' || case when ext then 'Ваш Premium продлён.' else 'Вам подарили Premium.' end ||
    E'\nОн действует до ' || to_char(new.until at time zone 'Europe/Moscow', 'DD.MM.YYYY, HH24:MI') || ' (МСК).',
    '[[{"text":"Что входит","data":"features"}],[{"text":"Моя подписка","data":"my"}]]'::jsonb);
  select value into sec from lm_secrets where key = 'hook_secret';
  perform net.http_post(
    url := 'https://foniukmpiukuwpcdvdhp.supabase.co/functions/v1/lumo-premium',
    body := jsonb_build_object('user_id', new.user_id, 'until', new.until, 'old_until', ou),
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-lumo-hook', sec),
    timeout_milliseconds := 5000);
  return new;
exception when others then return new;
end $function$;

CREATE OR REPLACE FUNCTION public.lm_pay_fulfill(p_order uuid, p_operation text, p_paid numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare o lm_pay_orders; g lm_gifts; n int; oid bigint; cid uuid; nb bigint; base timestamptz; u timestamptz; res jsonb; target uuid; old_gift_context text;
begin
  select * into o from lm_pay_orders where id = p_order for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'order not found'); end if;
  if o.status = 'paid' then return jsonb_build_object('ok', true, 'already', true); end if;

  if o.kind = 'lum' then
    insert into lm_wallets(user_id) values (o.user_id) on conflict do nothing;
    update lm_wallets set balance = balance + o.qty where user_id = o.user_id returning balance into nb;
    insert into lm_ledger(user_id, delta, kind) values (o.user_id, o.qty, 'buy');
    res := jsonb_build_object('added', o.qty, 'balance', nb);
  elsif o.kind = 'prem' then
    target := coalesce(o.to_user, o.user_id);
    -- Preserve receipt/extension ordering if separately paid gifts arrive concurrently.
    perform pg_advisory_xact_lock(hashtextextended('lumo-premium:'||target::text,0));
    select until into base from lm_premium where user_id = target;
    if base is null or base < now() then base := now(); end if;
    u := base + make_interval(months => o.qty);
    old_gift_context := current_setting('lumo.gift_premium_recipient',true);
    if target <> o.user_id then perform set_config('lumo.gift_premium_recipient',target::text,true); end if;
    insert into lm_premium(user_id, until, plan, source) values (target, u, case o.qty when 1 then 'month' when 6 then 'half' else 'year' end, 'yoomoney')
      on conflict (user_id) do update set until = excluded.until, plan = excluded.plan, source = excluded.source;
    perform set_config('lumo.gift_premium_recipient',coalesce(old_gift_context,''),true);
    if target <> o.user_id then
      perform lumo_security_internal.send_wallet_receipt(o.user_id,target,'premium_gift','Подарок: Lumo Premium · '||o.qty||' мес.',jsonb_build_object('months',o.qty));
    end if;
    res := jsonb_build_object('until', u, 'to', target, 'chat_receipt',target <> o.user_id);
  else
    target := coalesce(o.to_user, o.user_id);
    select * into g from lm_gifts where id = o.gift_id for update;
    if not found or g.sold >= g.supply then
      -- подарок кончился: деньги не теряются, начисляем люмены по цене подарка
      insert into lm_wallets(user_id) values (o.user_id) on conflict do nothing;
      update lm_wallets set balance = balance + coalesce(g.price, 0) where user_id = o.user_id returning balance into nb;
      insert into lm_ledger(user_id, delta, kind) values (o.user_id, coalesce(g.price, 0), 'buy');
      res := jsonb_build_object('fallback', 'lumens', 'added', coalesce(g.price, 0));
    else
      n := g.sold + 1;
      update lm_gifts set sold = n where id = g.id;
      insert into lm_gift_owned(gift_id, owner_id, from_user, serial)
        values (g.id, target, case when target <> o.user_id then o.user_id end, n) returning id into oid;
      if target <> o.user_id then
        -- сообщение-подарок от покупателя получателю
        perform set_config('request.jwt.claim.sub', o.user_id::text, true);
        cid := lm_open_dm(target);
        insert into lm_messages(chat_id, sender_id, kind, body, meta)
        values (cid, o.user_id, 'gift', 'Подарок: '||g.name||' №'||n,
          jsonb_build_object('gift_id', g.id, 'name', g.name, 'rarity', g.rarity, 'serial', n, 'supply', g.supply, 'price', g.price, 'owned_id', oid, 'to', target));
      end if;
      res := jsonb_build_object('gift', g.name, 'serial', n);
    end if;
  end if;

  update lm_pay_orders set status = 'paid', paid_at = now(), operation_id = p_operation, paid_amount = p_paid, result = res where id = o.id;
  return jsonb_build_object('ok', true) || res;
end $function$;

UPDATE public.lm_gifts SET svg=replace(svg,'<feMergeNode in="SourceGraphic"/></filter>','<feMergeNode in="SourceGraphic"/></feMerge></filter>') WHERE id='aurora_star' AND svg LIKE '%<feMergeNode in="SourceGraphic"/></filter>%';
