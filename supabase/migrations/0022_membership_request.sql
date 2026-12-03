-- ============================================================================
-- 0022 — Membership request
--
-- **What this migration is for.** Whoever asks to sign up chooses a club and
-- sends name, WhatsApp and password. The request is stored as `pending`, with
-- the hash of the password, never the text.
--
-- ── Public exception ────────────────────────────────────────────────────────
--
-- `anon` can execute `submit_membership_request`, because whoever asks to sign
-- up has not signed in yet. It is a **write**, not a read: the table stays
-- closed to everybody (RLS with no policy plus `revoke all`), the function only
-- inserts one `pending` request and returns only the outcome text, with nobody's
-- data. There is no snapshot or search key because nothing is read. Supabase has
-- no per-function rate limit in SQL: that remains open.
-- ============================================================================

do $$ begin
  create type membership_request_status as enum ('pending', 'approved', 'rejected');
exception when duplicate_object then null;
end $$;

create table if not exists membership_request (
  id            uuid primary key default gen_random_uuid(),
  club_id       uuid not null references club(id) on delete cascade,
  -- First name and surname, spaces already normalized.
  full_name     text not null check (full_name ~ '^\S+( \S+)+$'),
  -- Digits only, with the area code.
  whatsapp      text not null check (whatsapp ~ '^[0-9]{10,11}$'),
  -- `crypt` (bcrypt) hash, never the password.
  password_hash text not null,
  status        membership_request_status not null default 'pending',
  created_at    timestamptz not null default now(),
  decided_at    timestamptz,
  check ((status = 'pending') = (decided_at is null))
);

create index if not exists membership_request_club_status_idx on membership_request (club_id, status);

-- No policy on purpose: only `security definer` functions touch the table.
alter table membership_request enable row level security;

revoke all on membership_request from public, anon, authenticated;

create or replace function submit_membership_request(
  p_club_id   uuid,
  p_full_name text,
  p_whatsapp  text,
  p_password  text
)
returns text
language plpgsql
volatile
security definer
set search_path = public, extensions
as $$
declare
  -- REQ-010. Duplicated on purpose in `PasswordPolicy.memberMinLength` (Dart):
  -- the database is the guard. Both count characters, not bytes.
  c_min_password_length constant int := 8;
  v_name text;
begin
  -- REQ-010
  if p_club_id is null or p_full_name is null or p_whatsapp is null or p_password is null then
    raise exception 'Preencha todos os dados do cadastro.' using errcode = '23514';
  end if;

  -- REQ-010: name and surname.
  v_name := regexp_replace(btrim(p_full_name), '\s+', ' ', 'g');
  if position(' ' in v_name) = 0 then
    raise exception 'Informe o nome e o sobrenome.' using errcode = '23514';
  end if;

  -- REQ-010: minimum password length, any character.
  if char_length(p_password) < c_min_password_length then
    raise exception 'A senha precisa ter pelo menos % caracteres.', c_min_password_length using errcode = '23514';
  end if;

  -- REQ-010: an unknown club fails on the foreign key.
  insert into membership_request (club_id, full_name, whatsapp, password_hash, status)
  values (
    p_club_id,
    v_name,
    regexp_replace(p_whatsapp, '\D', '', 'g'),
    extensions.crypt(p_password, extensions.gen_salt('bf')),
    'pending'
  );

  return 'submitted';
end;
$$;

revoke execute on function submit_membership_request(uuid, text, text, text) from public;
grant execute on function submit_membership_request(uuid, text, text, text) to anon, authenticated;
