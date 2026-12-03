-- ============================================================================
-- 0026 — Member sign-in
--
-- **What this migration is for.** The app has to know, right at sign-in, that
-- the account belongs to a member, and then read the access of that member:
-- who the member is and which club to open.
--
-- `member: true` is copied into the account's `app_metadata`
-- (`raw_app_meta_data` in `auth.users`), as `0020` does with `platform_admin`.
--
-- The mark only picks the screen: **it is not authorization**. `member_access`
-- stays the single source of truth, guarded by RLS, and the member reads it
-- through `my_member_access()`, which filters by `auth.uid()`.
-- ============================================================================

-- REQ-001
create or replace function sync_member_claim()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  -- Mirror of `AuthRepository.memberClaim`.
  c_member_claim constant text := 'member';
begin
  -- DELETE, and the old account of an UPDATE that moves the access elsewhere.
  -- When the account itself is being deleted, no row matches and nothing happens.
  if tg_op in ('DELETE', 'UPDATE') then
    update auth.users
       set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) - c_member_claim
     where id = old.auth_user_id;
  end if;

  -- INSERT, and the new account of that UPDATE.
  if tg_op in ('INSERT', 'UPDATE') then
    update auth.users
       set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb)
                               || jsonb_build_object(c_member_claim, true)
     where id = new.auth_user_id;
    return new;
  end if;

  return old;
end;
$$;

drop trigger if exists member_claim on member_access;
create trigger member_claim
  after insert or delete or update of auth_user_id on member_access
  for each row execute function sync_member_claim();

-- `security definer` because the RLS of `club` and `member` only opens to the
-- board (`current_club_id()`).
-- REQ-001
create or replace function my_member_access()
returns table (
  id          uuid,
  club_id     uuid,
  club_name   text,
  club_slug   text,
  member_id   uuid,
  member_name text,
  whatsapp    text,
  created_at  timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select a.id, a.club_id, c.name::text, c.slug::text, a.member_id,
         (m.first_name || ' ' || m.last_name)::text, a.whatsapp, a.created_at
    from member_access a
    join member m on m.id = a.member_id
    join club c on c.id = a.club_id
   where a.auth_user_id = auth.uid();
$$;

-- Supabase grants `execute` to `anon` by name: revoking from `public` is not enough.
revoke execute on function sync_member_claim() from public, anon, authenticated;
revoke execute on function my_member_access() from public, anon, authenticated;
grant execute on function my_member_access() to authenticated;

-- The accesses that already exist.
update auth.users u
   set raw_app_meta_data = coalesce(u.raw_app_meta_data, '{}'::jsonb)
                           || '{"member": true}'::jsonb
 where exists (select 1 from member_access a where a.auth_user_id = u.id);

notify pgrst, 'reload schema';
