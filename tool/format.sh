#!/usr/bin/env bash
#
# Formata o código do projeto — **menos** o gerado.
#
# `dart format lib test tool` não serve: ele não lê o `exclude` do
# `analysis_options.yaml` (isso é do analisador, não do formatador) e reformata
# os `*.g.dart` e `*.freezed.dart` junto. Isso é dano real, não estética: quem
# escreve esses arquivos é o `build_runner`, com a largura dele. Reformatá-los
# faz o próximo `build_runner build` desfazer tudo, e o diff volta.
#
# A largura de linha e a política de vírgula final vêm do `analysis_options.yaml`
# (`formatter: page_width` / `trailing_commas`) — não passe flag aqui.
#
# No commit isso é automático: `tool/hooks/pre-commit` formata os `.dart`
# staged com a mesma exclusão. Este script é para o passe manual, na base toda.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

dart_cmd=(dart)
command -v fvm >/dev/null 2>&1 && dart_cmd=(fvm dart)

# `-print0`/`-0` para sobreviver a caminho com espaço; `-r` não roda o
# formatador se a lista sair vazia.
find lib test tool -name '*.dart' \
  ! -name '*.g.dart' \
  ! -name '*.freezed.dart' \
  -print0 \
  | xargs -0 -r "${dart_cmd[@]}" format "$@"
