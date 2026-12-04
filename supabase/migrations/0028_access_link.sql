-- ============================================================================
-- 0028 — Access link
--
-- **What this migration is for.** The board of a club (president or secretary,
-- through `club_access`) issues the access link of a member of its club. Only
-- the hash of the token is stored; the token is returned once.
--
-- No function here is open to `anon`: there is no public exception.
-- `access_link` is read by the board of the club and is written only by a
-- `security definer` function.
-- ============================================================================

create table if not exists access_link (
  id            uuid primary key default gen_random_uuid(),
  club_id       uuid not null references club(id) on delete cascade,
  member_id     uuid not null,
  token_hash    text not null unique,
  created_at    timestamptz not null default now(),
  created_by    uuid references auth.users(id) on delete set null,
  used_at       timestamptz,
  used_whatsapp text check (used_whatsapp ~ '^[0-9]{10,11}$'),
  revoked_at    timestamptz,
  -- The member belongs to the same club.
  foreign key (member_id, club_id) references member(id, club_id) on delete cascade,
  check ((used_at is null) = (used_whatsapp is null))
);

create index if not exists access_link_member_id_created_at_idx on access_link (member_id, created_at);

alter table access_link enable row level security;

-- `token_hash` is not granted: nobody reads it through the API.
revoke all on access_link from public, anon, authenticated;
grant select (id, club_id, member_id, created_at, created_by, used_at, used_whatsapp, revoked_at)
  on access_link to authenticated;

drop policy if exists access_link_read on access_link;
create policy access_link_read on access_link for select to authenticated
  using (club_id = current_club_id());

-- ── Issuing ─────────────────────────────────────────────────────────────────

-- REQ-047
create or replace function issue_access_link(p_member_id uuid)
returns table (
  id            uuid,
  club_id       uuid,
  member_id     uuid,
  created_at    timestamptz,
  used_at       timestamptz,
  used_whatsapp text,
  revoked_at    timestamptz,
  token         text
)
language plpgsql
volatile
security definer
set search_path = public, extensions
as $$
#variable_conflict use_column
declare
  c_token_bytes    constant int := 32;
  c_hash_algorithm constant text := 'sha256';
  v_member member%rowtype;
  v_token  text;
begin
  select * into v_member from member m where m.id = p_member_id;

  -- Does not reveal whether the member exists.
  if not found or v_member.club_id is distinct from current_club_id() then
    raise exception 'Este associado não é do seu clube.' using errcode = '42501';
  end if;

  v_token := encode(extensions.gen_random_bytes(c_token_bytes), 'hex');

  return query
    insert into access_link as l (club_id, member_id, token_hash, created_by)
    values (
      v_member.club_id,
      v_member.id,
      encode(extensions.digest(v_token, c_hash_algorithm), 'hex'),
      auth.uid()
    )
    returning l.id, l.club_id, l.member_id, l.created_at, l.used_at, l.used_whatsapp, l.revoked_at, v_token;
end;
$$;

-- Supabase grants `execute` to `anon` by name: revoking from `public` is not enough.
revoke execute on function issue_access_link(uuid) from public, anon, authenticated;
grant execute on function issue_access_link(uuid) to authenticated;

notify pgrst, 'reload schema';
