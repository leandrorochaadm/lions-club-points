-- ============================================================================
-- 0067 — The activity type that counts in the meeting streak
--
-- **What this migration is for.** Each activity type keeps the flag Conta na
-- sequência (`counts_for_streak`). A new club is born with it set only on
-- 'Reunião ordinária'; a club that already existed gets it on the type named
-- exactly 'Reunião ordinária', and a club that renamed that type gets it on
-- none. Only the board of the club changes the flag, through the existing
-- policy `activity_type_all`.
--
-- Re-runnable on purpose (the RLS test runs it again inside its transaction):
-- `add column if not exists`, `create or replace`, no `begin`/`commit`.
-- ============================================================================

-- REQ-082: the flag, unmarked by default
alter table activity_type add column if not exists counts_for_streak boolean not null default false;

-- REQ-082: clubs that already existed get the flag on 'Reunião ordinária'.
-- Archived or not: setting the flag does not touch `archived_at`, so the
-- trigger `activity_type_limit` (which only fires when a slot is consumed)
-- stays quiet even in a club at the ceiling.
update activity_type set counts_for_streak = true
 where name = 'Reunião ordinária' and not counts_for_streak;

-- REQ-082: same as in 0002, with 'Reunião ordinária' marked
create or replace function seed_default_activity_types()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- The scale and the names are explained in 0002. The only change here is
  -- the flag Conta na sequência, set on 'Reunião ordinária' alone. REQ-082
  insert into activity_type (club_id, name, description, default_points, counts_for_streak) values
    (new.id, 'Reunião ordinária',
     'Reunião regular do clube. Presença conta cheia, mesmo chegando atrasado.', 5, true),
    (new.id, 'Reunião de diretoria',
     'Reunião da diretoria do clube.', 3, false),
    (new.id, 'Evento do clube',
     'Jantar, bingo, confraternização ou aniversário do clube, na cidade.', 5, false),
    (new.id, 'Representação do clube',
     'Representou o clube em solenidade ou convite de outra entidade, na própria cidade.', 20, false),
    (new.id, 'Evento fora da cidade',
     'Viajou para representar o clube: visita a outro clube, evento distrital, convenção. Conte onde e o que houve.', 30, false),
    (new.id, 'Divulgação do Lions',
     'Divulgou o Lions em espaço público: feira, escola, praça. Conte onde, como e o impacto.', 30, false),
    (new.id, 'Formação leonística',
     'Concluiu curso, seminário ou capacitação do Lions.', 30, false),
    (new.id, 'Trazer associado novo',
     'Indicou um associado que efetivou o ingresso no clube.', 40, false),
    (new.id, 'Iniciativa criativa',
     'Algo criativo alinhado aos princípios e à missão do Lions. Conte onde, como e o impacto.', 40, false),
    (new.id, 'Captação de recursos',
     'Conseguiu dinheiro, insumos, produtos ou patrocínio para o clube. Conte onde, como e o impacto.', 50, false),
    (new.id, 'Campanha comunitária',
     'Criou, organizou e realizou campanha de caridade, voluntariado ou ação em prol da comunidade. Conte onde, como e o impacto.', 60, false);
  return new;
end;
$$;
