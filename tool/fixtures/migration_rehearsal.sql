-- ============================================================================
-- Massa extra para o ensaio da cópia de dados (Postgres de origem → PocketBase)
--
-- Para que serve: o `seed.sql` não tem contas, acessos nem convites, e sem eles
-- o ensaio não prova a parte mais arriscada da cópia (quem entra no clube e com
-- qual prova). Este arquivo cobre esses casos e alguns estados de borda.
--
-- Quando rodar: depois do `seed.sql`, **só em banco descartável**. Nunca em
-- produção.
--
-- O que cada bloco prova:
--   contas        → só `@clube.invalid` migra; admin e conta de outro domínio ficam de fora
--   club_access   → dois acessos em A, cada um com o convite que o gerou
--   club_invite   → fundador, parceiro, órfão (sai revogado), pendente,
--                   fundador sem clube (não é revogado) e revogado de origem
--   year_status   → ano reaberto no clube B
--   club B        → clube bloqueado
--   atividade     → cancelada, com causa global
-- ============================================================================

do $$
declare
  v_club_a    uuid;
  v_club_b    uuid;
  v_u1        uuid;
  v_u2        uuid;
  v_u3        uuid;
  v_u5        uuid;
  v_admin     uuid;
  v_activity  uuid;
  v_year      int := lions_year(current_date);
begin
  select id into v_club_a from club where slug = 'modelo-7k2m';
  select id into v_club_b from club where slug = 'vizinho-3p9x';

  -- ── Contas ─────────────────────────────────────────────────────────────
  insert into auth.users (email, raw_user_meta_data, created_at)
  values ('69999990001@clube.invalid', '{"aviso_dirigente_lido": true}'::jsonb, now())
  returning id into v_u1;
  insert into auth.users (email, raw_user_meta_data, created_at)
  values ('69999990002@clube.invalid', '{}'::jsonb, now())
  returning id into v_u2;
  insert into auth.users (email, raw_user_meta_data, created_at)
  values ('69999990003@clube.invalid', '{}'::jsonb, now())
  returning id into v_u3;
  insert into auth.users (email, raw_user_meta_data, created_at)
  values ('69999990005@clube.invalid', '{}'::jsonb, now())
  returning id into v_u5;
  insert into auth.users (email, raw_user_meta_data, created_at)
  values ('admin@exemplo.com', '{}'::jsonb, now())
  returning id into v_admin;
  insert into auth.users (email, raw_user_meta_data, created_at)
  values ('fulano@exemplo.com', '{}'::jsonb, now());

  insert into platform_admin (user_id) values (v_admin);

  -- ── Acessos do clube A ─────────────────────────────────────────────────
  insert into club_access (club_id, role, member_id, auth_user_id)
  select v_club_a, 'president', m.id, v_u1
    from member m
   where m.club_id = v_club_a and m.first_name = 'Maria' and m.last_name = 'Silva';
  insert into club_access (club_id, role, member_id, auth_user_id)
  select v_club_a, 'secretary', m.id, v_u2
    from member m
   where m.club_id = v_club_a and m.first_name = 'Carlos' and m.last_name = 'Souza';

  -- ── Convites ───────────────────────────────────────────────────────────
  insert into club_invite (code, kind, role, club_id, created_by, claimed_at, claimed_by,
                           first_name, last_name, whatsapp)
  values ('LIONS-FNDA23', 'founder', 'president', v_club_a, v_admin,
          now() - interval '30 days', v_u1, 'Maria', 'Silva', '69999990001');
  insert into club_invite (code, kind, role, club_id, created_by, claimed_at, claimed_by,
                           first_name, last_name, whatsapp)
  values ('LIONS-PRTA45', 'partner', 'secretary', v_club_a, v_u1,
          now() - interval '29 days', v_u2, 'Carlos', 'Souza', '69999990002');
  -- Reivindicado, mas o acesso foi apagado: tem de sair revogado.
  insert into club_invite (code, kind, role, club_id, created_by, claimed_at, claimed_by,
                           first_name, last_name, whatsapp)
  values ('LIONS-PRTB67', 'partner', 'president', v_club_b, v_admin,
          now() - interval '20 days', v_u3, 'Joana', 'Ribeiro', '69999990003');
  insert into club_invite (code, kind, role, club_id, created_by, expires_at)
  values ('LIONS-PNDA89', 'partner', 'secretary', v_club_a, v_u1, now() + interval '7 days');
  -- Cadastro do clube pendente: fundador sem clube não é revogado.
  insert into club_invite (code, kind, role, created_by, claimed_at, claimed_by,
                           first_name, last_name, whatsapp)
  values ('LIONS-FNDP23', 'founder', 'secretary', v_admin,
          now() - interval '1 day', v_u5, 'Paulo', 'Alves', '69999990005');
  insert into club_invite (code, kind, role, club_id, created_by, revoked_at)
  values ('LIONS-RVKB45', 'partner', 'secretary', v_club_b, v_admin, now() - interval '10 days');
  insert into club_invite (code, kind, note, created_by)
  values ('LIONS-FNDN67', 'founder', 'Lions de Teste — falei com o Paulo', v_admin);

  -- ── Ano reaberto no clube B ────────────────────────────────────────────
  insert into lions_year_status (club_id, lions_year, closed_at, reopened_at, reopened_by)
  values (v_club_b, v_year - 1, null, now(), v_admin);

  -- ── Atividade cancelada, com causa global ──────────────────────────────
  select a.id into v_activity
    from activity a
   where a.club_id = v_club_a and a.global_cause_id is not null
   order by a.date desc
   limit 1;
  update activity
     set canceled_at = now(), canceled_by = v_u1
   where id = v_activity;

  -- ── Clube B bloqueado (por último: o bloqueio trava escritas no clube) ─
  update club set blocked_at = now() where id = v_club_b;
end;
$$;
