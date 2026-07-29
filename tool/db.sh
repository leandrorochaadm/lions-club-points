#!/usr/bin/env bash
# Aplica o esquema no banco do Supabase, na ordem das migrations.
#
#   ./tool/db.sh migrate     # só as migrations
#   ./tool/db.sh file X.sql  # um arquivo só
#   ./tool/db.sh seed        # só a massa de dados de teste
#   ./tool/db.sh reset       # apaga o esquema, aplica tudo e semeia
#
# Lê `DATABASE_URL` de `.env.local` (Session pooler, do painel do Supabase).
# É a alternativa ao `supabase db push` enquanto a CLI não está instalada.
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ ! -f .env.local ]]; then
  echo 'Falta .env.local. Comece por: cp .env.local.example .env.local' >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
source .env.local
set +a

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

run() {
  echo "── $1"
  # `ON_ERROR_STOP` é o que impede uma migration seguir depois de outra falhar,
  # deixando o banco pela metade sem ninguém perceber.
  psql "${CONN[@]}" --quiet --set ON_ERROR_STOP=1 --file "$1"
}

migrate() {
  for file in supabase/migrations/*.sql; do
    run "$file"
  done
}

case "${1:-migrate}" in
  migrate) migrate ;;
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
    echo "uso: $0 [migrate|seed|reset|file <arquivo.sql>]" >&2
    exit 1
    ;;
esac

echo 'pronto.'
