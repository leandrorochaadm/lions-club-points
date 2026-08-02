#!/usr/bin/env bash
# Aplica o esquema no banco do Supabase, na ordem das migrations.
#
#   ./tool/db.sh status      # o que ainda não foi aplicado neste banco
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

case "${1:-migrate}" in
  migrate) migrate ;;
  # Não altera nada: só compara o diretório com a tabela. Sai com código 1 se
  # houver pendência, para poder guardar um deploy.
  status) status ;;
  apply) apply ;;
  # As migrations antigas não são idempotentes (`create type` falha na
  # segunda vez), então reaplicar tudo para incluir uma nova não funciona num
  # banco que já foi criado. Este é o caminho para aplicar só o que faltou.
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
    psql "${CONN[@]}" --quiet --set ON_ERROR_STOP=1 --command \
      'drop schema public cascade; create schema public;
       grant usage on schema public to anon, authenticated, service_role;
       grant all on schema public to postgres;'
    migrate
    run supabase/seed.sql
    ;;
  *)
    echo "uso: $0 [migrate|status|seed|reset|file <arquivo.sql>]" >&2
    exit 1
    ;;
esac

echo 'pronto.'
