-- Relational, read-only projections of the authoritative Velo catalog.
-- Existing native/web JSON API and D1 import are not altered.
create view velo.catalog_categories with (security_invoker = true) as
select c.revision, e.ordinality::integer as position, e.value as name
from velo.velo_catalog c cross join lateral jsonb_array_elements_text(c.data->'categories') with ordinality as e(value,ordinality);
create view velo.catalog_restaurants with (security_invoker = true) as
select c.revision, (r->>'id')::integer as id, r->>'name' as name, r->>'category' as category,
(r->>'rating')::numeric as rating, (r->>'minutes')::integer as estimated_minutes, r->'main' as featured_dishes
from velo.velo_catalog c cross join lateral jsonb_array_elements(c.data->'restaurants') r;
create view velo.catalog_dishes with (security_invoker = true) as
select c.revision,(d->>'id')::integer as id,d->>'name' as name,d->>'description' as description,
(d->>'price')::integer as base_price_rub,(d->>'weight')::integer as weight_grams
from velo.velo_catalog c cross join lateral jsonb_array_elements(c.data->'dishes') d;
create view velo.catalog_cities with (security_invoker = true) as
select c.revision,e.key as city_id,e.value->>'name' as name,e.value->'center' as center,
e.value->'ring' as boundary,e.value->'bbox' as bounding_box
from velo.velo_catalog c cross join lateral jsonb_each(c.data->'cities') e;
create view velo.catalog_hubs with (security_invoker = true) as
select c.revision,e.key as city_id,(h.ordinality-1)::integer as hub_index,h.value->>'name' as name,h.value->'point' as point
from velo.velo_catalog c cross join lateral jsonb_each(c.data->'cities') e
cross join lateral jsonb_array_elements(e.value->'hubs') with ordinality h(value,ordinality);
create view velo.catalog_zones with (security_invoker = true) as
select c.revision,z->>'id' as zone_id,z->>'name' as name,z->>'city' as city_id,z->'polygon' as polygon,
coalesce(o.enabled,1)=1 as enabled,o.updated as override_updated
from velo.velo_catalog c cross join lateral jsonb_array_elements(c.data->'zones') z
left join velo.velo_delivery_zones o on o.zone_id=z->>'id';
create view velo.catalog_menu with (security_invoker = true) as
select r.revision,r.id as restaurant_id,d.id as dish_id,d.name,d.base_price_rub+(r.id%4)*10 as price_rub,
x.position
from velo.catalog_restaurants r cross join lateral
(select (e.value)::integer as dish_id,min(e.ordinality)::integer as position
 from jsonb_array_elements_text(r.featured_dishes || '[11,23,3,15,10,22,8,20,7,9,21]'::jsonb) with ordinality e(value,ordinality)
 group by e.value) x
join velo.catalog_dishes d on d.revision=r.revision and d.id=x.dish_id;
revoke all on velo.catalog_categories,velo.catalog_restaurants,velo.catalog_dishes,velo.catalog_cities,velo.catalog_hubs,velo.catalog_zones,velo.catalog_menu from public,anon,authenticated;
