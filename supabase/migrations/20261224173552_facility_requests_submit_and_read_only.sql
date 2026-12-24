-- facility_requests: people submit requests and read their own; review is
-- done server-side.
--
-- The app only ever inserts and selects here, so those are the only rights the
-- app's roles hold. The insert grant names the columns the forms fill in;
-- status, review and enrichment columns keep their defaults. A new form field
-- needs its column added to the grant, or the insert fails with a 42501.
--
-- `delete_account()` and review tooling don't depend on these grants: the
-- function runs as the table's owner, and reviews use a server-side role.

drop policy if exists "Users manage own facility requests" on public.facility_requests;

create policy "Users read own facility requests" on public.facility_requests
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users submit own facility requests" on public.facility_requests
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

revoke all on table public.facility_requests from anon, authenticated;
grant select on table public.facility_requests to authenticated;
grant insert (
  user_id, request_type, facility_id, facility_name, description, services,
  street_address, city, state, postal_code, phone, website, hours,
  reported_closed
) on table public.facility_requests to authenticated;
