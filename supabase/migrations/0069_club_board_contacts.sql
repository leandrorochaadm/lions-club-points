-- ============================================================================
-- 0069 — The WhatsApp of the board for the members of the club
--
-- **What this migration is for.** `club_board_contacts()` gives the signed-in
-- member the people of the board of their own club who have a WhatsApp, for
-- the "Falar com a Diretoria" button (REQ-086, REQ-087).
--
-- - The member comes from `member_access` of `auth.uid()`: a member of another
--   club gets only their own board, and the board without a member access gets
--   no rows.
-- - Only the current rows of `club_access`: who left the board is gone from
--   the table, so they are gone from the list too.
-- - The WhatsApp is the digits of the board login (`<digits>@clube.invalid`);
--   for a login by username, the WhatsApp of the same person's member access;
--   without either, the person is out of the list.
-- - Only `authenticated` executes it: a person without sign in gets nothing.
--
-- Re-runnable on purpose: `create or replace`, no `begin`/`commit`.
-- ============================================================================

-- REQ-087
create or replace function club_board_contacts()
returns table (member_id uuid, full_name text, role text, whatsapp text)
language sql
stable
security definer
set search_path = public
as $$
  select contact.member_id, contact.full_name, contact.role, contact.whatsapp
    from (
      select ca.member_id,
             member_full_name(m)::text as full_name,
             ca.role::text as role,
             coalesce(substring(u.email from '^([0-9]{10,11})@clube\.invalid$'), board_ma.whatsapp) as whatsapp
        from member_access ma
        join club_access ca on ca.club_id = ma.club_id
        join member m on m.id = ca.member_id
        join auth.users u on u.id = ca.auth_user_id
        left join member_access board_ma on board_ma.member_id = ca.member_id
       where ma.auth_user_id = auth.uid()
    ) contact
   where contact.whatsapp is not null
   order by contact.role, contact.full_name;
$$;
revoke execute on function club_board_contacts() from public, anon, authenticated;
grant execute on function club_board_contacts() to authenticated;

notify pgrst, 'reload schema';
