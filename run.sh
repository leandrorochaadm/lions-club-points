#!/usr/bin/env bash
# Roda o aplicativo com as chaves de `.env.local`.
#
#   ./run.sh                 # abre no Chrome
#   ./run.sh -d web-server   # sem abrir o navegador
#
# Existe para que ninguém precise decorar os três `--dart-define` — esquecer um
# deles faz o aplicativo subir sem conseguir falar com o banco, e o erro só
# aparece na primeira tela que lê dados.
set -euo pipefail

cd "$(dirname "$0")"

if [[ ! -f .env.local ]]; then
  echo 'Falta .env.local. Comece por: cp .env.local.example .env.local' >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
source .env.local
set +a

if [[ -z "${SUPABASE_URL:-}" || -z "${SUPABASE_ANON_KEY:-}" ]]; then
  echo 'SUPABASE_URL e SUPABASE_ANON_KEY precisam estar preenchidos em .env.local' >&2
  exit 1
fi

exec fvm flutter run -d chrome "$@" \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  --dart-define=PUBLIC_HOST="${PUBLIC_HOST:-https://lions-pontos.tektonsoftwares.workers.dev}"
