-- Additive, retains existing accounts, orders and messages.
ALTER TABLE velo.velo_orders ADD COLUMN IF NOT EXISTS delivery_meta jsonb NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE velo.velo_live_tracking ADD COLUMN IF NOT EXISTS route_duration integer;
CREATE TABLE IF NOT EXISTS velo.velo_message_reads (order_id integer NOT NULL REFERENCES velo.velo_orders(id) ON DELETE CASCADE, channel text NOT NULL CHECK(channel IN ('courier','support')), reader text NOT NULL, last_id integer NOT NULL DEFAULT 0, PRIMARY KEY(order_id,channel,reader));
ALTER TABLE velo.velo_message_reads ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON velo.velo_message_reads FROM anon,authenticated;
CREATE TABLE IF NOT EXISTS velo.velo_restaurant_staff(auth_id uuid NOT NULL REFERENCES velo.velo_accounts(auth_id) ON DELETE CASCADE,city text NOT NULL CHECK(city IN ('moscow','kazan')),restaurant_id integer NOT NULL CHECK(restaurant_id BETWEEN 0 AND 19),PRIMARY KEY(auth_id,city,restaurant_id));
ALTER TABLE velo.velo_restaurant_staff ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON velo.velo_restaurant_staff FROM anon,authenticated;
ALTER TABLE velo.velo_accounts DROP CONSTRAINT velo_accounts_role_check, ADD CONSTRAINT velo_accounts_role_check CHECK(role IN ('customer','courier','admin','restaurant'));
