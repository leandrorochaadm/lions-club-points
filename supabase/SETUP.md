# Configuração do projeto Supabase

O que foi aplicado no projeto `uvkkiozjarqylauohpdp`, o que é configuração de
painel e não de migration, e o que descobrimos ao rodar o esquema contra um
banco de verdade pela primeira vez.

## Estado

| Item | Situação |
|---|---|
| Migrations `0001` a `0008` | aplicadas |
| Migration `0010` (fecha `execute` a `anon`) | aplicada e verificada |
| Massa de teste (`seed.sql`) | aplicada — dois clubes fictícios |
| RLS | ativa nas 12 tabelas, 19 políticas |
| Gatilhos | 22, todos verificados um a um |
| Conta de teste | `secretario` / `teste123456`, presidente do Lions Clube Modelo |
| Confirmação de e-mail | desligada |
| Site URL e Redirect URLs | apontando para o `workers.dev` |
| Provedor Google | ligado |
| Segredos de publicação (GitHub) | os quatro, mais a variable `PUBLIC_HOST` |

## A `0010` e como reconferi-la

Aplicada e verificada. `register_club`, `reset_club_access` e
`delete_orphan_account` não são alcançáveis por `anon`, e a trava contra
reincidência está nos dois níveis:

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
       'public_statement_header','lions_year');"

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

E o alcance real é nenhum: as **28** funções de `public` pertencem todas a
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

Três ajustes, todos aplicados. Nenhum deles mora no repositório: são
configuração do projeto Supabase, e nenhuma migration os alcança.

**Authentication → Providers → Email → "Confirm email" desligado.** Sem isso,
toda conta criada pela tela de cadastro nasce **não confirmada** e a pessoa não
consegue entrar; o Supabase ainda tentaria enviar um e-mail de confirmação que
ninguém recebe, porque este projeto **não envia e-mails** e o endereço é
técnico, não uma caixa de correio.

**Authentication → URL Configuration** — o endereço de produção do PWA:

| Campo | Valor |
|---|---|
| Site URL | `https://lions-pontos.tektonsoftwares.workers.dev` |
| Redirect URLs | `https://lions-pontos.tektonsoftwares.workers.dev/**` |
| Redirect URLs | `http://localhost:*/**` |

O curinga `/**` não é excesso de zelo: o roteador usa `usePathUrlStrategy()`, e
o retorno do OAuth cai num caminho de verdade (`/clube`, `/primeiro-acesso`),
não na raiz. A linha do `localhost` com porta curinga preserva o
`fvm flutter run -d chrome`, que sorteia porta diferente a cada execução —
sem ela, acertar produção quebra o desenvolvimento.

Endereço fora dessa lista não dá erro visível: o GoTrue devolve a pessoa para a
**Site URL** e a sessão se perde no caminho. Antes deste ajuste, o padrão era
`localhost:3000` — em produção, um beco.

**Authentication → Providers → Google → ligado**, com o Client ID e o Secret de
um OAuth client tipo *Web application* do Google Cloud Console. Lá, o
**Authorized redirect URI** é `https://uvkkiozjarqylauohpdp.supabase.co/auth/v1/callback`
— e esse valor **não muda quando o host do app muda**, porque o Google só
conversa com o Supabase; o salto até o `workers.dev` é o seguinte, e quem o
autoriza é a lista de Redirect URLs acima.

O provedor é obrigatório, e não um extra: quem escolhe Google no primeiro
acesso fica **preso na tela de troca de senha** se ele falhar — é
`finishGoogleSetup()` que apaga a marcação `senha_inicial`, e ela não roda.

**As duas chamadas de OAuth passam `redirectTo`** — a origem de onde a pessoa
saiu (`AuthRepository._returnUrl`). Sem o parâmetro, o GoTrue devolveria para a
Site URL, e autorizar em `localhost` terminaria em **produção**, com a sessão
aberta no lugar errado.

É a origem, e não a URL inteira: quem escolhe a tela do retorno é o roteador,
lendo a sessão e a marcação de senha inicial. E é por isso que a linha
`http://localhost:*/**` da lista acima não é conveniência — sem ela, o
`redirectTo` do desenvolvimento é recusado e volta a cair na Site URL.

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

`PUBLIC_HOST` é *variable*, e não *secret*, de propósito: segredo é mascarado no
log, e um host mascarado esconde exatamente o valor que se precisa ler para
descobrir por que o link do WhatsApp saiu errado.

**Apagar a variable não cai no valor padrão.** `AppConfig.publicHost` tem
`defaultValue`, mas `String.fromEnvironment` só o usa quando a chave **não é
definida** — e o workflow define sempre. Sem a variable, o build recebe
`--dart-define=PUBLIC_HOST=`, o padrão perde, e o link do ranking sai sem host.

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

| | Lions Clube Modelo | Lions Clube Vizinho |
|---|---|---|
| Endereço público | `/c/lions-clube-modelo-7k2m` | `/c/lions-clube-vizinho-3p9x` |
| Associados | 50, sendo 1 fora da disputa | 3 |
| Atividades | 29 em dois anos, 1 cancelada | nenhuma |
| Presenças | 915 | — |
| Pontos avulsos | 12 | — |
| Anos | 2025-2026 **encerrado**, 2026-2027 em andamento | — |

O ano anterior entra completo e encerrado de propósito: é o que permite ver o
filtro com duas opções, a faixa de resultado oficial e a escrita travada. O ano
em andamento começou há poucas semanas e sozinho daria três atividades.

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
- quem preferir pode ligar a **conta do Google** em vez de criar senha. Nesse
  caso a senha é trocada por uma aleatória de 40 caracteres: ligar o Google não
  invalida a senha antiga, e sem essa troca escolher Google seria a porta de
  fuga da regra.

O ranking público fica fora disso: quem só quer ver a pontuação não esbarra em
tela de senha nenhuma.

### Devolver o acesso — `reset_club_access`

Cobre os dois casos de perda: esqueceu a senha, ou perdeu a conta do Google
(cuja senha aleatória ninguém conhece, de propósito).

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
atividade cancelada sem pontuar para ninguém.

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
`.env.local.example`: `aws-0-sa-east-1.pooler.supabase.com`, usuário
`postgres.uvkkiozjarqylauohpdp`.

**Criar usuário direto em `auth.users` exige preencher as colunas de token.**
`confirmation_token`, `recovery_token`, `email_change` e as demais precisam de
string vazia, não `null` — o GoTrue falha ao lê-las com
`Database error querying schema`, mensagem que não diz nada sobre a causa.

**`tool/db.sh reset` está travado.** Ele apaga o schema inteiro; num banco que
atende um clube de verdade isso é irreversível. Exige `ALLOW_RESET=1` explícito.
