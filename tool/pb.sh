#!/usr/bin/env bash
# Baixa e sobe o PocketBase local, com as migrations de `pb_migrations/`.
#
#   tool/pb.sh install                 # baixa o binário e confere o checksum
#   tool/pb.sh serve [flags]           # sobe em 127.0.0.1:${PB_PORT:-8090}
#
# Se `PB_SUPERUSER_EMAIL` e `PB_SUPERUSER_PASSWORD` estiverem definidos, o
# `serve` cria/atualiza o superusuário antes de subir (é como o painel e o
# `pb_check.py` ganham acesso local).
#
# Por que `.pocketbase/`: binário e `pb_data` ficam fora do git.
# O que não faz: não hospeda nada em produção (a VPS tem roteiro próprio).
set -euo pipefail

cd "$(dirname "$0")/.."

VERSION='0.40.5'
DIR='.pocketbase'

case "${1:-}" in
  install)
    case "$(uname -s)" in Darwin) os=darwin ;; Linux) os=linux ;; *) echo "SO não suportado" >&2; exit 1 ;; esac
    case "$(uname -m)" in arm64|aarch64) arch=arm64 ;; x86_64) arch=amd64 ;; *) echo "Arquitetura não suportada" >&2; exit 1 ;; esac
    zip="pocketbase_${VERSION}_${os}_${arch}.zip"
    base="https://github.com/pocketbase/pocketbase/releases/download/v${VERSION}"
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL "$base/$zip" -o "$tmp/$zip"
    curl -fsSL "$base/checksums.txt" -o "$tmp/checksums.txt"
    (cd "$tmp" && grep " ${zip}\$" checksums.txt | shasum -a 256 -c -) || { echo "Checksum inválido" >&2; exit 1; }
    mkdir -p "$DIR"
    unzip -o -j "$tmp/$zip" pocketbase -d "$DIR"
    "$DIR/pocketbase" --version
    ;;
  serve)
    [[ -x "$DIR/pocketbase" ]] || { echo "Rode antes: tool/pb.sh install" >&2; exit 1; }
    if [[ -n "${PB_SUPERUSER_EMAIL:-}" && -n "${PB_SUPERUSER_PASSWORD:-}" ]]; then
      "$DIR/pocketbase" superuser upsert "$PB_SUPERUSER_EMAIL" "$PB_SUPERUSER_PASSWORD" \
        --dir "$DIR/pb_data" --migrationsDir pb_migrations
    fi
    exec "$DIR/pocketbase" serve --dir "$DIR/pb_data" --migrationsDir pb_migrations \
      --automigrate=false --http "127.0.0.1:${PB_PORT:-8090}" "${@:2}"
    ;;
  *)
    echo "Uso: tool/pb.sh install | serve [flags]" >&2
    exit 2
    ;;
esac
