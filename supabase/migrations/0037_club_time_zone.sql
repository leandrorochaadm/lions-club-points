-- ============================================================================
-- 0037 — Club time zone
--
-- **What this migration is for.** Every deadline and every hour of a club is
-- counted on the club clock. `club.time_zone` keeps its IANA name, computed from
-- the IBGE code of the city or, without one, from the state.
--
-- ── Why a trigger ───────────────────────────────────────────────────────────
--
-- Whoever writes the club does not choose its time zone: the board can update
-- its own club row, so the trigger overwrites the column on every insert and
-- update.
-- ============================================================================

-- REQ-073
alter table club add column if not exists time_zone text not null default 'America/Sao_Paulo'
  check (time_zone in (
    'America/Sao_Paulo', 'America/Noronha', 'America/Manaus', 'America/Boa_Vista',
    'America/Porto_Velho', 'America/Cuiaba', 'America/Campo_Grande', 'America/Rio_Branco'
  ));

-- REQ-073: Fernando de Noronha first; then the state, taken from the first two
-- digits of the city code when there is one.
create or replace function club_time_zone_of(p_state text, p_city_ibge_code text)
returns text
language sql
immutable
set search_path = public
as $$
  select case
    when btrim(p_city_ibge_code) = '2605459' then 'America/Noronha'
    else case
      case
        when p_city_ibge_code is null then upper(btrim(p_state))
        else case left(btrim(p_city_ibge_code), 2)
          when '11' then 'RO'
          when '12' then 'AC'
          when '13' then 'AM'
          when '14' then 'RR'
          when '50' then 'MS'
          when '51' then 'MT'
        end
      end
      when 'AC' then 'America/Rio_Branco'
      when 'AM' then 'America/Manaus'
      when 'RR' then 'America/Boa_Vista'
      when 'RO' then 'America/Porto_Velho'
      when 'MT' then 'America/Cuiaba'
      when 'MS' then 'America/Campo_Grande'
      else 'America/Sao_Paulo'
    end
  end
$$;

revoke execute on function club_time_zone_of(text, text) from public, anon, authenticated;

-- `security definer`: the writer of the club cannot execute `club_time_zone_of`.
create or replace function set_club_time_zone()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.time_zone := club_time_zone_of(new.state, new.city_ibge_code);
  return new;
end;
$$;

-- A trigger function, never called directly.
revoke execute on function set_club_time_zone() from public, anon, authenticated;

create or replace trigger club_time_zone_set
  before insert or update on club
  for each row execute function set_club_time_zone();

-- Existing clubs. The `where` avoids an audit row for a club that does not change.
update club
   set time_zone = club_time_zone_of(state, city_ibge_code)
 where time_zone is distinct from club_time_zone_of(state, city_ibge_code);
