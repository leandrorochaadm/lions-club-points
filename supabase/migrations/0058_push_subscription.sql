-- ============================================================================
-- 0058 — Push subscription of the board devices
--
-- **What this migration is for.** A person of the board turns the reminder of
-- the pending approvals on in their phone. The database keeps the push
-- subscription of each device, linked to the signed-in account and to its club.
-- The app never touches the table: it only saves and removes its own device
-- through the two functions below.
-- ============================================================================

-- REQ-039
create table push_subscription (
  id           uuid primary key default gen_random_uuid(),
  club_id      uuid not null references club (id) on delete cascade,
  auth_user_id uuid not null references auth.users (id) on delete cascade,
  endpoint     text not null unique
               check (endpoint like 'https://%' and char_length(endpoint) <= 2048),
  p256dh       text not null check (p256dh <> '' and char_length(p256dh) <= 256),
  auth         text not null check (auth <> '' and char_length(auth) <= 256),
  created_at   timestamptz not null default now()
);

create index push_subscription_auth_user_id_idx on push_subscription (auth_user_id);
create index push_subscription_club_id_idx on push_subscription (club_id);

-- No policy: only the `security definer` functions below read and write it.
alter table push_subscription enable row level security;
revoke all on push_subscription from public, anon, authenticated;

-- REQ-039
-- Club and owner come only from the session. The endpoint exists only on the
-- device itself, so saving a known one moves the device to the current account.
create or replace function save_my_push_subscription(p_endpoint text, p_p256dh text, p_auth text)
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  v_club_id uuid;
begin
  select a.club_id into v_club_id from club_access a where a.auth_user_id = auth.uid();
  if v_club_id is null then
    return 'not_board';
  end if;

  insert into push_subscription (club_id, auth_user_id, endpoint, p256dh, auth)
  values (v_club_id, auth.uid(), p_endpoint, p_p256dh, p_auth)
  on conflict (endpoint) do update
    set club_id      = excluded.club_id,
        auth_user_id = excluded.auth_user_id,
        p256dh       = excluded.p256dh,
        auth         = excluded.auth,
        created_at   = now();

  return 'saved';
end;
$$;

-- REQ-039
-- Removes only a subscription of the signed-in account; any other endpoint is ignored.
create or replace function delete_my_push_subscription(p_endpoint text)
returns void
language plpgsql
volatile
security definer
set search_path = public
as $$
begin
  delete from push_subscription s where s.endpoint = p_endpoint and s.auth_user_id = auth.uid();
end;
$$;

revoke execute on function save_my_push_subscription(text, text, text) from public, anon, authenticated;
revoke execute on function delete_my_push_subscription(text) from public, anon, authenticated;
grant execute on function save_my_push_subscription(text, text, text) to authenticated;
grant execute on function delete_my_push_subscription(text) to authenticated;

notify pgrst, 'reload schema';
