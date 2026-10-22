#!/usr/bin/env bash
# Roda o aplicativo em modo demonstração, **sem servidor nenhum**.
#
#   ./tool/demo.sh                    # Chrome, dados em memória
#   ./tool/demo.sh --release
#   ./tool/demo.sh -d edge
#
# O alvo é `lib/main_demo.dart`, que monta o app inteiro sobre os repositórios
# em memória de `lib/demo/`: telas, providers, usecases, tema e roteador são os
# de produção — só a origem dos dados muda. Entra-se com qualquer usuário e
# senha, e nada é gravado: reiniciar devolve o estado inicial.
#
# **Por que não é o `tool/run.sh`.** Aquele script existe para injetar as chaves
# do PocketBase por `--dart-define`; aqui não há endereço a injetar, e exigir um
# `.env.local` preenchido só para ver as telas é a barreira que o demo remove.
# Quem for mexer no aplicativo de verdade usa `./tool/run.sh`.
#
# **O demo não entra na publicação.** Nada em `lib/main.dart` importa `lib/demo/`,
# e o `deploy.yml` compila o alvo padrão — este arquivo não participa disso.
set -euo pipefail

cd "$(dirname "$0")/.."

# Dito em voz alta porque a tela de entrada do demo é idêntica à de produção:
# sem esta linha, um login que aceita qualquer senha parece defeito.
echo '── Modo demonstração: dados em memória, sem servidor.'
echo '── Entre com qualquer usuário e senha.'

# Chrome por padrão, porque o alvo do projeto é web. Um `-d` nos argumentos
# vence, por vir depois.
exec fvm flutter run -d chrome -t lib/main_demo.dart "$@"
