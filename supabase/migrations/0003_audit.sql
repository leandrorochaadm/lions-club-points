-- ============================================================================
-- 0003 — Histórico por gatilho
--
-- Nada é apagado; a correção fica ao lado do original. O registro é feito por
-- gatilho, **nunca pelo app**: um gatilho cobre inclusive os caminhos que ainda
-- não existem, enquanto auditoria escrita no app cobre só os que alguém
-- lembrou de instrumentar.
-- ============================================================================

create or replace function write_audit_log()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_before jsonb := case when tg_op = 'INSERT' then null else to_jsonb(old) end;
  v_after  jsonb := case when tg_op = 'DELETE' then null else to_jsonb(new) end;
  v_row    jsonb := coalesce(v_after, v_before);
begin
  insert into audit_log (club_id, entity, entity_id, action, before, after, actor)
  values (
    -- A tabela `club` é o próprio clube; as demais carregam `club_id`.
    case when tg_table_name = 'club'
         then (v_row ->> 'id')::uuid
         else (v_row ->> 'club_id')::uuid end,
    tg_table_name,
    (v_row ->> 'id')::uuid,
    lower(tg_op),
    v_before,
    v_after,
    auth.uid()
  );
  return null;
end;
$$;

-- Cobertura exigida pelos requisitos: associados, tipos de participação,
-- participações e presenças. Estendida a tudo o que altera pontuação ou acesso —
-- inclusive as três ações excepcionais do administrador da plataforma
-- (bloqueio de clube, reabertura de ano, devolução de acesso), que passam por
-- `club`, `lions_year_status` e `club_access`.
create or replace trigger club_audit
  after insert or update or delete on club
  for each row execute function write_audit_log();

create or replace trigger member_audit
  after insert or update or delete on member
  for each row execute function write_audit_log();

create or replace trigger activity_type_audit
  after insert or update or delete on activity_type
  for each row execute function write_audit_log();

create or replace trigger activity_audit
  after insert or update or delete on activity
  for each row execute function write_audit_log();

create or replace trigger attendance_audit
  after insert or update or delete on attendance
  for each row execute function write_audit_log();

-- Tabela **global**: não tem `club_id`, e a linha de auditoria dela sai com
-- `club_id` nulo. Consequência prática, escrita aqui porque não é óbvia: o
-- índice de `audit_log` é `(club_id, entity, entity_id)`, e toda consulta de
-- auditoria do app filtra por clube — as causas globais **não aparecem em
-- nenhuma delas**. Quem for auditar a lista de causas consulta por `entity`:
--
--   select occurred_at, action, actor, before, after
--     from audit_log
--    where entity = 'global_cause'
--    order by occurred_at desc;
--
-- O gatilho existe justamente porque este é o caso em que o registro importa
-- mais: a lista é escrita pelo administrador da plataforma direto no banco, sem
-- tela e sem revisão, e o `audit_log` é o único rastro de quem mexeu nela.
create or replace trigger global_cause_audit
  after insert or update or delete on global_cause
  for each row execute function write_audit_log();

create or replace trigger club_access_audit
  after insert or update or delete on club_access
  for each row execute function write_audit_log();

create or replace trigger term_audit
  after insert or update or delete on term
  for each row execute function write_audit_log();

-- `lions_year_status` tem chave composta e não tem coluna `id`; o gatilho
-- genérico registraria `entity_id` nulo, então usa uma variante própria que
-- guarda o ano no lugar.
create or replace function write_year_status_audit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row jsonb := coalesce(to_jsonb(new), to_jsonb(old));
begin
  insert into audit_log (club_id, entity, entity_id, action, before, after, actor)
  values (
    (v_row ->> 'club_id')::uuid,
    'lions_year_status',
    null,
    lower(tg_op),
    case when tg_op = 'INSERT' then null else to_jsonb(old) end,
    case when tg_op = 'DELETE' then null else to_jsonb(new) end,
    auth.uid()
  );
  return null;
end;
$$;

create or replace trigger lions_year_status_audit
  after insert or update or delete on lions_year_status
  for each row execute function write_year_status_audit();
