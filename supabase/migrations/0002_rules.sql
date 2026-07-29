-- ============================================================================
-- 0002 — Regras garantidas pelo banco
--
-- O banco é o **guardião** das regras; o `domain/` em Dart é a expressão delas
-- para a interface. A duplicação é intencional: o banco garante mesmo que o
-- app erre, e fecha o caminho do acesso direto à API.
--
-- Códigos de erro próprios, lidos por `core/error/error_mapper.dart`:
--   P0002 — escrita em ano leonístico encerrado
--   P0003 — clube bloqueado pelo administrador
-- ============================================================================

-- ── Ano encerrado trava a escrita ───────────────────────────────────────────

create or replace function assert_year_open()
returns trigger
language plpgsql
as $$
declare
  v_club_id     uuid;
  v_year        int;
  v_activity_id uuid;
  v_closed      timestamptz;
begin
  -- `NEW` não existe num gatilho de DELETE: referenciar seus campos ali é erro
  -- de execução, não nulo. Daí a separação explícita dos dois caminhos.
  if tg_op = 'DELETE' then
    v_club_id := old.club_id;
  else
    v_club_id := new.club_id;
  end if;

  -- O ano vem da própria linha quando ela tem data; da atividade, no caso da
  -- presença — que não tem data própria.
  if tg_table_name = 'attendance' then
    if tg_op = 'DELETE' then
      v_activity_id := old.activity_id;
    else
      v_activity_id := new.activity_id;
    end if;
    select a.lions_year into v_year
      from activity a
     where a.id = v_activity_id;
  -- O ano vem de `lions_year(date)`, e **não** de `new.lions_year`: num
  -- gatilho BEFORE INSERT a coluna gerada ainda não foi calculada, e vale
  -- `null`. A comparação `lions_year = null` não casa com nada, e a escrita em
  -- ano encerrado passaria sem erro nenhum — a trava simplesmente não valeria.
  elsif tg_op = 'DELETE' then
    v_year := lions_year(old.date);
  else
    v_year := lions_year(new.date);
  end if;

  select s.closed_at into v_closed
    from lions_year_status s
   where s.club_id = v_club_id
     and s.lions_year = v_year;

  if v_closed is not null then
    raise exception 'O ano % foi encerrado.', v_year
      using errcode = 'P0002';
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

create trigger activity_year_open
  before insert or update or delete on activity
  for each row execute function assert_year_open();

create trigger attendance_year_open
  before insert or update or delete on attendance
  for each row execute function assert_year_open();

create trigger bonus_entry_year_open
  before insert or update or delete on bonus_entry
  for each row execute function assert_year_open();

-- ── Clube bloqueado não recebe escrita ──────────────────────────────────────

create or replace function assert_club_active()
returns trigger
language plpgsql
as $$
declare
  v_club_id uuid;
begin
  if tg_op = 'DELETE' then
    v_club_id := old.club_id;
  else
    v_club_id := new.club_id;
  end if;

  if exists (select 1 from club c where c.id = v_club_id and c.blocked_at is not null) then
    raise exception 'Clube bloqueado.' using errcode = 'P0003';
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

create trigger activity_club_active
  before insert or update or delete on activity
  for each row execute function assert_club_active();

create trigger attendance_club_active
  before insert or update or delete on attendance
  for each row execute function assert_club_active();

create trigger bonus_entry_club_active
  before insert or update or delete on bonus_entry
  for each row execute function assert_club_active();

create trigger member_club_active
  before insert or update or delete on member
  for each row execute function assert_club_active();

-- ── O slug nunca muda ───────────────────────────────────────────────────────

create or replace function assert_slug_immutable()
returns trigger
language plpgsql
as $$
begin
  if new.slug is distinct from old.slug then
    raise exception 'O endereço do clube não pode ser alterado.'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create trigger club_slug_immutable
  before update on club
  for each row execute function assert_slug_immutable();

-- ── Coerência do club_id nas tabelas filhas ─────────────────────────────────

-- `attendance.club_id` é redundante com `activity.club_id`. A redundância
-- serve à RLS uniforme; este gatilho impede que ela fique inconsistente e abra
-- um caminho de vazamento entre clubes.
create or replace function assert_attendance_club_matches()
returns trigger
language plpgsql
as $$
begin
  if new.club_id is distinct from (select a.club_id from activity a where a.id = new.activity_id)
     or new.club_id is distinct from (select m.club_id from member m where m.id = new.member_id) then
    raise exception 'Presença de outro clube.' using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger attendance_club_matches
  before insert or update on attendance
  for each row execute function assert_attendance_club_matches();

create or replace function assert_bonus_entry_club_matches()
returns trigger
language plpgsql
as $$
begin
  if new.club_id is distinct from (select r.club_id from bonus_reason r where r.id = new.bonus_reason_id)
     or new.club_id is distinct from (select m.club_id from member m where m.id = new.member_id) then
    raise exception 'Lançamento de outro clube.' using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger bonus_entry_club_matches
  before insert or update on bonus_entry
  for each row execute function assert_bonus_entry_club_matches();

-- ── Tipos de atividade padrão ───────────────────────────────────────────────

-- Um clube recém-criado já tem os três tipos disponíveis: o secretário cadastra
-- a primeira atividade sem precisar criar nenhum.
-- `security definer` é obrigatório aqui: o gatilho roda no cadastro do clube,
-- quando o presidente ainda não tem vínculo de acesso e `current_club_id()` é
-- nulo. Sem isso, a política de `activity_type` recusaria a inserção e o
-- cadastro inteiro falharia.
create or replace function seed_default_activity_types()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into activity_type (club_id, name, default_points) values
    (new.id, 'Reunião ordinária', 10),
    (new.id, 'Evento', 20),
    (new.id, 'Campanha', 15);
  return new;
end;
$$;

create trigger club_default_activity_types
  after insert on club
  for each row execute function seed_default_activity_types();

-- ── Mandato acompanha o acesso ──────────────────────────────────────────────

-- Conceder acesso registra o mandato do ano em andamento — é o que tira o
-- associado do ranking daquele ano. Revogar o acesso não apaga o mandato: o
-- vínculo cargo↔ano é histórico, e apagá-lo alteraria um ranking já apurado.
-- `security definer` pelo mesmo motivo do gatilho anterior: na concessão do
-- primeiro acesso, o vínculo que a política de `term` consulta ainda está sendo
-- criado.
create or replace function register_term_for_access()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_year int := lions_year(current_date);
begin
  insert into term (club_id, lions_year, role, member_id)
  values (new.club_id, v_year, new.role, new.member_id)
  on conflict (club_id, lions_year, role)
    do update set member_id = excluded.member_id;
  return new;
end;
$$;

create trigger club_access_registers_term
  after insert or update of member_id on club_access
  for each row execute function register_term_for_access();
