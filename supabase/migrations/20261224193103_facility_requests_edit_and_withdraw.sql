-- facility_requests: people can edit or withdraw their own request while it
-- is still pending.
--
-- Both go through a function, so the app's roles still hold no update or
-- delete right on the table. Each function changes only the caller's own row,
-- only while its status is 'pending', and only the columns named here. The row
-- is locked first, so a review that lands at the same moment wins and the
-- caller is told, instead of one overwriting the other.

alter table public.facility_requests
  add column if not exists edited_at timestamptz;

comment on column public.facility_requests.edited_at is
  'When the person last changed their request after submitting it. Null if never.';

-- Returns 'saved', 'checking' (an automatic check is running on the details as
-- they were, so they can't change until it ends) or 'not_pending' (reviewed,
-- withdrawn, or not the caller's). A change sends the request back to the start
-- of the automatic checks, as if just submitted: the old results described the
-- old details. Saving without changing anything leaves them alone.
create or replace function public.edit_facility_request(
  p_id uuid,
  p_facility_name text,
  p_website text default null,
  p_phone text default null,
  p_hours text default null,
  p_street_address text default null,
  p_reported_closed boolean default false
) returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old public.facility_requests;
  v_new public.facility_requests;
begin
  if auth.uid() is null then
    raise exception 'edit_facility_request: no authenticated user'
      using errcode = '28000';
  end if;

  select * into v_old
    from public.facility_requests
   where id = p_id and user_id = auth.uid()
     for update;

  if not found or v_old.status <> 'pending' then
    return 'not_pending';
  end if;
  if v_old.enrichment_status not in ('ready', 'error') then
    return 'checking';
  end if;

  v_new := v_old;
  v_new.facility_name := btrim(coalesce(p_facility_name, ''));
  v_new.website := nullif(btrim(p_website), '');
  if v_old.request_type = 'correction' then
    v_new.phone := nullif(btrim(p_phone), '');
    v_new.hours := nullif(btrim(p_hours), '');
    v_new.street_address := nullif(btrim(p_street_address), '');
    v_new.reported_closed := coalesce(p_reported_closed, false);
  elsif v_new.facility_name = '' or v_new.website is null then
    raise exception 'edit_facility_request: a new facility needs a name and a website'
      using errcode = '22023';
  end if;

  if v_new is not distinct from v_old then
    return 'saved';
  end if;

  update public.facility_requests
     set facility_name = v_new.facility_name,
         website = v_new.website,
         phone = v_new.phone,
         hours = v_new.hours,
         street_address = v_new.street_address,
         reported_closed = v_new.reported_closed,
         edited_at = now(),
         enrichment_status = null,
         enriched_at = null,
         enrich_error = null,
         enrich_attempts = 0,
         verify_result = null,
         verified_at = null
   where id = p_id;
  return 'saved';
end;
$$;

-- Returns 'withdrawn' (also when it already was) or 'not_pending'. The row
-- stays, marked withdrawn, and leaves every queue that reads
-- enrichment_status.
create or replace function public.withdraw_facility_request(p_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
begin
  if auth.uid() is null then
    raise exception 'withdraw_facility_request: no authenticated user'
      using errcode = '28000';
  end if;

  select status into v_status
    from public.facility_requests
   where id = p_id and user_id = auth.uid()
     for update;

  if v_status = 'withdrawn' then
    return 'withdrawn';
  end if;
  if v_status is distinct from 'pending' then
    return 'not_pending';
  end if;

  update public.facility_requests
     set status = 'withdrawn', enrichment_status = null
   where id = p_id;
  return 'withdrawn';
end;
$$;

revoke all on function
  public.edit_facility_request(uuid, text, text, text, text, text, boolean),
  public.withdraw_facility_request(uuid)
  from public, anon;
grant execute on function
  public.edit_facility_request(uuid, text, text, text, text, text, boolean),
  public.withdraw_facility_request(uuid)
  to authenticated;
