-- ============================================================================
-- 0021 — Clubs of a city
--
-- **What this migration is for.** Whoever is signing up chooses a city and then
-- one of its clubs. The club gets the IBGE code of its city, and
-- `clubs_in_city` lists the clubs of one city.
--
-- ── Public exception ────────────────────────────────────────────────────────
--
-- `anon` can execute `clubs_in_city`, because the sign-up screen is opened by
-- whoever has not signed in yet. The `club` table stays closed to them: the
-- function returns only `id` and `name`, requires the city code and never lists
-- every club.
--
-- ── Why a trigger ───────────────────────────────────────────────────────────
--
-- The column is the search key of that public read, so the author of a club row
-- must not control it: otherwise an officer could list their club in any city,
-- and any account could create a fake club in one. Only the platform admin (or
-- the database owner, with no session) writes it.
-- ============================================================================

alter table club add column if not exists city_ibge_code text
  check (city_ibge_code ~ '^[0-9]{7}$');

create index if not exists club_city_ibge_code_idx on club (city_ibge_code);

create or replace function assert_city_ibge_code_guarded()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_changed boolean;
begin
  -- `old` does not exist on INSERT, hence the two branches.
  if tg_op = 'INSERT' then
    v_changed := new.city_ibge_code is not null;
  else
    v_changed := new.city_ibge_code is distinct from old.city_ibge_code;
  end if;

  if v_changed and auth.uid() is not null and not is_platform_admin() then
    raise exception 'Só o administrador da plataforma muda a cidade do clube.'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

-- A trigger function, never called directly.
revoke execute on function assert_city_ibge_code_guarded() from public, anon, authenticated;

create or replace trigger club_city_ibge_code_guarded
  before insert or update on club
  for each row execute function assert_city_ibge_code_guarded();

-- REQ-008: all clubs of a city, blocked ones included. No `order by`: the order
-- belongs to the domain.
create or replace function clubs_in_city(p_city_ibge_code text)
returns table (id uuid, name text)
language sql
stable
security definer
set search_path = public
as $$
  select c.id, c.name
    from club c
   where c.city_ibge_code = btrim(p_city_ibge_code);
$$;

revoke execute on function clubs_in_city(text) from public;
grant execute on function clubs_in_city(text) to anon, authenticated;
