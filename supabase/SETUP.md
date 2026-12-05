# Configuração do projeto Supabase

O que foi aplicado no projeto `jmfnjfaagbdutrwmndxf` (`lions_points`, organização
"Lions Ji-Paraná", região São Paulo — `sa-east-1`), o que é configuração de
painel e não de migration, e o que descobrimos ao rodar o esquema contra um
banco de verdade pela primeira vez.

**Migração em 2026-12-02.** O banco veio do projeto anterior,
`uvkkiozjarqylauohpdp`, por `pg_dump`/`psql`: schema `public`, dados e as contas
de `auth.users`/`auth.identities` (as senhas continuam valendo). Contagem de
linhas, políticas, funções, gatilhos e permissões conferidos iguais nos dois,
depois de reaplicar o padrão global de permissões (primeiro item abaixo).
Dois pontos ficam fora do dump e precisam ser refeitos a cada migração:

- o padrão **global** de permissões de função (consulta nº 3 abaixo): o
  `pg_dump --schema=public` não o leva. Foi reaplicado com as duas linhas
  `alter default privileges` da `0010`; a `0010` inteira não roda mais, porque
  cita a `delete_orphan_account`, removida pela `0015`;
- a configuração de painel (seção "Configuração feita no painel").

## Como repetir a migração

Com a senha do banco de cada projeto num arquivo (`origem.pw`, `destino.pw`) e
o host/usuário do **Session pooler** de cada um:

```bash
umask 077   # os arquivos do dump nascem com permissão 600

# Origem
export PGHOST=<pooler-origem> PGUSER=postgres.<ref-origem> PGDATABASE=postgres
export PGPASSWORD="$(cat origem.pw)"
pg_dump --schema=public --schema-only --no-owner --quote-all-identifiers -f schema.sql
pg_dump --data-only --schema=public --quote-all-identifiers -f public_data.sql
pg_dump --data-only --table=auth.users --table=auth.identities \
  --quote-all-identifiers -f auth_data.sql
sed -i.bak '/^CREATE SCHEMA "public";$/d' schema.sql && rm schema.sql.bak  # Mac e Linux

# Destino (vazio), nesta ordem
export PGHOST=<pooler-destino> PGUSER=postgres.<ref-destino>
export PGPASSWORD="$(cat destino.pw)"
psql -v ON_ERROR_STOP=1 --single-transaction \
  -c "set session_replication_role = replica" -f auth_data.sql
psql -v ON_ERROR_STOP=1 --single-transaction -f schema.sql
psql -v ON_ERROR_STOP=1 --single-transaction \
  -c "set session_replication_role = replica" -f public_data.sql
psql -v ON_ERROR_STOP=1 \
  -c "alter default privileges revoke execute on functions from public" \
  -c "alter default privileges in schema public revoke execute on functions from anon"
```

Os cuidados que esses comandos já resolvem:

- **`--table` anula o `--schema`.** No mesmo `pg_dump`, ele exporta só as
  tabelas do `--table`. Por isso os dados de `auth` e de `public` saem em
  arquivos separados.
- **`CREATE SCHEMA "public"`** falha no destino, onde o schema já existe.
- **Ordem: contas, schema, dados.** As chaves estrangeiras de `public` apontam
  para `auth.users`, que precisa existir antes.
- **`session_replication_role = replica`** desliga os gatilhos durante a carga.
  Sem isso, os gatilhos de auditoria gravam o `audit_log` de novo, por cima do
  que veio no dump.
- **Arquivos do dump têm o hash das senhas.** O `umask 077` já os cria com
  permissão 600; apagar depois de conferir.
- **O Storage não entra.** O dump leva só o banco; hoje não há bucket nem
  arquivo. Se passar a ter, copiar os arquivos à parte.

Para conferir, rode esta contagem nos dois projetos (com as `PG*` de cada um) e
compare com `diff`:

```bash
psql -At > contagem-<ref>.txt <<'SQL'
select format('select %L, count(*) from %I.%I;', table_name, table_schema, table_name)
  from information_schema.tables
 where table_schema = 'public' and table_type = 'BASE TABLE' order by 1 \gexec
select 'auth.users', count(*) from auth.users;
select 'auth.identities', count(*) from auth.identities;
SQL
diff contagem-<ref-origem>.txt contagem-<ref-destino>.txt
```

Depois, rode as consultas de permissão da seção da `0010` no destino e refaça a
configuração de painel.

## Estado

| Item | Situação |
|---|---|
| Migrations `0001` a `0020` | aplicadas (registradas em `schema_migration`) |
| Migration `0020` (marcação de administrador na conta) | aplicada e verificada em 2026-12-02: a conta do administrador está marcada e cai em `/admin` depois do login |
| Migration `0010` (fecha `execute` a `anon`) | aplicada e verificada |
| Aviso de pendências (0057-0059, função, agendamento) | **pendente** — ver "Aviso de pendências no celular" |
| Clubes (2026-12-02) | o real, **Lions Clube Ji-Paraná**, mais dois de teste: **Modelo** (do `seed.sql`) e **Teste** (criado pela tela). O Vizinho já foi removido |
| Limpeza dos clubes de teste | **pendente** — o `cleanup_seed.sql` remove só o Modelo; o Teste sai à parte |
| RLS | ativa nas 13 tabelas, 20 políticas |
| Funções em `public` | 40 |
| Gatilhos | 19 (sem contar os internos de chave estrangeira) |
| Conta de teste | presidente do Modelo (a senha não fica no repositório: o banco é de produção) |
| Confirmação de e-mail | **pendente no projeto novo** — ainda ligada |
| Site URL e Redirect URLs | **pendente no projeto novo** — ver "Configuração feita no painel" |
| Provedor Google | **desligado** — ver `0015_drop_google_sso.sql` |
| Segredos de publicação (GitHub) | **pendente**: `SUPABASE_URL` e `SUPABASE_ANON_KEY` ainda são do projeto anterior |

## A `0010` e como reconferi-la

Aplicada e verificada. `register_club` e `reset_club_access` não são
alcançáveis por `anon`, e a trava contra reincidência está nos dois níveis.
(A `0010` cobria também `delete_orphan_account`, removida pela `0015` junto com
o login pelo Google.)

| Onde | Estado esperado |
|---|---|
| padrão global do papel `postgres` | `{postgres=X/postgres}` — sem `PUBLIC` |
| padrão de `public`, linha do `postgres` | `{postgres, authenticated, service_role}` — sem `anon` |

A leitura pública segue intacta: como `anon`, a tabela `club` devolve **0** linhas
e `public_club(slug)` devolve **1**.

O arquivo é idempotente — só `revoke` e `grant`. Reaplicar não faz mal:

```bash
./tool/db.sh file supabase/migrations/0010_revoke_execute.sql
```

As consultas de conferência:

```bash
# 1. nenhuma função indevida alcançável por anon → deve devolver 0
psql -tAc "select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname='public' and has_function_privilege('anon',p.oid,'execute')
   and p.proname not in ('public_club','public_ranking','public_years',
       'public_points_table','public_year_status','public_statement',
       'public_statement_header','lions_year','invite_preview');"

# 2. o padrão do schema não deve mais listar `anon=X/postgres`
psql -tAc "select defaclrole::regrole::text, defaclacl::text from pg_default_acl d
  join pg_namespace n on n.oid=d.defaclnamespace
 where n.nspname='public' and d.defaclobjtype='f';"

# 3. o padrão global do papel precisa EXISTIR e não listar PUBLIC.
#    Nenhuma linha significa que `PUBLIC` ainda recebe `execute` — é a via que a
#    forma `in schema` não fecha, e a que passou despercebida na primeira
#    tentativa.
psql -tAc "select coalesce((select defaclacl::text from pg_default_acl
   where defaclnamespace=0 and defaclobjtype='f' and defaclrole='postgres'::regrole),
   'NENHUMA LINHA - PUBLIC ainda recebe execute');"
```

### A linha do `supabase_admin` fica aberta, e não há o que fazer

O padrão de `public` tem **duas** linhas, uma do papel `postgres` e outra do
`supabase_admin`. A 0010 roda como `postgres` e só alcança a própria; a do
`supabase_admin` continua concedendo `execute` a `anon`.

**Não tente fechar por migration — não é possível.** `postgres` não é superuser
nem membro de `supabase_admin`, então `alter default privileges for role
supabase_admin` responde permissão negada. Quem alcança aquela linha é o próprio
`supabase_admin` ou o suporte do Supabase.

E o alcance real é nenhum: as **40** funções de `public` pertencem todas a
`postgres`, nenhuma a `supabase_admin`. Aquela linha existe e nunca produziu
função neste schema.

**Se um dia importar, o caminho não é migration.** A varredura do Grupo 3 de
`supabase/test/rls_test.sql` é agnóstica a dono — lista toda função de `public`
alcançável por `anon`, não importa quem a criou. Então o vão é *detectável*, só
não é *prevenível*. Basta rodar a consulta nº 1 acima contra produção, de vez em
quando.

O que **não** vale a pena é colocar isso no CI: o job roda contra um Postgres
limpo, onde `supabase_admin` não existe, e cobrir o caso exigiria a senha do
banco de produção nos secrets do GitHub — custo de segurança maior que o risco
que remove.

Pela mesma razão, o caso `canario_do_teste` cobre só o caminho do `postgres`.

## Configuração feita no painel

Três ajustes, aplicados no projeto anterior e **a refazer no novo** (a migração
não os leva; o Google já nasce desligado). Nenhum deles mora no repositório: são
configuração do projeto Supabase, e nenhuma migration os alcança.

**Authentication → Providers → Email → "Confirm email" desligado.** Sem isso,
toda conta criada pela tela de cadastro nasce **não confirmada** e a pessoa não
consegue entrar; o Supabase ainda tentaria enviar um e-mail de confirmação que
ninguém recebe, porque este projeto **não envia e-mails** e o endereço é
técnico, não uma caixa de correio.

**Authentication → URL Configuration** — o endereço de produção do PWA:

| Campo | Valor |
|---|---|
| Site URL | `https://lionspontos.tektonsoftware.com.br` |
| Redirect URLs | `https://lionspontos.tektonsoftware.com.br/**` |
| Redirect URLs | `https://lions-pontos.tektonsoftwares.workers.dev/**` |
| Redirect URLs | `http://localhost:*/**` |

O curinga `/**` não é excesso de zelo: o roteador usa `usePathUrlStrategy()`, e
os caminhos são de verdade (`/clube`, `/primeiro-acesso`), não a raiz. A linha
do `localhost` com porta curinga preserva o `fvm flutter run -d chrome`, que
sorteia porta diferente a cada execução — sem ela, acertar produção quebra o
desenvolvimento.

**Authentication → Providers → Google → desligado.** O sistema entra só por
usuário e senha. O provedor esteve ligado até a `0015`, que dropou a
`delete_orphan_account` — a função que consertava o beco sem saída da conta
órfã, exclusivo do OAuth. Não há Client ID nem Secret a manter, e o OAuth client
correspondente no Google Cloud Console pode ser apagado.

## Publicação — o que fica no GitHub

O aplicativo recebe as chaves em tempo de compilação (`--dart-define`, ver
`core/config/app_config.dart`), e é o workflow `Publicar` que as informa:

| Nome | Tipo | Onde é usado |
|---|---|---|
| `SUPABASE_URL` | secret | `--dart-define` do build |
| `SUPABASE_ANON_KEY` | secret | `--dart-define` do build |
| `CLOUDFLARE_API_TOKEN` | secret | `wrangler deploy` |
| `CLOUDFLARE_ACCOUNT_ID` | secret | `wrangler deploy` |
| `PUBLIC_HOST` | **variable** | link divulgável do ranking |
| `VAPID_PUBLIC_KEY` | **variable** | `--dart-define` do build |

`PUBLIC_HOST` é *variable*, e não *secret*, de propósito: segredo é mascarado no
log, e um host mascarado esconde exatamente o valor que se precisa ler para
descobrir por que o link do WhatsApp saiu errado.

**Apagar a variable não cai no valor padrão.** `AppConfig.publicHost` tem
`defaultValue`, mas `String.fromEnvironment` só o usa quando a chave **não é
definida** — e o workflow define sempre. Sem a variable, o build recebe
`--dart-define=PUBLIC_HOST=`, o padrão perde, e o link do ranking sai sem host.

**`PUBLIC_HOST` precisa ser o endereço do aplicativo.** Use exatamente a origem
(esquema + host) de onde o aplicativo é instalado. Com outro host, o Android abre
o Link de acesso no navegador, e não no aplicativo instalado (REQ-071).

## Aviso de pendências no celular (REQ-039)

Nada disto é feito por migration nem por workflow. Fazer na ordem:

1. Aplicar as migrations `0057`, `0058` e `0059`: `./tool/db.sh migrate`.
2. Gerar o par VAPID **uma vez**: `npx web-push generate-vapid-keys`. A chave
   privada fica fora do repositório.
3. Gravar os segredos da função. Criar um arquivo com permissão 600 fora do
   repositório e preencher no `nano`, sem colar no terminal:

   ```bash
   install -m 600 /dev/null ~/vapid.env && nano ~/vapid.env
   # VAPID_PUBLIC_KEY=...
   # VAPID_PRIVATE_KEY=...
   # VAPID_SUBJECT=mailto:<endereço genérico do projeto>
   supabase secrets set --env-file ~/vapid.env --project-ref jmfnjfaagbdutrwmndxf
   ```

4. Publicar a função:
   `supabase functions deploy approval-reminders --no-verify-jwt --project-ref jmfnjfaagbdutrwmndxf`.
   O `--no-verify-jwt` é de propósito: a verificação padrão deixaria passar a
   chave anon, que é pública. A função só aceita
   `Authorization: Bearer <service role key>`.
5. No SQL Editor do painel, guardar no Vault (não gravar em arquivo do
   repositório):

   ```sql
   select vault.create_secret('<url da função>', 'approval_reminders_url');
   select vault.create_secret('<service role key>', 'approval_reminders_service_role_key');
   ```

   A chave tem de ser a mesma que a função recebe em
   `SUPABASE_SERVICE_ROLE_KEY`.
6. Ligar o agendamento (a cada minuto):
   `./tool/db.sh file supabase/schedules/approval_reminders.sql`.
7. No GitHub, criar a *variable* `VAPID_PUBLIC_KEY` (não é secret: a chave é
   pública), usada pelo build de produção.
8. Conferir:
   - `select * from cron.job_run_details order by start_time desc limit 5;` e os
     logs da função no painel;
   - chamada com a chave errada é recusada. Deve responder `401`:

     ```bash
     curl -s -o /dev/null -w '%{http_code}\n' -X POST \
       -H 'Authorization: Bearer <chave anon>' '<url da função>'
     ```

Testes da entrega, sem rede nem banco:
`npx deno test supabase/test/functions/approval-reminders/sender_test.ts`.

## O que não precisa de configuração

Conferido, para ninguém procurar de novo:

- **CORS do Supabase** — a API aceita qualquer origem por padrão. Quem protege
  os dados é a RLS, não a origem da requisição.
- **Rotas no Worker** — `not_found_handling: "single-page-application"` no
  `wrangler.jsonc` já resolve `/c/<slug>`, que não existe como arquivo.
- **PWA** — `manifest.json` e service worker saem do `flutter build web` com
  caminhos relativos; trocar de host não os afeta.

## Massa de teste

Dois clubes fictícios. Nenhum deles usa o nome ou o CNPJ do clube real — quando
a diretoria cadastrar o Lions de Ji-Paraná, nada colide.

| | Modelo | Vizinho |
|---|---|---|
| Endereço público | `/c/modelo-7k2m` | `/c/vizinho-3p9x` |
| Associados | 50, sendo 1 fora da disputa | 3 |
| Tipos de participação | 13 (11 por gatilho, 2 pelo seed) | 11 |
| Participações | 33 em dois anos, 1 cancelada | nenhuma |
| Presenças | 927 | — |
| Com causa global | 11 | — |
| De um só associado | 2 | — |
| Anos | 2025-2026 **encerrado**, 2026-2027 em andamento | — |

O ano anterior entra completo e encerrado de propósito: é o que permite ver o
filtro com duas opções, a faixa de resultado oficial e a escrita travada. O ano
em andamento começou há poucas semanas e sozinho daria três participações.

As duas participações **de um só associado** são o que antes se chamava
*lançamento avulso*, e continuam na massa de propósito: elas são o caso extremo
do formulário unificado — um participante marcado entre cinquenta —, e é por elas
que se vê se a tela ficou boa para os dois usos ou só para marcar a reunião
cheia. A causa global fica em 11 das 33: nem toda participação tem causa
(reunião ordinária não tem), e a tela precisa ficar boa **com e sem** ela.

O segundo clube existe para o teste de isolamento ter contra o que rodar.

**Antes de o clube real entrar**, remova os fictícios:

```bash
psql -f supabase/cleanup_seed.sql   # com as PG* de .env.local no ambiente
```

## O que a primeira execução real revelou

Três defeitos que nenhuma revisão de código tinha pego. Todos corrigidos nas
migrations.

**1. `position` é palavra reservada.** A função `club_ranking` não era criada:
`position(x in y)` é sintaxe do Postgres. A coluna passou a se chamar
`rank_position`, e o model Dart a lê por `@JsonKey(name: 'rank_position')`.

**2. Coluna gerada é nula em gatilho `BEFORE INSERT`** — o pior dos três. O
gatilho que trava a escrita em ano encerrado lia `new.lions_year`, que ainda não
foi calculada nesse momento e vale `null`. A comparação `lions_year = null` não
casa com nada: **a trava não valia, e sem erro nenhum**. Agora o ano é derivado
com `lions_year(new.date)`, a mesma função que a coluna gerada usa.

**3. `.local` é recusado pelo Supabase Auth.** O aplicativo transforma o nome de
usuário do clube num e-mail, porque o Auth exige esse formato. O domínio
escolhido, `clube.local`, é rejeitado com `email_address_invalid`. Passou a ser
`clube.invalid` — reservado pela RFC 2606, aceito na validação e sem dono
possível, então nenhuma mensagem chega a alguém por engano.

## O cadastro de clube — reescrito depois do teste

Testar o fluxo revelou dois problemas no caminho original, em que o aplicativo
fazia **três escritas seguidas** (clube, associado, acesso):

**O clube nascia invisível.** A política de leitura de `club` exige
`id = current_club_id()`, e o vínculo de acesso só é criado no terceiro passo.
O `insert ... returning` era recusado pela RLS **depois de o clube já existir** —
o registro ficava lá, e a tela mostrava erro.

**Falha no meio deixava lixo permanente.** Um clube sem acesso não é alcançável
por caminho nenhum, e ocupa o CNPJ: o clube não conseguiria nem tentar de novo.

Agora é uma função transacional, `register_club` (migration `0006`), que cria os
três numa transação e devolve o clube. Ou acontece tudo, ou nada.

Faltava também a conta: o formulário não pedia usuário e senha, e nenhuma tela
chamava `signUp`. Como o cadastro exige sessão — é ela que diz a quem dar o
acesso —, um visitante nunca conseguiria cadastrar o clube. O formulário ganhou
a seção **SEU ACESSO**, e o caso de uso cria a conta antes do clube.

Sequência verificada contra o projeto real:

| Passo | Resultado |
|---|---|
| `signUp` com usuário e senha | conta criada, sessão aberta |
| `register_club` | clube, associado presidente, acesso, 3 tipos padrão e mandato |
| Segunda tentativa da mesma conta | `42501` — uma conta pertence a um clube |
| CNPJ repetido, conta nova | `23505`, com o campo, que a tela destaca |

## Entrada no sistema — como ficou

**O login é o WhatsApp da pessoa**, e a senha inicial é o mesmo número. Não há
credencial a inventar: o formulário de cadastro já pede os dois números, e cada
um sabe o próprio de cor. O presidente sai do cadastro com uma **mensagem
pronta para colar no WhatsApp** do secretário.

O preço dessa simplicidade é que o número circula — está no grupo do clube e na
agenda de dezenas de associados. **Decisão consciente**, e o que a sustenta é a
troca obrigatória no primeiro acesso:

- a tela de troca **não tem saída**: o roteador devolve para ela qualquer
  endereço, e o gesto de voltar não fecha;
- a senha nova **não pode ser o telefone** — nem com máscara, nem ao contrário,
  nem com algo colado (ver `PasswordPolicy`, 12 testes);

O ranking público fica fora disso: quem só quer ver a pontuação não esbarra em
tela de senha nenhuma.

### Devolver o acesso — `reset_club_access`

Cobre o caso de perda: esqueceu a senha.

A senha volta a ser o login — o WhatsApp — e a conta é remarcada como senha
inicial, o que obriga a trocá-la já na entrada. O presidente não comunica nada
além do que a pessoa já sabe, e é isso que permite resolver "no mesmo dia" sem
acionar o administrador da plataforma.

Está no banco, e não em função de borda, porque redefinir a senha de outra
pessoa exige privilégio que o aplicativo não tem — a chave publicável é
pública. Verificado contra o projeto real: o presidente devolve o acesso; a
senha antiga do secretário deixa de valer; conta sem vínculo com clube e
visitante anônimo são recusados com `42501`, **sem alterar senha nenhuma**.

**Armadilha registrada:** a `pgcrypto` mora no schema `extensions` no Supabase.
Uma função `security definer` com `search_path` só em `public` falha com
`gen_salt(unknown) does not exist`. O caminho precisa incluir `extensions`.

## Verificações feitas contra o banco

Todas passaram. Vale repeti-las depois de qualquer mexida em RLS ou gatilho.

**Ranking** — posições compartilhadas (`3, 3, 5, 5, …`), 47 concorrentes de 50
(menos quem saiu e os dois dirigentes daquele ano), zerados presentes, e a
participação cancelada sem pontuar para ninguém.

**Mandato por ano** — Maria Silva aparece no ranking de 2025-2026 e some no de
2026-2027, onde é presidente. É a regra que impede a troca de diretoria alterar
um ano já apurado.

**Gatilhos** — ano encerrado (`P0002`), clube bloqueado (`P0003`), presença de
associado de outro clube (`42501`), slug imutável, CNPJ duplicado (`23505`).

**Isolamento entre clubes** — autenticado no Clube Modelo: enxerga só o próprio
clube, lê zero associados do vizinho, `insert` recusado pela RLS e `update`
afetando zero linhas.

**Leitura pública** — o visitante anônimo não lê tabela nenhuma e não pode
chamar `club_ranking` direto; só alcança os dados pelas funções `public_*`, que
exigem o slug. Slug inexistente devolve vazio.

**Extrato público** — quem concorre tem extrato (20 lançamentos); dirigente do
ano e quem saiu do clube devolvem vazio, que o aplicativo traduz em "não
encontrado".

## Notas de operação

**A conexão direta não existe mais.** `db.<ref>.supabase.co` resolve só para
IPv6 e recusou conexões daqui. Use o **Session pooler**, que é o que está em
`.env.local.example`: `aws-1-sa-east-1.pooler.supabase.com`, usuário
`postgres.jmfnjfaagbdutrwmndxf`. O número do host (`aws-0`, `aws-1`) muda de
projeto para projeto: o certo é o que aparece em **Connect → Session pooler**.

**Criar usuário direto em `auth.users` exige preencher as colunas de token.**
`confirmation_token`, `recovery_token`, `email_change` e as demais precisam de
string vazia, não `null` — o GoTrue falha ao lê-las com
`Database error querying schema`, mensagem que não diz nada sobre a causa.

**`tool/db.sh reset` está travado.** Ele apaga o schema inteiro; num banco que
atende um clube de verdade isso é irreversível. Exige `ALLOW_RESET=1` explícito.
