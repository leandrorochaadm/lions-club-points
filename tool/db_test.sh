#!/usr/bin/env bash
# Testa a RLS num banco descartável: aplica o ambiente de teste, o esquema e a
# massa, e roda os casos de `supabase/test/rls_test.sql`.
#
#   ./tool/db_test.sh
#   TEST_DATABASE_URL=postgres://postgres:postgres@127.0.0.1:5432/postgres ./tool/db_test.sh
#
# Não confundir com `tool/db.sh`, que aplica o esquema no projeto **hospedado**.
# Este script **apaga o schema `public` inteiro** antes de começar: os casos
# dependem da massa de `seed.sql` estar exatamente como versionada, e resto de
# execução anterior daria falso verde ou falso vermelho.
set -euo pipefail

cd "$(dirname "$0")/.."

# **Este script não recebe argumento nenhum**, e recusar é o ponto.
# `migrate|seed|reset|file` é a gramática do `db.sh`. Sem esta recusa,
# `./tool/db_test.sh migrate` rodava a suíte inteira no banco local **em
# silêncio**, imprimindo as mesmas linhas `── supabase/migrations/*.sql` que o
# `db.sh` imprime: quem queria aplicar o esquema no projeto hospedado saía
# convencido de que tinha aplicado. Foi assim que a `0014` e as três seguintes
# ficaram só no banco de teste, e o painel do administrador respondeu `404` até
# alguém conferir função por função.
if (( $# )); then
  echo "ERRO: $(basename "$0") não recebe argumentos (veio: $*)." >&2
  echo 'Talvez você queira aplicar o esquema no Supabase hospedado:' >&2
  echo '  ./tool/db.sh migrate' >&2
  exit 1
fi

TEST_DATABASE_URL="${TEST_DATABASE_URL:-postgres://postgres:postgres@127.0.0.1:5432/postgres}"

# A trava que separa este script do `db.sh`. Ele começa apagando o schema; se
# alguém exportar a URL do projeto hospedado no shell — o que é comum, porque
# `db.sh` a usa — o clube perderia os dados. O nome do host é a única pista
# disponível antes de conectar, e conectar já seria tarde.
case "$TEST_DATABASE_URL" in
  *supabase.co*|*supabase.com*|*pooler.supabase*)
    echo 'ERRO: TEST_DATABASE_URL aponta para um projeto Supabase hospedado.' >&2
    echo 'Este script apaga o schema public. Use um banco descartável.' >&2
    exit 1
    ;;
esac

run() {
  echo "── $1"
  psql "$TEST_DATABASE_URL" --quiet --set ON_ERROR_STOP=1 --file "$1"
}

# Dizer o destino em voz alta, como `tool/run.sh` faz. O corte no `@` deixa de
# fora a senha; o que interessa é o host, que é a diferença entre este banco e
# o do clube.
echo "── banco DESCARTÁVEL (teste de RLS): ${TEST_DATABASE_URL##*@}"
echo "── limpando o banco de teste"
psql "$TEST_DATABASE_URL" --quiet --set ON_ERROR_STOP=1 --command \
  'drop schema if exists public cascade;
   drop schema if exists auth cascade;
   create schema public;'

# Precede as migrations: o `alter default privileges` do shim só alcança
# tabelas criadas depois dele.
run supabase/test/0000_shim.sql

for file in supabase/migrations/*.sql; do
  run "$file"
done

run supabase/seed.sql
run supabase/test/rls_test.sql
run supabase/test/demo_reset_test.sql
