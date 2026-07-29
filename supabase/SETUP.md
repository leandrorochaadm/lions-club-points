# Configuração do projeto Supabase

O que foi aplicado no projeto `uvkkiozjarqylauohpdp`, o que ainda depende de
ajuste no painel, e o que descobrimos ao rodar o esquema contra um banco de
verdade pela primeira vez.

## Estado

| Item | Situação |
|---|---|
| Migrations `0001` a `0005` | aplicadas |
| Massa de teste (`seed.sql`) | aplicada — dois clubes fictícios |
| RLS | ativa nas 12 tabelas, 19 políticas |
| Gatilhos | 22, todos verificados um a um |
| Conta de teste | `secretario` / `teste123456`, presidente do Lions Clube Modelo |

## Configuração feita no painel

**Authentication → Providers → Email → "Confirm email" desligado.** Sem isso,
toda conta criada pela tela de cadastro nasce **não confirmada** e a pessoa não
consegue entrar; o Supabase ainda tentaria enviar um e-mail de confirmação que
ninguém recebe, porque este projeto **não envia e-mails** e o endereço é
técnico, não uma caixa de correio.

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
