-- Access control: one least-privileged backend role, nothing for the Data API.

-- Created without LOGIN or a password. `npm run db:migrate` enables login using
-- the password in DATABASE_URL, so no credential is ever stored in this file.
do $$
begin
  if not exists (select from pg_catalog.pg_roles where rolname = 'fortbite_api') then
    create role fortbite_api nologin nocreatedb nocreaterole noinherit;
  end if;
end;
$$;

-- Set on the role (not the connection) so they also hold behind Supabase's pooler.
alter role fortbite_api set statement_timeout = '8s';
alter role fortbite_api set idle_in_transaction_session_timeout = '15s';

revoke all on schema fortbite from public;
revoke all on all tables in schema fortbite from public;
revoke all on all functions in schema fortbite from public;

-- Supabase's API roles exist on every Supabase project but not on plain PostgreSQL.
do $$
declare
  api_role text;
begin
  foreach api_role in array array['anon', 'authenticated', 'service_role'] loop
    if exists (select from pg_catalog.pg_roles where rolname = api_role) then
      execute format('revoke all on schema fortbite from %I', api_role);
      execute format('revoke all on all tables in schema fortbite from %I', api_role);
      execute format('revoke all on all sequences in schema fortbite from %I', api_role);
      execute format('revoke all on all functions in schema fortbite from %I', api_role);
    end if;
  end loop;
end;
$$;

-- Exactly what the Express routes use. No endpoint touches reviews yet.
grant usage on schema fortbite to fortbite_api;
grant select on fortbite.cafes to fortbite_api;
grant select, insert on fortbite.users to fortbite_api;
grant select, insert, update, delete on fortbite.menu_items to fortbite_api;
grant select, insert, update on fortbite.orders to fortbite_api;
grant select, insert, delete on fortbite.order_items to fortbite_api;

-- Defence in depth: even if this schema were exposed or granted by mistake,
-- only the backend role can see rows. Per-user ownership is enforced in Express.
alter table fortbite.cafes enable row level security;
alter table fortbite.users enable row level security;
alter table fortbite.menu_items enable row level security;
alter table fortbite.orders enable row level security;
alter table fortbite.order_items enable row level security;
alter table fortbite.reviews enable row level security;

create policy backend_only on fortbite.cafes for select to fortbite_api using (true);
create policy backend_only on fortbite.users for all to fortbite_api using (true) with check (true);
create policy backend_only on fortbite.menu_items for all to fortbite_api using (true) with check (true);
create policy backend_only on fortbite.orders for all to fortbite_api using (true) with check (true);
create policy backend_only on fortbite.order_items for all to fortbite_api using (true) with check (true);
