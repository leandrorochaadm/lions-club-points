-- ============================================================================
-- 0043 — Attendance status
--
-- **What this migration is for.** The member marks their own attendance, which
-- stays pending until the board approves it. Each attendance gets a day and a
-- status, and only approved ones count points in the ranking.
--
-- `mark_my_attendance` is `security definer` because the RLS of `attendance`
-- only opens to the board. The member and the club come from `member_access` of
-- `auth.uid()`, never from the caller.
-- ============================================================================

-- REQ-022: every attendance registered before this migration came from the board
alter table attendance add column if not exists status text not null default 'approved'
  constraint attendance_status_check check (status in ('pending', 'approved', 'rejected', 'canceled'));

-- REQ-022
alter table attendance add column if not exists day date;

-- The backfill runs without the user triggers: `attendance_year_open` would
-- refuse rows of a closed year and `attendance_audit` would record fake changes.
alter table attendance disable trigger user;
update attendance at set day = a.date from activity a where a.id = at.activity_id and at.day is null;
alter table attendance enable trigger user;

alter table attendance alter column day set not null;

-- REQ-022: an attendance registered without a day belongs to the activity start date
create or replace function attendance_default_day()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.day is null then
    new.day := (select a.date from activity a where a.id = new.activity_id);
  end if;
  return new;
end;
$$;

create or replace trigger attendance_default_day
  before insert on attendance
  for each row execute function attendance_default_day();

-- REQ-022: same function of `0004`, counting only approved attendance
create or replace function club_ranking(p_club_id uuid, p_year int)
returns table (
  member_id       uuid,
  full_name       text,
  points          int,
  participations  int,
  -- `rank_position`, e não `position`: `position` é palavra reservada no
  -- Postgres (a função `position(x in y)`), e usá-la exigiria aspas duplas em
  -- todo lugar que tocasse a coluna.
  rank_position   int
)
language sql
stable
as $$
  with directors as (
    -- **Ano em andamento: quem tem acesso agora.** Ler só `term` era um
    -- defeito, e ele acordava todo 1º de julho: a linha de `term` nasce apenas
    -- quando `club_access` muda (`register_term_for_access`, em `0002`), e na
    -- virada do ano leonístico nada muda — diretoria que continua a mesma não
    -- gera escrita nenhuma. Sem linha para o ano novo, o `not exists` não
    -- excluía ninguém, e presidente e secretário entravam no ranking. Pior: o
    -- extrato público é portoado pela presença no ranking (`public_statement`,
    -- mais abaixo), então o extrato do presidente ficava **legível por qualquer
    -- visitante anônimo** com o link. Ler o acesso vivo fecha os dois sem
    -- depender de um gatilho de calendário, que o Postgres não tem.
    select ca.member_id
      from club_access ca
     where ca.club_id = p_club_id
       and p_year = lions_year(current_date)
    union
    -- **Anos anteriores: o mandato congelado daquele ano.** Trocar a diretoria
    -- hoje não pode mexer num ranking já apurado e premiado — é a razão de
    -- `term` guardar o cargo por ano, em vez de ser um campo do associado. Para
    -- `p_year` passado a condição do ramo de cima é falsa, ele devolve zero
    -- linhas, e o ranking antigo sai exclusivamente de `term`.
    select t.member_id
      from term t
     where t.club_id = p_club_id
       and t.lions_year = p_year
  ),
  eligible as (
    select m.id, member_full_name(m) as full_name
      from member m
     where m.club_id = p_club_id
       and m.active
       and not exists (select 1 from directors d where d.member_id = m.id)
  ),
  from_attendance as (
    select at.member_id,
           count(*)::int      as n,
           sum(a.points)::int as pts
      from attendance at
      join activity a on a.id = at.activity_id
     where a.club_id = p_club_id
       and a.lions_year = p_year
       -- Cancelar a participação cancela os pontos junto: o registro continua
       -- no histórico, mas não entra em soma nenhuma.
       and a.canceled_at is null
       -- REQ-022: only approved attendance counts points
       and at.status = 'approved'
     group by at.member_id
  ),
  totals as (
    select e.id,
           e.full_name,
           coalesce(a.pts, 0) as points,
           coalesce(a.n, 0)   as participations
      from eligible e
      left join from_attendance a on a.member_id = e.id
  )
  select t.id,
         t.full_name,
         t.points,
         t.participations,
         rank() over (order by t.points desc, t.participations desc)::int
    from totals t
   order by t.points desc, t.participations desc, t.full_name;
$$;

-- REQ-022
create or replace function mark_my_attendance(p_activity_id uuid, p_day date)
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  v_member_id uuid;
  v_club_id   uuid;
begin
  select ma.member_id, ma.club_id into v_member_id, v_club_id
    from member_access ma
   where ma.auth_user_id = auth.uid();

  -- Same answer for a missing activity, another club's one and no member access:
  -- it does not reveal that the activity exists.
  if v_member_id is null
     or not exists (select 1 from activity a where a.id = p_activity_id and a.club_id = v_club_id) then
    return 'activity_not_found';
  end if;

  insert into attendance (club_id, activity_id, member_id, day, status, created_by)
  values (v_club_id, p_activity_id, v_member_id, p_day, 'pending', auth.uid());

  return 'marked';
end;
$$;

revoke execute on function mark_my_attendance(uuid, date) from public, anon, authenticated;
grant execute on function mark_my_attendance(uuid, date) to authenticated;

-- The return type changes: `create or replace` cannot do it.
drop function if exists member_activities();

-- REQ-018
-- REQ-022: each activity brings the attendances of the signed-in member
create function member_activities()
returns table (
  id          uuid,
  name        text,
  type_name   text,
  date        date,
  end_date    date,
  points      int,
  canceled_at timestamptz,
  attendances jsonb
)
language sql
stable
security definer
set search_path = public
as $$
  select a.id, a.name::text, t.name::text, a.date, a.end_date, a.points::int, a.canceled_at,
         (select coalesce(
                   jsonb_agg(
                     jsonb_build_object('id', at.id, 'activity_id', at.activity_id, 'member_id', at.member_id,
                                        'day', at.day, 'status', at.status)
                     order by at.day),
                   '[]'::jsonb)
            from attendance at
           where at.activity_id = a.id
             and at.member_id = ma.member_id)
    from activity a
    join activity_type t on t.id = a.activity_type_id
    join member_access ma on ma.club_id = a.club_id and ma.auth_user_id = auth.uid()
   order by a.date desc, a.created_at desc;
$$;

-- Supabase grants `execute` to `anon` by name: revoking from `public` is not enough.
revoke execute on function member_activities() from public, anon, authenticated;
grant execute on function member_activities() to authenticated;

notify pgrst, 'reload schema';
