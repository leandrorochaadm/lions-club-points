-- ============================================================================
-- 0020 — The platform admin flag travels with the account
--
-- **What this migration is for.** The app has to know, right at sign-in, where
-- the session lands: the platform admin has no club, so `/clube` shows the "no
-- club" screen, and the admin area is not linked from anywhere. Asking
-- `is_platform_admin()` after sign-in costs one more round trip on every login
-- and leaves the sign-in screen idle while it runs.
--
-- Here `platform_admin` is copied into the account's `app_metadata`
-- (`raw_app_meta_data` in `auth.users`). The sign-in response already carries
-- the account, so the app knows the answer without asking.
--
-- ── Why `app_metadata`, and why it is still not authorization ───────────────
--
-- `app_metadata` is written only by the server: the user can change their own
-- `user_metadata` through `updateUser`, but not this one. Even so, the flag
-- only picks the landing screen. Every admin function keeps opening with
-- `is_platform_admin()`, which reads the table — the flag is a copy, and a stale
-- copy at worst sends someone to the wrong first screen.
--
-- ── Why a trigger ───────────────────────────────────────────────────────────
--
-- `platform_admin` stays the single source of truth, edited by hand in the SQL
-- Editor. The trigger keeps the copy in step on insert, on delete and on an
-- `update` that moves the role to another account, so nobody has to remember a
-- second statement. The change shows up at the next sign-in (or token
-- refresh), when the account is read again.
-- ============================================================================

create or replace function sync_platform_admin_claim()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- DELETE, and the old account of an UPDATE that moves the role elsewhere.
  if tg_op in ('DELETE', 'UPDATE') then
    update auth.users
       set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) - 'platform_admin'
     where id = old.user_id;
  end if;

  -- INSERT, and the new account of that UPDATE.
  if tg_op in ('INSERT', 'UPDATE') then
    update auth.users
       set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb)
                               || '{"platform_admin": true}'::jsonb
     where id = new.user_id;
    return new;
  end if;

  return old;
end;
$$;

-- A trigger function, never called directly.
revoke execute on function sync_platform_admin_claim() from public, anon, authenticated;

drop trigger if exists platform_admin_claim on platform_admin;
create trigger platform_admin_claim
  after insert or delete or update of user_id on platform_admin
  for each row execute function sync_platform_admin_claim();

-- The admins that already exist.
update auth.users u
   set raw_app_meta_data = coalesce(u.raw_app_meta_data, '{}'::jsonb)
                           || '{"platform_admin": true}'::jsonb
 where exists (select 1 from platform_admin p where p.user_id = u.id);
