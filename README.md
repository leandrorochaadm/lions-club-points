<div align="center">

<h1>🦁 Lions Pontos</h1>

<p><b>Plataforma multi-clube que apura, em tempo real, o prêmio de associado mais atuante de clubes de serviço.</b></p>

<p>Substitui a apuração manual em atas de papel por um ranking público, auditável e sempre atualizado.</p>

<a href="https://github.com/leandrorochaadm/lions-club-points/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/leandrorochaadm/lions-club-points/actions/workflows/ci.yml/badge.svg"></a>
<img alt="Cobertura 94.1%" src="https://img.shields.io/badge/cobertura-94.1%25-brightgreen">
<img alt="1775 testes" src="https://img.shields.io/badge/testes-1775%20passando-brightgreen">
<img alt="Flutter 3.44.8" src="https://img.shields.io/badge/Flutter-3.44.8-02569B?logo=flutter&logoColor=white">
<img alt="Dart 3.12.2" src="https://img.shields.io/badge/Dart-3.12.2-0175C2?logo=dart&logoColor=white">
<img alt="PocketBase" src="https://img.shields.io/badge/PocketBase-0.40.5%20%2B%20API%20Rules-B8DBE4?logo=pocketbase&logoColor=black">
<img alt="PWA instalável" src="https://img.shields.io/badge/PWA-instal%C3%A1vel-5A0FC8">
<img alt="Licença PolyForm Noncommercial 1.0.0" src="https://img.shields.io/badge/licen%C3%A7a-PolyForm%20Noncommercial-lightgrey">

<h3>
  <a href="https://lions-pontos.tektonsoftwares.workers.dev/demo">▶️ Entrar na demonstração, sem login</a>
</h3>

<p><a href="https://lions-pontos.tektonsoftwares.workers.dev/c/modelo-7k2m">ou veja só o ranking público, como o associado o recebe no WhatsApp</a></p>

</div>

---

## 🖥️ Telas

<p align="center">
  <img src="docs/screenshots/ranking.png" width="260" alt="Ranking do ano, com posições compartilhadas em empate">
  <img src="docs/screenshots/nova-participacao.png" width="260" alt="Formulário de nova participação, com marcação de presença em lote">
  <img src="docs/screenshots/extrato.png" width="260" alt="Extrato de um associado, ponto a ponto">
  <img src="docs/screenshots/tabela-pontos.png" width="260" alt="Tabela de pontos do clube">
  <img src="docs/screenshots/participacao-detalhe.png" width="260" alt="Detalhe de uma participação, com editar e cancelar">
  <img src="docs/screenshots/menu.png" width="260" alt="Menu do sistema">
</p>

Na ordem: **ranking** — posição compartilhada no empate, dois 2º e o próximo é 4º ·
**nova participação** — escolhido o tipo, os pontos vêm dele, e a lista marca presença
em lote · **extrato** — de onde veio cada ponto, com data, motivo e causa global ·
**tabela de pontos** — cada clube define quanto vale cada tipo, e esta é pública ·
**detalhe da participação** — cancelar aqui cancela os pontos junto, sem apagar o
histórico · **menu** — encerrar o ano, acessos e tipos.

> Telas do clube de demonstração, capturadas em `/demo` — o clube, o CNPJ e os 50
> associados são fictícios.

---

## O problema

Clubes de serviço premiam anualmente o associado mais atuante. Até hoje, no Lions
Clube de Ji-Paraná, essa apuração era feita assim:

> No fim do ano leonístico, alguém relia **as atas em papel de doze meses** e somava
> as presenças à mão numa planilha.

Três consequências, todas reais:

- **Demora.** O resultado só existia no fim do ano, quando ninguém mais lembrava do
  que aconteceu em agosto.
- **Erro.** Uma presença esquecida na ata é uma presença que nunca existiu.
- **Contestação.** Sem rastro de quem lançou o quê e quando, o resultado do prêmio
  dependia da palavra de quem contou.

## A solução

Presidente e secretário lançam a presença **no próprio celular, logo depois da
reunião**. O ranking fica público num link que nunca muda — compartilhável no grupo
de WhatsApp do clube — e cada lançamento carrega autoria e data.

| Antes | Depois |
|---|---|
| Resultado só no fim do ano | Ranking atualizado a cada reunião |
| Soma manual em planilha | Pontuação calculada e conferível |
| Sem rastro de quem contou | Autor e data gravados em todo lançamento |
| Planilha no computador de uma pessoa | Link público, aberto no celular de qualquer associado |
| Um clube, um arquivo | Multi-clube, com dados isolados por clube |

### O que o sistema faz

- **Ranking público** por link permanente e não-enumerável, sem exigir login
- **Lançamento de participação** com marcação de presença em lote, feito de pé, no celular
- **Extrato individual** de cada associado, mostrando de onde veio cada ponto
- **Tabela de pontos** configurável por clube — cada clube define quanto vale cada tipo de participação
- **Ano leonístico** (julho a junho) derivado automaticamente da data, com encerramento e trava de escrita
- **Gestão de associados, mandatos e acessos**, com convite por link
- **Exportação em planilha** do ano fechado
- **Instalável como app** (PWA) na tela inicial do celular, sem loja de aplicativos

---

## 🔎 Experimente

### ▶️ https://lions-pontos.tektonsoftwares.workers.dev/demo

**O sistema inteiro, já autenticado, sem pedir senha.** Lance uma participação, marque
presença em lote, veja o ranking mudar, abra o extrato de um associado, encerre o ano.
Nada do que você fizer lá toca o banco: o clube, o CNPJ e os 50 associados são
fictícios, e some quando você fecha a aba.

O que roda em `/demo` é **o app de produção** — telas, providers, casos de uso, tema e
roteador são exatamente os mesmos arquivos. A única troca é nos repositórios, por
implementações em memória. Essa troca é a demonstração mais direta da arquitetura
descrita [mais abaixo](#3-regra-de-negócio-só-em-domain--restrição-estrutural-não-estilo):
o backend inteiro saiu de cena — PocketBase, API Rules, rede — e nenhuma tela, nenhum
caso de uso e nenhuma regra de negócio precisou ser tocada. Se houvesse regra em
`presentation/` ou em `data/`, o demo não subiria.

Os outros dois endereços:

| | |
|---|---|
| **Ranking público** (sem login) | https://lions-pontos.tektonsoftwares.workers.dev/c/modelo-7k2m |
| **Entrar no sistema** (conta real) | https://lions-pontos.tektonsoftwares.workers.dev |

O link público é intencionalmente aberto: ele é feito para circular no grupo do clube.
O que ele **não** revela é o extrato de dirigentes nem de quem saiu do clube — eles não
entram na cópia pública que o servidor entrega, e a garantia está na cópia, não na tela.

---

## 📊 O projeto em números

| | |
|---|---|
| Testes automatizados | **1775**, em 182 arquivos |
| Cobertura de linhas | **94,1%** (6.239 / 6.631) — o CI barra abaixo de 80% |
| Código de produção | 224 arquivos Dart (fora o gerado) |
| Telas | 16 |
| Migrations versionadas | 2 |
| Requisitos entregues | 18, do [documento de requisitos](requisitos-lions-ji-parana.md) |

---

<h2 align="center">⚙️ A partir daqui, a parte técnica</h2>

## Avalie em 5 minutos

Se você vai olhar código, estes seis arquivos representam o projeto melhor do que uma
navegação aleatória por `lib/`:

| Arquivo | O que olhar |
|---|---|
| [`core/error/result_x.dart`](lib/core/error/result_x.dart) | A fronteira onde `Failure` vira exceção — e o **único** `throw` desse tipo no app inteiro |
| [`core/error/guard.dart`](lib/core/error/guard.dart) | Como toda exceção tipada vira `Result<T>` num lugar só, sem `try/catch` espalhado |
| [`core/ui/submit_bar.dart`](lib/core/ui/submit_bar.dart) | Duplo toque, erro tipado e ano encerrado resolvidos uma vez, não por formulário |
| [`ranking/domain/entities/ranking.dart`](lib/features/ranking/domain/entities/ranking.dart) | Regra de negócio como método de entidade: empate, posição compartilhada, quem concorre |
| [`ranking/domain/usecases/get_club_ranking.dart`](lib/features/ranking/domain/usecases/get_club_ranking.dart) | Caso de uso que existe porque **compõe** — três leituras viram uma resposta de tela |
| [`pb_migrations/1792540800_init_schema.js`](pb_migrations/1792540800_init_schema.js) | Onde o isolamento entre clubes de fato mora (API Rules), e o que o CI prova com [`tool/pb_permissions_test.py`](tool/pb_permissions_test.py) contra um PocketBase real |

E se preferir olhar teste em vez de código, [`test/features/ranking/domain/`](test/features/ranking/domain/)
mostra a proposta inteira: regra de negócio verificada sem widget, sem `ProviderScope` e
sem banco.

## Stack, e por que cada peça

| Peça | Papel | Por quê |
|---|---|---|
| **Flutter Web (PWA)** | app inteiro | Uma base de código, instalável no celular sem loja de aplicativos — o secretário não vai baixar nada de uma store para marcar presença |
| **PocketBase** | backend | Um binário só, com SQLite, login e API REST: guarda schema e autorização por clube; nenhuma regra de negócio. Ver a decisão abaixo |
| **Riverpod 3** + `riverpod_generator` | estado e injeção | O grafo de providers **é** a injeção de dependência: sem service locator global, e todo teste sobrescreve com `overrideWith` |
| **go_router** | rotas | URLs reais, sem `#`, porque o link público precisa ser colável no WhatsApp |
| **Freezed** + `json_serializable` | entidades e DTOs | Imutabilidade e igualdade estrutural de graça; `FieldRename.snake` faz a ponte camelCase ↔ snake_case dos campos do PocketBase |
| **mocktail** | testes | Dublês sem geração de código |
| **Cloudflare Workers** | hospedagem | Serve o build estático na borda; sem servidor de aplicação porque não há um |

Dependências travadas de propósito (`riverpod_annotation` em `4.0.3`, `intl` em
`0.20.2`): não é descuido, é conflito de resolução documentado no `pubspec.yaml`.

## Arquitetura

Clean Architecture **por feature**, com dependências apontando só para dentro.

```
lib/
  core/
    config/       ambiente, estratégia de URL, download e convite de instalação
    data/         base dos datasources
    domain/       ano leonístico
    error/        exceções, falhas, Result e as peças de fronteira
    providers/    cliente do PocketBase, sessão e relógio
    routing/      endereços e roteador
    theme/        o único arquivo que declara cor, raio e tamanho de fonte
    ui/           AsyncView, SubmitBar, estados, andaime de tela
    utils/        formatação e validação de forma
    strings.dart  todos os textos da interface, num arquivo só
  features/
    activities/   tipos de participação, participações e presença
    admin/        as ações excepcionais do administrador da plataforma
    auth/         entrada no sistema
    club/         cadastro, acessos, mandatos e encerramento do ano
    members/      associados
    ranking/      ranking, extrato, tabela de pontos, compartilhamento e planilha
pb_migrations/    esquema versionado, API Rules, causas globais e ajustes do servidor
tool/             scripts de build, hooks de Git, conferência de cobertura, servidor local e teste de permissões
```

Cada feature tem `domain/` (entidades, contratos, casos de uso), `data/` (datasource
PocketBase, models, implementação) e `presentation/` (providers, páginas, widgets).

O caminho de uma leitura, da tela ao banco — e a volta, já convertida em entidades
de domínio:

```text
  presentation │ domain                       │ data
 ──────────────┼──────────────────────────────┼─────────────────────────────
               │                              │
   Page        │                              │
     ↓         │                              │
   Notifier ──────→ UseCase ──→ Repository    │
     ↑         │                (interface)   │
     │         │                     ╎        │
     │         │                     ╎ implementado por
     │         │                     ╎        │
     │         │                     └──→ RepositoryImpl
     │         │                              │      ↓
     │         │                              │  RemoteDataSource
     │         │                              │      ↓
     └─── entidades de domínio ───────────────┴── PocketBase (API Rules)
```

As dependências apontam **só para a esquerda**: `domain/` não conhece `data/` nem
`presentation/`. A seta que atravessa a fronteira é a interface do repositório — quem
a implementa fica do outro lado, e é o Riverpod que amarra as duas pontas.

## Decisões técnicas e trade-offs

### 1. Sem backend próprio — o cliente fala direto com o PocketBase, sob API Rules

**Decisão.** Não existe camada de servidor própria. O app chama o PocketBase direto do
navegador; o servidor guarda só schema e autorização, e toda regra de negócio fica em
`domain/`.

**Por quê.** Um backend intermediário aqui seria, em quase toda rota, um repasse de
CRUD — e mais uma superfície para manter, testar e publicar. Um clube de serviço não
tem equipe de plantão. Regra em dois lugares (SQL e Dart) também era duas versões para
manter em dia.

**O trade-off, assumido.** Regra que só o `domain` garante (ano encerrado, teto de 20
tipos, nomes não vazios e únicos, pontos ≥ 1, uma conta = um clube) pode ser burlada por
quem chama a API sem o app, **mas só dentro do próprio clube**. O que cruza clubes fica
na API Rule e é provado no CI, contra um PocketBase de verdade — não confio em revisão
de regra a olho.

### 2. O isolamento entre clubes é API Rule, não filtro no Dart

O filtro por clube existe nas consultas, mas ele é **conveniência**. A garantia é a regra
`club.club_access_via_club.user ?= @request.auth.id`. Quem esquece o filtro recebe lista
vazia, não os dados de outro clube.

O anônimo não lê coleção nenhuma, com duas exceções registradas: a cópia pública
(`public_club`/`public_year`), que exige o `slug` na consulta e mantém o endereço
não-enumerável (`modelo-7k2m`, não `/clube/3`); e o convite ainda não reivindicado, lido
pelo código, com limite de 30 pedidos por minuto por IP e sem nome nem WhatsApp.

O que o servidor confere além do login: clube bloqueado não escreve, só o administrador
reabre ano, slug e bloqueio são imutáveis para o dirigente, convite só vale se não
estiver revogado nem vencido, e toda relação aponta para o mesmo clube.

### 3. Regra de negócio só em `domain/` — restrição estrutural, não estilo

Ordenação do ranking, posições compartilhadas em empate, derivação do ano leonístico,
exclusão de dirigentes e até o texto compartilhado no WhatsApp são **casos de uso ou
métodos de entidade**. Todos testáveis sem widget e sem banco.

O critério que uso para reconhecer regra de negócio: *continuaria verdadeira se o app
fosse trocado por outro?* "Empate compartilha posição" vale no Flutter, no papel e
numa planilha — é regra. "A lista rola verticalmente" só vale nesta tela — não é.

Consequência prática: um `if` num widget consultando cargo, ano encerrado ou pontuação
é a violação típica, e é o que reviso primeiro.

| Regra | Onde mora |
|---|---|
| Ano leonístico derivado da data (julho–junho) | `LionsYear.fromDate()` |
| Presidente e secretário do ano fora do ranking | `ScoreCalculator`, via `Term` e acessos |
| Empate compartilha posição (1º, 1º, 3º) | `Ranking.from` |
| Ano encerrado bloqueia escrita | `WriteGuard` |
| Clube bloqueado não escreve | `WriteGuard` + API Rule |
| Cancelar participação cancela os pontos junto | `ScoreCalculator` (cancelada não soma) |
| Valor do tipo não altera o já lançado | `domain` (ponto copiado no lançamento) |
| Isolamento por clube | **servidor (API Rules)** |

O servidor guarda só autorização; regra de negócio vive só no `domain/`. O que não se
admite é uma regra existir só em `data/` — se um filtro no datasource é a única coisa
que a faz valer, ela está na camada errada.

### 4. As cinco fronteiras têm um arquivo cada

Camada correta isoladamente não basta: os erros caros nascem na junção. Cada travessia
do projeto tem **um** arquivo, e é lá que se mexe.

| Fronteira | Entra | Sai | Onde |
|---|---|---|---|
| SDK → datasource | `ClientException` | Exceção tipada | `core/error/error_mapper.dart` |
| datasource → repositório | Exceção tipada | `Result<T>` | `core/error/guard.dart` |
| repositório → notifier | `Result<T>` | `AsyncValue<T>` | `core/error/result_x.dart` |
| notifier → tela (leitura) | `AsyncValue<T>` | Widget | `core/ui/async_view.dart` |
| tela → notifier (escrita) | ação do usuário | `AsyncValue<void>` | `core/ui/submit_bar.dart` |

**Nenhuma exceção crua chega à camada de UI.** A tela decide o que mostrar pelo *tipo*
da falha (`NotFound`, `PermissionDenied`, `YearClosed`, `NetworkFailure`,
`ValidationFailure`), nunca pelo texto da mensagem. `AsyncError.error` é sempre uma
`Failure` tipada — e existe um teste garantindo exatamente isso.

### 5. Leitura e escrita são fronteiras diferentes

`AsyncView` **substitui a tela** conforme o estado. Num formulário isso é destrutivo: o
usuário preenche, a rede falha, e a tela some levando junto o que ele digitou.

Na marcação de presença isso é requisito explícito do clube — o secretário está de pé,
na frente de todos, com trinta associados esperando. Perder a marcação por causa de um
erro de rede não é aceitável.

Por isso, em escrita, o estado do envio muda **apenas o botão**:

| | Leitura (`AsyncView`) | Escrita (`SubmitBar`) |
|---|---|---|
| Carregando | esqueleto no lugar da tela | botão ocupado, formulário intacto |
| Erro | tela de erro com "tentar de novo" | faixa acima do botão, formulário intacto |
| Sucesso | renderiza o conteúdo | navega ou confirma |

O `SubmitBar` também resolve, num lugar só: duplo toque não envia duas vezes;
`ValidationFailure` aponta o campo em vez de virar faixa genérica; e `YearClosed`
desabilita o envio **antes** do toque, com o motivo visível — ninguém preenche um
formulário inteiro para só então descobrir que o ano fechou.

### 6. UseCase só quando há decisão ou composição

Deliberadamente **não** há um caso de uso para cada operação. Um usecase que só faz
`_repository.foo(x)` não acrescenta informação: acrescenta um arquivo, um provider e um
mock — e o único teste que habilita é "o usecase chamou o repositório", que não protege
contra nada.

Existe usecase quando há **decisão** (`CloseYear` recusando ano já encerrado,
`RegisterClub` normalizando CNPJ e gerando slug) ou **composição** (`GetClubRanking`,
que junta pontuações e estado do ano). Leitura de repasse puro — `currentClub`,
`clubMembers`, `activityTypes` — vai do provider direto ao repositório.

Isso não afrouxa a regra anterior: o que segue proibido, sem exceção, é o provider
*decidir* ou *compor*.

### 7. O CI aplica as migrations com uma chave que só sabe fazer isso

Um token de superusuário como segredo do repositório daria **poder total sobre os dados
a qualquer workflow** — incluindo qualquer action de terceiro que venha a ser adicionada
depois. Por isso o segredo não é um token, e sim uma chave SSH do usuário `pb-deploy`
presa a um comando fixo na VPS: ela não abre shell, não escolhe outro app e só entrega a
pasta `pb_migrations/`. Vazada, permite o que um push na `main` já permite.

No servidor, o comando compara a pasta, faz cópia do banco, troca as migrations e
reinicia; o PocketBase aplica as pendentes ao subir. Se o app não voltar saudável, a
pasta antiga volta. O job `migrar` roda **antes** do `publicar`, então app novo nunca
encontra schema velho.

### 8. O login é o WhatsApp, não um e-mail

Decisão de produto, não atalho de implementação: o secretário de um clube de serviço não
vai decorar mais um usuário, e o número do próprio celular ele já sabe de cor. Muitos
associados sequer usam e-mail com frequência — o WhatsApp é onde o clube já conversa.

O campo tem máscara `(00) 00000-0000` para não deixar dúvida de formato. Por baixo, a
coleção de usuários do PocketBase exige e-mail: `AuthRepository.emailFor` reduz o que foi
digitado a dígitos e monta um endereço técnico a partir deles, de modo que
`(69) 99999-0000` e `69999990000` são a mesma conta. A conversão é **estática e existe
num lugar só**, e hoje só o `AuthRepository` a chama.

O administrador da plataforma é superusuário do PocketBase e entra com e-mail de verdade.

### 9. Detalhes que só aparecem em produção

- **`not_found_handling: "single-page-application"`** no Worker. Sem isso, o link que o
  associado abre no WhatsApp (`/c/modelo-7k2m`) cairia num 404 da Cloudflare, porque
  não existe arquivo nesse caminho.
- **Cabeçalhos de cache** em `web/_headers`: revalidação a cada abertura, no lugar da
  hora padrão da Cloudflare — senão o associado vê o ranking da semana passada.
- **Tela de abertura em `web/index.html`**, para encurtar a tela branca do primeiro
  carregamento em conexão móvel ruim.
- **O endereço do PocketBase entra por `--dart-define`**, resolvido em tempo de compilação. O
  `tool/run.sh` existe porque esquecer os defines não falha alto: o app sobe e só
  quebra no login, com um erro que parece problema de conta.

## Qualidade

O que roda **antes** do código sair da máquina:

| Momento | O quê |
|---|---|
| `pre-commit` | formata os `.dart` do commit e confere o código gerado |
| `pre-push` | `analyze`, `test --coverage`, piso de cobertura e o teste de permissões do PocketBase, quando o binário está instalado |
| CI | os mesmos passos, mais o **teste de isolamento entre clubes contra um PocketBase real** e a auditoria das API Rules |
| Deploy | só depois do CI passar; migrations na VPS primeiro, app depois; publicação concorrente é cancelada, vale a última |

Testes unitários e de widget são obrigatórios; golden test no ranking. Toda regra de
negócio é testada **sem widget, sem `ProviderScope` e sem servidor** — se testar uma
regra exigisse bombear um widget, a regra estaria na camada errada, e a resposta seria
mover a regra, não adaptar o teste.

## Privacidade e métricas

O aplicativo publicado mede **como o produto é usado** e **onde ele falha** — nunca quem
usou. São duas ferramentas: o Sentry recebe apenas a falha inesperada (defeito), e o
PostHog recebe as etapas de uso.

**O que é medido:** o padrão do endereço aberto (`/c/:slug/:ano`, sem o slug e sem o ano
de verdade), qual etapa do lançamento de participação foi concluída, quantos associados
foram marcados presentes, quanto tempo o lançamento levou e o tipo de erro que apareceu
na tela.

**O que nunca sai do navegador:**

- nome de associado ou de dirigente;
- o login (o número de WhatsApp) e a senha;
- CNPJ, nome e slug do clube;
- o código de convite, que é credencial: quem o tem cria conta;
- o endereço da página com os valores reais — ele vira padrão antes de sair;
- o conteúdo de qualquer campo de texto;
- o endereço IP.

Não há gravação de sessão, não há captura automática de clique e não há cookie de
propaganda. O que agrupa por clube é um identificador interno (id do registro), não o nome.

**Como sair:** abra qualquer endereço do sistema com `?no-metrics=1` — por exemplo,
`https://lions-pontos.tektonsoftwares.workers.dev/?no-metrics=1`. A escolha fica gravada
neste navegador e, a partir dali, **nada é inicializado**: nem o Sentry, nem o PostHog.
Não é um filtro no envio; as duas ferramentas simplesmente não começam.

## Rodar localmente

Tudo por **fvm** — a versão do Flutter está fixada em `.fvmrc` (3.44.8). Nunca rode
`flutter upgrade` global: a resolução de dependências depende dessa versão exata.

```bash
fvm flutter pub get

# PocketBase local em 127.0.0.1:8090, com as migrations do repositório.
tool/pb.sh install
tool/pb.sh serve

# Alvo principal: lê o endereço do PocketBase de .env.local e repassa como --dart-define.
./tool/run.sh

# Ou sem servidor nenhum: o app inteiro com repositórios em memória.
# Telas, providers, casos de uso, tema e roteador são os de produção.
./tool/demo.sh   # o mesmo que está publicado em /demo

fvm flutter analyze
fvm flutter test
fvm flutter test --coverage && fvm dart run tool/check_coverage.dart
uv run tool/pb_permissions_test.py   # isolamento entre clubes, num PocketBase descartável

# Geração de código (freezed + json_serializable + riverpod_generator).
# Os arquivos gerados são versionados: clonar e rodar funciona sem gerar nada.
fvm dart run build_runner build --delete-conflicting-outputs
```

Uma vez por clone, ligue os hooks — o Git não os traz sozinho:

```bash
git config core.hooksPath tool/hooks
```

O passo a passo completo, o primeiro clube local e o ensaio da migração estão no
[`SETUP.md`](SETUP.md).

---

## Colocar no ar

### Endereços atuais

| | |
|---|---|
| App (PWA) | https://lionspontos.tektonsoftware.com.br |
| App (endereço da Cloudflare) | https://lions-pontos.tektonsoftwares.workers.dev |
| API (PocketBase 0.40.5) | https://lions-points-api.tektonsoftware.com.br |
| Painel do PocketBase | https://lions-points-api.tektonsoftware.com.br/_/ |

O `lionspontos.tektonsoftware.com.br` é um Custom Domain do Worker `lions-pontos`, ligado
pelo painel da Cloudflare (não está no `wrangler.jsonc`).

Na VPS, o serviço é `pocketbase-lions-points` (porta local 8091, atrás do Caddy), com
dados em `/opt/pocketbase/lions-points`. A API só responde a páginas de duas origens
(`--origins`): `https://lionspontos.tektonsoftware.com.br` e o app no `workers.dev`.

### Publicar uma versão

Push na `main`. Depois do CI passar, o `deploy.yml` envia `pb_migrations/` para a VPS
e, só se ela voltar saudável, compila e publica o app na Cloudflare.

### O que só o dono do projeto faz

Roteiro completo no [`SETUP.md`](SETUP.md).

- criar o superusuário e restringi-lo por IP (`pocketbase superuser ips`);
- copiar os dados (`tool/migrate_postgres_to_pocketbase.py --apply`) e publicar as páginas públicas (`tool/publish_snapshots`);
- cadastrar o secret `POCKETBASE_URL` no GitHub e publicar;
- avisar os dirigentes que a senha virou o próprio login e que o app pede a troca;
- confirmar a exceção da leitura anônima do convite.

---

## Licença

[PolyForm Noncommercial 1.0.0](LICENSE.md). O código pode ser lido, clonado, estudado e
modificado à vontade — inclusive por clubes de serviço, escolas e organizações sem fins
lucrativos, que a licença cobre explicitamente. O que ela não permite é uso com fins
lucrativos.

É uma licença *source-available*, não open source pela definição da OSI: a restrição de
uso comercial é justamente o que a OSI não admite. A escolha é deliberada — o sistema
foi feito para um clube de serviço, e faz sentido que continue servindo a esse tipo de
organização.

---

<p align="center">
  <b>Leandro Rocha</b> ·
  <a href="https://github.com/leandrorochaadm">GitHub</a> ·
  <a href="https://www.linkedin.com/in/leandrorochaadm">LinkedIn</a>
</p>
