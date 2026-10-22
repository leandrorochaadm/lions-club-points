#!/usr/bin/env bash
# Roda o aplicativo com as chaves do `.env.local`.
#
#   ./tool/run.sh                     # Chrome, aplicativo de verdade
#   ./tool/run.sh --release           # qualquer argumento vai para o `flutter run`
#   ./tool/run.sh -d edge
#
# **Por que este script precisa existir.** `AppConfig.supabaseUrl` (e
# `AppConfig.pocketBaseUrl`) é um `String.fromEnvironment`, resolvido pelo **compilador**: o valor tem de
# existir na hora do build, e nenhum pacote que lê arquivo em tempo de execução
# o alimenta. A única fonte é `--dart-define`. O `.env.local` já estava aqui,
# mas só `tool/db.sh` o lia — do lado do Flutter não havia ponte, e digitar os
# defines a cada `run` é o tipo de coisa que se esquece.
#
# **Esquecer não falha alto, e é o que torna isto necessário.** Sem
# `SUPABASE_URL`, o cliente monta o endereço a partir de uma base vazia, que
# resolve contra a origem da própria página. O aplicativo sobe normalmente e só
# quebra no login, com um `404` em `localhost` que a tela traduz como
# "Usuário ou senha incorretos" — mandando procurar defeito na conta.
#
# **Não tem relação com a publicação.** O `deploy.yml` monta os `--dart-define`
# a partir dos segredos do GitHub e nunca chama este script; `.env.local` fica
# fora do versionamento e não existe no runner.
#
# Para ver as telas **sem banco nenhum**, este script não é o caminho:
#
#   fvm flutter run -d chrome -t lib/main_demo.dart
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

faltando=()
[[ -z "${SUPABASE_URL:-}" ]] && faltando+=('SUPABASE_URL')
[[ -z "${SUPABASE_ANON_KEY:-}" ]] && faltando+=('SUPABASE_ANON_KEY')
[[ -z "${POCKETBASE_URL:-}" ]] && faltando+=('POCKETBASE_URL')

if (( ${#faltando[@]} )); then
  echo "Preencha em .env.local: ${faltando[*]}" >&2
  echo 'As chaves do Supabase estão em Project Settings → API.' >&2
  echo 'POCKETBASE_URL é o endereço do servidor (local: tool/pb.sh serve, http://127.0.0.1:8090).' >&2
  exit 1
fi

# `PUBLIC_HOST` é opcional: `AppConfig` tem padrão, e ele só muda o link
# divulgável que as telas mandam copiar.
defines=(
  "--dart-define=SUPABASE_URL=${SUPABASE_URL}"
  "--dart-define=SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}"
  "--dart-define=POCKETBASE_URL=${POCKETBASE_URL}"
)
[[ -n "${PUBLIC_HOST:-}" ]] && defines+=("--dart-define=PUBLIC_HOST=${PUBLIC_HOST}")

# Só o endereço, nunca a chave: esta linha existe para você notar quando estiver
# apontando para o projeto errado — que é a outra metade do problema que este
# script resolve.
echo "── Supabase: ${SUPABASE_URL}"
echo "── PocketBase: ${POCKETBASE_URL}"

# Chrome por padrão, porque o alvo do projeto é web. Um `-d` nos argumentos
# vence, por vir depois.
exec fvm flutter run -d chrome "${defines[@]}" "$@"
