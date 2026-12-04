-- ============================================================================
-- 0027 — Membership request status on sign in
--
-- **What this migration is for.** Whoever has a membership request has no
-- account yet, so the sign in is refused. This function lets the sign in screen
-- tell that the request is still awaiting approval.
--
-- ── Public exception ────────────────────────────────────────────────────────
--
-- `anon` can execute `membership_request_sign_in_status`. It does not read raw
-- data or list anything: it returns only the status of **one** request, and only
-- to whoever gives the WhatsApp **and** the password of that request (the key is
-- the password, known only to the author of the request). Internal fields never
-- leave (name, club, id, hash, dates). "No request" and "wrong password" get the
-- same `null` answer, so it does not reveal who asked. The table stays closed.
-- Supabase has no per-function rate limit in SQL: that remains open; bcrypt
-- makes each attempt expensive.
-- ============================================================================

create or replace function membership_request_sign_in_status(p_whatsapp text, p_password text)
returns text
language plpgsql
stable
security definer
set search_path = public, extensions
as $$
declare
  v_status text;
begin
  -- REQ-002: only the latest request of the number counts, and only with its password.
  select case when latest.password_hash = extensions.crypt(p_password, latest.password_hash)
              then latest.status::text end
    into v_status
    from (
      select r.status, r.password_hash
        from membership_request r
       where r.whatsapp = regexp_replace(p_whatsapp, '\D', '', 'g')
       order by r.created_at desc, r.id desc
       limit 1
    ) latest;

  return v_status;
end;
$$;

revoke execute on function membership_request_sign_in_status(text, text) from public;
grant execute on function membership_request_sign_in_status(text, text) to anon, authenticated;
