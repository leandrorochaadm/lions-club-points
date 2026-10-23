# Como rodar, testar e colocar no ar

Roteiro para quem vai rodar, testar ou publicar o projeto. A apresentação está no [README](README.md).

## 1. Pré-requisitos

- **fvm**, com o Flutter da `.fvmrc`.
- **uv**, para os scripts em Python.
- `curl`, `unzip` e `shasum`, usados pelo `tool/pb.sh install`.
- **Postgres 17** (`initdb`, `pg_ctl`, `psql`), só para o ensaio da migração.

## 2. Ambiente local

```bash
cp .env.local.example .env.local   # POCKETBASE_URL='http://127.0.0.1:8090' e PUBLIC_HOST
tool/pb.sh install                 # baixa o PocketBase 0.40.5 e confere o checksum
PB_SUPERUSER_EMAIL='…' PB_SUPERUSER_PASSWORD='…' tool/pb.sh serve
./tool/run.sh                      # em outro terminal
git config core.hooksPath tool/hooks
```

O painel do PocketBase abre em `http://127.0.0.1:8090/_/`.

## 3. Primeiro clube local (conferência ponta a ponta)

1. Entre como administrador com o e-mail do superusuário.
2. Emita um convite de fundador.
3. Abra o convite em outra janela anônima, crie a conta e cadastre o clube.
4. Aceite o convite do parceiro (cargo oposto).
5. Lance uma participação com presença.
6. Veja o ranking.
7. Abra `/c/<slug>` sem login.

## 4. Testes do servidor

```bash
uv run tool/pb_permissions_test.py   # sobe um PocketBase descartável
uv run tool/pb_check.py --bin .pocketbase/pocketbase --tenant club --membership club_access.user   # audita as API Rules, também num PocketBase descartável
```

Saída 4 do teste de permissões: o lote não enxerga as escritas anteriores. Saída 5: o servidor recusou o domínio de e-mail sintético.

## 5. Regras do servidor e exceções públicas

- O dono dos dados é o clube, pela coleção `club_access`.
- O administrador da plataforma é superusuário do PocketBase.
- Duas leituras anônimas existem:
  - a cópia pública (`public_club`/`public_year`), só com `?slug=`;
  - o convite ainda não reivindicado, lido pelo código, com limite de 30 pedidos por minuto por IP. Nome e WhatsApp ficam em `club_invite_contact`, que o anônimo não lê.
- A conta com troca de senha pendente não lê nada do clube até trocar.

## 6. Copiar os dados do backend anterior (uma vez)

Defina as variáveis `PG*` (conexão direta do Postgres de origem) e `PB_URL`, `PB_SUPERUSER_EMAIL`, `PB_SUPERUSER_PASSWORD`.

```bash
uv run tool/migrate_postgres_to_pocketbase.py                                # simulação
uv run tool/migrate_postgres_to_pocketbase.py --apply                        # grava
uv run tool/migrate_postgres_to_pocketbase.py --apply --allow-remote <host>  # destino remoto
```

- `migration_map.json` fica fora do git e permite retomar a cópia.
- As contas entram com a senha igual ao login e troca obrigatória.

Depois, publique as páginas públicas:

```bash
env PB_URL='…' PB_SUPERUSER_EMAIL='…' PB_SUPERUSER_PASSWORD='…' \
  PUBLISH_SNAPSHOTS_ARGS='--apply --allow-remote <host>' \
  fvm flutter test tool/publish_snapshots_runner_test.dart
```

## 7. Colocar no ar

1. ~~VPS com PocketBase 0.40.5 conferido por checksum, `--automigrate=false`, `pb_migrations/` copiado e HTTPS pelo Caddy.~~ Feito: `pocketbase-lions-points` em https://lions-points-api.tektonsoftware.com.br (porta local 8091), com `--origins` aceitando só `https://lionspontos.tektonsoftware.com.br` e `https://lions-pontos.tektonsoftwares.workers.dev`.
2. Criar o superusuário e restringir por IP (`pocketbase superuser ips`):
   ```bash
   read -rs PB_PASS && sudo -u pocketbase /opt/pocketbase/versions/0.40.5/pocketbase superuser upsert <email> "$PB_PASS" --dir=/opt/pocketbase/lions-points/pb_data; unset PB_PASS
   ```
3. Confirmar a exceção do convite anônimo.
4. Ensaiar a cópia contra um PocketBase local e depois rodar o `--apply` em produção.
5. Publicar os snapshots.
6. Apagar no GitHub os dois secrets do backend anterior (`gh secret list` mostra quais são). `POCKETBASE_URL`, `VPS_SSH_KEY` e as variáveis `VPS_SSH_*` já estão cadastrados.
7. Push na `main` (o `deploy.yml` publica).
8. Avisar os dirigentes pelo WhatsApp.

Ponto de não retorno: o `--apply` em produção seguido do deploy. Antes dele, voltar é reverter os commits da migração e publicar com os secrets antigos.

## 8. Migration nova depois do lançamento

Basta o push na `main`: o job `migrar` do `deploy.yml` envia `pb_migrations/` para a VPS antes de publicar o app. No servidor, o `pb-deploy-migrations` faz cópia do banco em `/opt/pocketbase/lions-points/backups`, troca a pasta e reinicia; se o app não voltar saudável, a pasta antiga volta e a publicação para.
