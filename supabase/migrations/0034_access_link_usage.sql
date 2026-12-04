-- ============================================================================
-- 0034 — Access link usage and access removal
--
-- **What this migration is for.** The board sees the previous access links of a
-- member of its own club, with who used each one, and removes the access that
-- the last used link created.
--
-- No function here is open to `anon`: there is no public exception.
-- ============================================================================

-- REQ-050
create or replace function member_access_links(p_member_id uuid)
returns table (
  id            uuid,
  club_id       uuid,
  member_id     uuid,
  created_at    timestamptz,
  used_at       timestamptz,
  used_whatsapp text,
  revoked_at    timestamptz,
  holds_access  boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
#variable_conflict use_column
declare
  v_club      uuid;
  v_last_used uuid;
begin
  select m.club_id into v_club from member m where m.id = p_member_id;

  -- Does not reveal whether a member of another club exists.
  if not found or v_club is distinct from current_club_id() then
    raise exception 'Este associado não é do seu clube.' using errcode = '42501';
  end if;

  -- REQ-050: each redemption replaces the whole access (REQ-016), so only the
  -- last used link holds the current one.
  if exists (select 1 from member_access a where a.member_id = p_member_id) then
    select l.id into v_last_used
      from access_link l
     where l.member_id = p_member_id and l.used_at is not null
     order by l.used_at desc, l.id desc
     limit 1;
  end if;

  return query
    select l.id, l.club_id, l.member_id, l.created_at, l.used_at, l.used_whatsapp::text, l.revoked_at,
           l.id is not distinct from v_last_used
      from access_link l
     where l.member_id = p_member_id
     order by l.created_at desc, l.id desc;
end;
$$;

-- REQ-050
create or replace function remove_member_access(p_link_id uuid)
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  c_removed   constant text := 'removed';
  c_no_access constant text := 'no_access';
  v_link      access_link%rowtype;
  v_access    member_access%rowtype;
  v_last_used uuid;
begin
  -- The row lock makes a removal wait for a redemption or a cancellation of the
  -- same link.
  select * into v_link from access_link l where l.id = p_link_id for update;

  -- Does not reveal whether a link of another club exists.
  if not found or v_link.club_id is distinct from current_club_id() then
    raise exception 'Este link não é do seu clube.' using errcode = '42501';
  end if;

  select * into v_access from member_access a where a.member_id = v_link.member_id for update;
  if not found or v_link.used_at is null then
    return c_no_access;
  end if;

  -- Read after the access is locked, so a newer redemption is already visible.
  select l.id into v_last_used
    from access_link l
   where l.member_id = v_link.member_id and l.used_at is not null
   order by l.used_at desc, l.id desc
   limit 1;
  if v_last_used is distinct from v_link.id then
    return c_no_access;
  end if;

  -- The cascade removes `member_access`, the identities and the sessions.
  delete from auth.users u where u.id = v_access.auth_user_id;

  return c_removed;
end;
$$;

revoke execute on function member_access_links(uuid) from public, anon, authenticated;
grant execute on function member_access_links(uuid) to authenticated;
revoke execute on function remove_member_access(uuid) from public, anon, authenticated;
grant execute on function remove_member_access(uuid) to authenticated;

notify pgrst, 'reload schema';
