#!/usr/bin/env bash
# Compila e publica o PWA na Cloudflare com as chaves de `.env.local`.
#
#   ./deploy.sh
#
# O caminho normal de publicação é o GitHub Actions
# (`.github/workflows/deploy.yml`); este script existe para publicar da máquina
# quando for preciso — e para que ninguém publique um `build/web` velho, que é o
# erro fácil de cometer: `wrangler deploy` sobe o que está na pasta, sem saber
# com quais `--dart-define` aquilo foi compilado.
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

if [[ -z "${SUPABASE_URL:-}" || -z "${SUPABASE_ANON_KEY:-}" || -z "${POCKETBASE_URL:-}" ]]; then
  echo 'SUPABASE_URL, SUPABASE_ANON_KEY e POCKETBASE_URL precisam estar preenchidos em .env.local' >&2
  exit 1
fi

fvm flutter build web --release \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  --dart-define=POCKETBASE_URL="$POCKETBASE_URL" \
  --dart-define=PUBLIC_HOST="${PUBLIC_HOST:-https://lions-pontos.tektonsoftwares.workers.dev}"

exec npx --yes wrangler@4 deploy "$@"
