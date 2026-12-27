-- Additive, preserving all existing orders, couriers and accounts.
ALTER TABLE velo.velo_couriers ADD COLUMN IF NOT EXISTS dispatch_score integer NOT NULL DEFAULT 100 CHECK (dispatch_score BETWEEN 0 AND 100);
ALTER TABLE velo.velo_couriers ADD COLUMN IF NOT EXISTS dispatch_paused_until bigint NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS velo.velo_dispatch_offers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id integer NOT NULL REFERENCES velo.velo_orders(id) ON DELETE CASCADE,
  courier text NOT NULL REFERENCES velo.velo_couriers(user_id) ON DELETE CASCADE,
  state text NOT NULL DEFAULT 'offered' CHECK(state IN ('offered','accepted','declined','expired','released')),
  created_at bigint NOT NULL, expires_at bigint NOT NULL, resolved_at bigint,
  reason text CHECK(reason IS NULL OR reason IN ('unavailable','safety','technical','offline')),
  CHECK(expires_at>created_at)
);
CREATE UNIQUE INDEX IF NOT EXISTS velo_one_pending_offer_order ON velo.velo_dispatch_offers(order_id) WHERE state='offered';
CREATE UNIQUE INDEX IF NOT EXISTS velo_one_pending_offer_courier ON velo.velo_dispatch_offers(courier) WHERE state='offered';
CREATE INDEX IF NOT EXISTS velo_offer_courier_history ON velo.velo_dispatch_offers(courier,order_id,resolved_at DESC);
CREATE INDEX IF NOT EXISTS velo_offer_expiry ON velo.velo_dispatch_offers(expires_at) WHERE state='offered';
ALTER TABLE velo.velo_dispatch_offers ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON velo.velo_dispatch_offers FROM anon,authenticated;
