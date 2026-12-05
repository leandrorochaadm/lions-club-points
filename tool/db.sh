#!/usr/bin/env bash
# Aplica o esquema no banco do Supabase, na ordem das migrations.
#
#   ./tool/db.sh status      # o que ainda não foi aplicado neste banco
#   ./tool/db.sh verify      # o schema do banco é o que o repositório descreve?
#   ./tool/db.sh apply       # aplica só o que falta, na ordem
#   ./tool/db.sh migrate     # todas as migrations, da primeira à última
#   ./tool/db.sh file X.sql  # um arquivo só
#   ./tool/db.sh seed        # só a massa de dados de teste
#   ./tool/db.sh reset       # apaga o esquema, aplica tudo e semeia
#
# **O fluxo é `status` → `apply`, e quem lembra é o `pre-push`:** ele roda o
# `status` e cancela o push com migration pendente. Você não precisa lembrar de
# conferir; precisa rodar `apply` quando ele acusar.
#
# **Nenhum workflow aplica migration**, e é decisão registrada no `deploy.yml`:
# fazê-lo exigiria a senha do Postgres como segredo do repositório, o que daria
# DDL em produção a qualquer workflow. Enquanto todo push sair desta máquina, o
# hook cobre o mesmo caso sem essa credencial existir no GitHub.
#
# **Não existe "banco local de desenvolvimento" neste projeto.** O `.env.local`
# aponta para o Supabase hospedado, então rodar este script na sua máquina mexe
# no banco do clube — e a linha `── banco:` acima de cada execução existe para
# você notar isso.
#
# Para exercitar o esquema sem tocar em dado real há dois caminhos:
#
#   ./tool/db_test.sh                       # apaga e recria tudo, e roda a RLS
#   DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/postgres \
#     ./tool/db.sh status                   # o mesmo comando, outro destino
#
# O primeiro é o normal: ele aplica as migrations todas, em ordem, num banco
# descartável — `apply` ali não teria o que fazer. O segundo serve para provar
# o próprio `status`/`apply` antes de confiar neles em produção.
#
# Isso é resposta a um caso concreto. Aplicar arquivo por arquivo era o
# procedimento desde o começo, e em 2026-08-02 o Supabase ficou quatro
# migrations atrás sem ninguém notar — o painel do administrador respondia `404`
# numa função que não existia. O caso irmão é pior: a `0018` faltando devolvia
# "0 associados" em todos os clubes, sem erro nenhum. Schema atrasado mente
# calado.
#
# Lê `DATABASE_URL` de `.env.local` (Session pooler, do painel do Supabase).
# É a alternativa ao `supabase db push` enquanto a CLI não está instalada.
set -euo pipefail

cd "$(dirname "$0")/.."

# `.env.local` é a fonte normal. A conexão pelo ambiente continua aceita — é
# como se aponta este script para o banco descartável, sem editar arquivo:
#
#   DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/postgres \
#     ./tool/db.sh status
if [[ -f .env.local ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env.local
  set +a
elif [[ -z "${DATABASE_URL:-}" && -z "${PGPASSWORD:-}" ]]; then
  echo 'Falta .env.local. Comece por: cp .env.local.example .env.local' >&2
  echo '(Ou exporte DATABASE_URL / as PG*, para apontar a outro banco.)' >&2
  exit 1
fi

# A conexão vem das variáveis `PG*`, que o psql lê sozinho — assim a senha não
# precisa de codificação percentual nem aparece em linha de comando, onde
# qualquer `ps` a leria. `DATABASE_URL` continua aceita para quem já a tiver.
if [[ -z "${PGPASSWORD:-}" && -z "${DATABASE_URL:-}" ]]; then
  echo 'Preencha PGPASSWORD (ou DATABASE_URL) em .env.local' >&2
  exit 1
fi

# Argumento de conexão: vazio quando as PG* bastam.
CONN=("${DATABASE_URL:-}")
[[ -z "${DATABASE_URL:-}" ]] && CONN=()

# O outro lado do aviso de `db_test.sh`: os dois scripts imprimiam linhas
# idênticas, e nenhum dizia em que banco estava mexendo. Só o host — o corte no
# `@` descarta a senha da `DATABASE_URL`.
# **A ordem tem de ser a mesma de `CONN`.** Quando `DATABASE_URL` existe, é ela
# que o `psql` usa — anunciar o `PGHOST` do `.env.local` faria a linha apontar
# para produção enquanto o comando roda em outro banco, que é justamente o
# engano que este aviso existe para evitar. O corte no `@` descarta a senha.
destino="${DATABASE_URL:+${DATABASE_URL##*@}}"
echo "── banco: ${destino:-${PGHOST:-desconhecido}}"

run() {
  echo "── $1"
  # `ON_ERROR_STOP` é o que impede uma migration seguir depois de outra falhar,
  # deixando o banco pela metade sem ninguém perceber.
  psql "${CONN[@]}" --quiet --set ON_ERROR_STOP=1 --file "$1"
  registrar "$1"
}

# Anota a migration aplicada em `schema_migration` (criada pela `0019`).
#
# **Depois do `psql`, e não numa transação com ele.** Envolver a migration num
# `--single-transaction` mudaria o comportamento de arquivos que já existem, e
# o `ON_ERROR_STOP` acima já garante o essencial: erro aborta antes de chegar
# aqui, e a linha não é escrita.
#
# Silencioso quando a tabela ainda não existe — é o estado de qualquer banco
# antes da `0019`, inclusive no meio da própria aplicação dela.
registrar() {
  case "$1" in
    supabase/migrations/*.sql) ;;
    *) return 0 ;;  # seed e arquivos avulsos não são migration
  esac

  psql "${CONN[@]}" --quiet --tuples-only --no-align --command \
    "insert into schema_migration (filename) values ('$(basename "$1")')
     on conflict (filename) do nothing" >/dev/null 2>&1 || true
}

migrate() {
  for file in supabase/migrations/*.sql; do
    run "$file"
  done
}

# Diz o que ainda não foi aplicado neste banco.
#
# **É a pergunta que faltava.** Sem ela, migration esquecida só aparece como
# defeito na tela — um `404` num `rpc/`, ou pior, um zero calado numa contagem
# que a RLS não alcança.
# Exige o controle de migrations. Sem ele não há como saber o que falta, e
# adivinhar em banco com dado de clube não é opção.
exigir_controle() {
  psql "${CONN[@]}" --quiet --tuples-only --no-align --command \
    'select 1 from schema_migration limit 1' >/dev/null 2>&1 && return 0

  echo 'Sem controle de migrations neste banco: falta a 0019.' >&2
  echo 'Aplique na ordem, e só uma vez — daí em diante é automático:' >&2
  echo '  ./tool/db.sh file supabase/migrations/0018_admin_reads_member.sql' >&2
  echo '  ./tool/db.sh file supabase/migrations/0019_schema_migration.sql' >&2
  exit 1
}

# Ecoa, uma por linha, as migrations do diretório que ainda não foram
# aplicadas. Na ordem do nome, que é a ordem de aplicação.
pendentes() {
  local aplicadas
  aplicadas="$(psql "${CONN[@]}" --quiet --tuples-only --no-align \
    --command 'select filename from schema_migration')"

  for file in supabase/migrations/*.sql; do
    grep -qxF "$(basename "$file")" <<<"$aplicadas" || echo "$file"
  done
}

status() {
  exigir_controle
  local lista
  lista="$(pendentes)"

  if [[ -z "$lista" ]]; then
    echo 'em dia — nenhuma migration pendente.'
    return 0
  fi

  echo 'PENDENTE(S) neste banco:' >&2
  sed 's/^/  /' <<<"$lista" >&2
  echo >&2
  echo 'Para aplicar todas, na ordem:  ./tool/db.sh apply' >&2
  # Código de saída diferente de zero para servir de guarda em script.
  exit 1
}

# Aplica o que falta, na ordem, e para na primeira que falhar.
#
# **É o comando que o deploy roda.** Substitui aplicar arquivo por arquivo à
# mão — que era o procedimento desde o começo do projeto, e o motivo de o
# Supabase ter ficado quatro migrations atrás sem ninguém perceber.
apply() {
  exigir_controle
  local lista
  lista="$(pendentes)"

  if [[ -z "$lista" ]]; then
    echo 'em dia — nada a aplicar.'
    return 0
  fi

  while IFS= read -r file; do
    run "$file"
  done <<<"$lista"
}

# Tabelas de `public` sem `select` para `authenticated` **de propósito**: a
# migration delas faz `revoke all`, e o app só chega a elas por função
# `security definer`. O `verify` cobra o grant de todas as outras; tabela nova
# fechada assim entra nesta lista, na mesma mudança.
#
#   schema_migration    0019  manutenção; a versão do schema não se publica
#   membership_request  0022  pedido de entrada, só por função
#   access_link         0028  link de acesso; só algumas colunas têm grant
#   approval_reminder   0057  agenda dos lembretes, só do servidor
#   push_subscription   0058  inscrição de aviso no celular, só por função
#   poll_response       0061  resposta da enquete, só por função
#   poll_response_day   0061  idem, por dia
TABELAS_FECHADAS="'schema_migration', 'membership_request', 'access_link', 'approval_reminder',
  'push_subscription', 'poll_response', 'poll_response_day'"

# Afirma o que o schema **precisa ter**, em vez de comparar nomes de arquivo.
#
# **É a pergunta que o `status` não responde.** Ele compara os nomes do diretório
# com a tabela `schema_migration`, e migration editada no lugar — o que a
# refatoração de 2026-08-03 fez em sete arquivos — não muda nome nenhum. O
# `status` diria "em dia" com o schema novo e com o antigo, e é justamente o caso
# que custa caro: o app publicado contra um schema velho não quebra alto, dá `404`
# num `rpc/` ou devolve zero numa contagem, e a tela fica plausível.
#
# **Sem soma de verificação, de propósito** — o argumento da `0019` continua de pé:
# um `checksum` acusaria "o arquivo mudou depois de aplicado?", a resposta seria sim
# a cada comentário revisado, e alarme que dispara à toa é desligado. Aqui a
# pergunta é outra: as coisas que o app precisa existem?
#
# Cresce a cada mudança de schema. É o arquivo onde "o que este banco precisa ter"
# fica escrito uma vez, em vez de virar quatro consultas coladas à mão no painel.
verify() {
  local resultado
  resultado="$(psql "${CONN[@]}" --quiet --tuples-only --no-align --command "
    select case when
      to_regclass('global_cause') is not null
      and to_regclass('bonus_entry') is null
      and (select count(*) from global_cause) = 8
      and exists (select 1 from information_schema.columns
                   where table_name = 'activity_type' and column_name = 'description')
      and exists (select 1 from pg_trigger where tgname = 'activity_type_limit')
      and exists (select 1 from information_schema.columns
                   where table_name = 'activity' and column_name = 'note')
      and exists (select 1 from information_schema.columns
                   where table_name = 'activity' and column_name = 'global_cause_id')
      -- Privilegio de TABELA, e nao so de schema. Sem grant a RLS nunca e
      -- alcancada: o PostgREST responde 403 permission denied antes de avaliar
      -- politica nenhuma, e o sintoma parece defeito de RLS. E o caso que
      -- 'drop schema public cascade' produz, e que nenhum teste de RLS pega.
      -- Pelo oid, e nao montando 'public.'||nome: com o nome, o planejador pode
      -- avaliar has_table_privilege antes do filtro de schema e reclamar de uma
      -- tabela de catalogo que a consulta nem queria olhar.
      --
      -- Sem acento e sem crase nestes comentarios de proposito: eles vivem dentro
      -- de uma string com aspas duplas do shell, onde a crase e substituicao de
      -- comando -- o bash tentaria executar a palavra entre crases como programa.
      and not exists (select 1 from pg_class c
                       join pg_namespace n on n.oid = c.relnamespace
                      where n.nspname = 'public' and c.relkind = 'r'
                        -- As tabelas fechadas de proposito ficam de fora: lista
                        -- em TABELAS_FECHADAS, acima desta funcao.
                        and c.relname not in ($TABELAS_FECHADAS)
                        and not has_table_privilege('authenticated', c.oid, 'select'))
      -- RLS ligada em TODA tabela de public.
      --
      -- E a assercao mais importante deste comando. Privilegio amplo de tabela e
      -- premissa do desenho -- a RLS e a unica barreira entre clubes -- e uma
      -- tabela sem RLS herda esse privilegio e fica legivel por qualquer sessao
      -- autenticada, de qualquer clube. A falha e INVISIVEL: nada erra, nada
      -- responde 403, e o vazamento so aparece se alguem for olhar.
      --
      -- Os dois casos que quebram assim: migration nova que esquece o
      -- 'enable row level security', e um 'disable' rodado a mao para depurar e
      -- nunca desfeito. O rls_test.sql nao pega nenhum dos dois -- ele exercita
      -- as tabelas que conhece, e a que vaza e justamente a que ele nao conhece.
      and not exists (select 1 from pg_class c
                       join pg_namespace n on n.oid = c.relnamespace
                      where n.nspname = 'public' and c.relkind = 'r'
                        and not c.relrowsecurity)
    then 'ok' else 'DIVERGENTE' end")" || {
    # Sem rede, sem `.env.local` ou banco inalcançável: sai com 1 **sem** dizer
    # DIVERGENTE. O `pre-push` só barra a divergência confirmada, e confundir
    # "não consegui olhar" com "está errado" tornaria o hook um estorvo.
    echo 'não foi possível consultar o banco.' >&2
    return 1
  }

  if [[ "$resultado" == 'ok' ]]; then
    echo 'schema em dia — o banco tem o que o repositório descreve.'
    return 0
  fi

  echo 'DIVERGENTE: o schema do banco não é o que o repositório descreve.' >&2
  echo 'Confira, uma por uma:' >&2
  psql "${CONN[@]}" --command "
    select to_regclass('global_cause') is not null as causa_existe,
           to_regclass('bonus_entry')  is     null as avulso_sumiu,
           (select count(*) from global_cause) = 8 as causas_semeadas,
           exists (select 1 from information_schema.columns
                    where table_name = 'activity_type' and column_name = 'description') as descricao_existe,
           exists (select 1 from pg_trigger where tgname = 'activity_type_limit') as teto_existe,
           exists (select 1 from information_schema.columns
                    where table_name = 'activity' and column_name = 'note') as nota_existe,
           exists (select 1 from information_schema.columns
                    where table_name = 'activity' and column_name = 'global_cause_id') as causa_na_participacao,
           not exists (select 1 from pg_class c
                        join pg_namespace n on n.oid = c.relnamespace
                       where n.nspname = 'public' and c.relkind = 'r'
                         and c.relname not in ($TABELAS_FECHADAS)
                         and not has_table_privilege('authenticated', c.oid, 'select'))
             as tabelas_com_grant,
           not exists (select 1 from pg_class c
                        join pg_namespace n on n.oid = c.relnamespace
                       where n.nspname = 'public' and c.relkind = 'r'
                         and not c.relrowsecurity) as rls_em_todas" >&2
  echo >&2
  echo 'Reaplique as migrations:  ./tool/db.sh migrate' >&2
  exit 1
}

case "${1:-migrate}" in
  migrate) migrate ;;
  # Não altera nada: só compara o diretório com a tabela. Sai com código 1 se
  # houver pendência, para poder guardar um deploy.
  status) status ;;
  # Também não altera nada, e também sai com 1 quando reprova — pelo mesmo motivo
  # do `status`: serve de guarda em script.
  verify) verify ;;
  apply) apply ;;
  # Aplica um arquivo só. **Deixou de ser necessário** para incluir uma migration
  # nova: desde 2026-08-03 as 59 declarações que faltavam ganharam
  # `if not exists` / `or replace`, e `migrate` reaplica tudo sem erro num banco
  # que já existe. Fica porque continua útil para reaplicar um arquivo isolado
  # depois de editá-lo.
  #
  # A ressalva, para não virar promessa falsa: `if not exists` **não altera**
  # tabela que já existe com colunas diferentes. Coluna nova continua pedindo
  # `alter table ... add column if not exists`. Idempotência resolve *reaplicar*,
  # não *migrar dado*.
  file)
    [[ -n "${2:-}" ]] || { echo 'uso: ./tool/db.sh file <arquivo.sql>' >&2; exit 1; }
    run "$2"
    ;;
  seed) run supabase/seed.sql ;;
  reset)
    # `reset` apaga o schema inteiro. Num banco que atende um clube de verdade
    # isso é irreversível, e a diferença entre `migrate` e `reset` é uma letra.
    # A trava existe para que ninguém o execute de passagem.
    if [[ "${ALLOW_RESET:-}" != '1' ]]; then
      echo 'reset apaga TODO o schema public, inclusive dados reais.' >&2
      echo 'Se é mesmo o que você quer: ALLOW_RESET=1 ./tool/db.sh reset' >&2
      exit 1
    fi
    echo '── apagando o esquema público'
    # Recriar o schema é o único jeito de reaplicar migrations que criam tipos
    # e funções. Não toca em `auth`: as contas continuam existindo.
    #
    # **`drop schema` apaga os privilégios padrão do Supabase junto**, e isso
    # custou o app no ar em 2026-08-03. O projeto hospedado tem
    # `alter default privileges in schema public grant all on tables to anon,
    # authenticated, service_role` — é como cada tabela nova nasce alcançável, e
    # é a razão de a RLS poder ser a única barreira. Esses padrões vivem em
    # `pg_default_acl`, **presos ao schema**: apagar o schema apaga os padrões, as
    # tabelas das migrations nascem sem `grant` nenhum, e toda leitura responde
    # `403 permission denied` — não `200 []`, que é o que a RLS produziria.
    #
    # O sintoma engana: parece falha de política, e a política está certa. O
    # `rls_test.sql` **não pega** este caso, e não é descuido — ele roda
    # `supabase/test/0000_shim.sql`, que recria esses mesmos padrões para o banco
    # descartável imitar o hospedado. O shim é o que torna o teste honesto sobre
    # RLS, e é o que o torna cego para a ausência dos padrões.
    psql "${CONN[@]}" --quiet --set ON_ERROR_STOP=1 --command \
      'drop schema public cascade; create schema public;
       grant usage on schema public to anon, authenticated, service_role;
       grant all on schema public to postgres;
       alter default privileges in schema public
         grant all on tables to anon, authenticated, service_role;
       alter default privileges in schema public
         grant all on sequences to anon, authenticated, service_role;
       alter default privileges in schema public
         grant execute on functions to anon, authenticated, service_role;'
    migrate
    run supabase/seed.sql
    # Cinto e suspensório: os padrões acima cobrem o que as migrations criarem
    # depois deles, e estes `grant` cobrem o que já existe — inclusive se alguém
    # rodar `reset` num banco cujo schema não foi apagado por este script.
    psql "${CONN[@]}" --quiet --set ON_ERROR_STOP=1 --command \
      'grant all on all tables    in schema public to anon, authenticated, service_role;
       grant all on all sequences in schema public to anon, authenticated, service_role;
       -- E devolve o que a 0019 revoga de proposito: o grant amplo acima passa
       -- por cima dele, e sem esta linha a versao do schema ficaria legivel por
       -- qualquer sessao autenticada. Foi o que aconteceu no conserto manual de
       -- 2026-08-03, antes de esta linha existir.
       revoke all on schema_migration from anon, authenticated;'
    ;;
  *)
    echo "uso: $0 [migrate|status|verify|apply|seed|reset|file <arquivo.sql>]" >&2
    exit 1
    ;;
esac

echo 'pronto.'
