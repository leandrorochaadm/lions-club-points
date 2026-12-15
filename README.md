<div align="center">

<h1>🦁 Lions Pontos</h1>

<p><b>Plataforma multi-clube que apura, em tempo real, o prêmio de associado mais atuante de clubes de serviço.</b></p>

<p>Substitui a apuração manual em atas de papel por um ranking público, auditável e sempre atualizado.</p>

<a href="https://github.com/leandrorochaadm/lions-club-points/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/leandrorochaadm/lions-club-points/actions/workflows/ci.yml/badge.svg"></a>
<img alt="Cobertura 95.8%" src="https://img.shields.io/badge/cobertura-95.8%25-brightgreen">
<img alt="3283 testes" src="https://img.shields.io/badge/testes-3283%20passando-brightgreen">
<img alt="Flutter 3.44.8" src="https://img.shields.io/badge/Flutter-3.44.8-02569B?logo=flutter&logoColor=white">
<img alt="Dart 3.12.2" src="https://img.shields.io/badge/Dart-3.12.2-0175C2?logo=dart&logoColor=white">
<img alt="Supabase" src="https://img.shields.io/badge/Supabase-Postgres%20%2B%20RLS-3ECF8E?logo=supabase&logoColor=white">
<img alt="PWA instalável" src="https://img.shields.io/badge/PWA-instal%C3%A1vel-5A0FC8">
<img alt="Licença PolyForm Noncommercial 1.0.0" src="https://img.shields.io/badge/licen%C3%A7a-PolyForm%20Noncommercial-lightgrey">

<h3>
  <a href="https://lionspontos.tektonsoftware.com.br">▶️ Abrir o sistema e tocar em "Entrar na demonstração"</a>
</h3>

<p><a href="https://lionspontos.tektonsoftware.com.br/c/modelo-7k2m">ou veja só o ranking público, como o associado o recebe no WhatsApp</a></p>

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

> Telas do clube de demonstração (Modelo): o clube, o CNPJ e os associados são
> fictícios.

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
| Sem rastro de quem contou | Auditoria automática de todo lançamento |
| Planilha no computador de uma pessoa | Link público, aberto no celular de qualquer associado |
| Um clube, um arquivo | Multi-clube, com dados isolados por clube |

```mermaid
flowchart LR
    board["Diretoria lança a participação"] -->|"já entra aprovada"| points
    member["Associado marca a própria presença"] --> approval{"Diretoria aprova?"}
    reminder["Aviso no celular da diretoria"] -.->|"lembra o que falta"| approval
    approval -->|sim| points["Pontos do tipo de participação"]
    approval -->|não| rejected["Recusada: não pontua"]
    points --> ranking["Ranking e extrato"]
    ranking --> link["Link público no grupo de WhatsApp"]
```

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

### ▶️ https://lionspontos.tektonsoftware.com.br

Na tela de entrada, toque em **Entrar na demonstração**. Você entra como secretário do
clube Modelo, sem digitar login nem senha. Lance uma participação, marque presença em
lote, veja o ranking mudar, abra o extrato de um associado.

É o sistema de verdade, no banco de verdade, com um clube de mentira: o clube, o CNPJ e
os associados são fictícios. O servidor recria o clube toda noite e não deixa trocar a
senha nem apagar a conta de demonstração, então quem chegar depois também entra. Outros
visitantes podem estar mexendo no mesmo clube ao mesmo tempo.

O ranking público, como o associado o recebe no WhatsApp, sem login:
https://lionspontos.tektonsoftware.com.br/c/modelo-7k2m

O link público é intencionalmente aberto: ele é feito para circular no grupo do clube.
O que ele **não** revela é o extrato de dirigentes nem de quem saiu do clube — a rota
pública responde "não encontrado" para esses, e a garantia está no banco, não na tela.

---

## 📊 O projeto em números

| | |
|---|---|
| Testes automatizados | **3283**, em 470 arquivos |
| Cobertura de linhas | **95,8%** (8.432 / 8.802) — o CI barra abaixo de 80% |
| Código de produção | 461 arquivos Dart (fora o gerado) |
| Telas | 32 |
| Migrations versionadas | 74 |
| Módulos de funcionalidade | 16 |
| Linhas de código | 34.115 de produção e 70.086 de teste (fora o gerado) |
| Banco de dados | 21 tabelas e 100 funções |
| Requisitos entregues | 81 de 98, na [situação dos requisitos](docs/requirements-status.md) |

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
| [`supabase/migrations/0005_rls.sql`](supabase/migrations/0005_rls.sql) | Onde o isolamento entre clubes de fato mora, e o que o CI testa contra um Postgres real |

E se preferir olhar teste em vez de código, [`test/features/ranking/domain/`](test/features/ranking/domain/)
mostra a proposta inteira: regra de negócio verificada sem widget, sem `ProviderScope` e
sem banco.

## Stack, e por que cada peça

| Peça | Papel | Por quê |
|---|---|---|
| **Flutter Web (PWA)** | app inteiro | Uma base de código, instalável no celular sem loja de aplicativos — o secretário não vai baixar nada de uma store para marcar presença |
| **Supabase (Postgres + Auth)** | backend | Substitui um backend próprio inteiro. Ver a decisão abaixo |
| **Riverpod 3** + `riverpod_generator` | estado e injeção | O grafo de providers **é** a injeção de dependência: sem service locator global, e todo teste sobrescreve com `overrideWith` |
| **go_router** | rotas | URLs reais, sem `#`, porque o link público precisa ser colável no WhatsApp |
| **Freezed** + `json_serializable` | entidades e DTOs | Imutabilidade e igualdade estrutural de graça; `FieldRename.snake` faz a ponte camelCase ↔ snake_case do Postgres. Classes sem Freezed usam `equatable` |
| **[tekton_core](https://github.com/leandrorochaadm/tekton_core)** | tema, animações e widgets | Pacote próprio, por Git: o app só declara a paleta e as fontes da marca Lions, e os botões, listas, avisos e efeitos vêm prontos e iguais entre os apps |
| **mocktail** | testes | Dublês sem geração de código |
| **Cloudflare Workers** | hospedagem | Serve o build estático na borda. O único código ali é [`worker/index.js`](worker/index.js), poucas linhas que escolhem qual `index.html` (app ou demo) responde a um caminho sem arquivo |
| **Supabase Edge Function** + `pg_cron` | aviso no celular | [`approval-reminders`](supabase/functions/approval-reminders/) manda por Web Push o lembrete de presença a aprovar, no horário agendado no banco |
| **Sentry** + **PostHog** | falhas e uso | Ver [Privacidade e métricas](#privacidade-e-métricas) |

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
    observability/ Sentry, PostHog e a escolha de não ser medido
    providers/    cliente do Supabase e relógio
    routing/      endereços e roteador
    theme/        paleta, fontes e tamanhos da marca Lions sobre o tema do tekton_core
    ui/           AsyncView, SubmitBar, estados, andaime de tela
    utils/        formatação e validação de forma
    strings.dart  todos os textos da interface, num arquivo só
  demo/           repositórios em memória do /demo
  features/
    access_link/        link de acesso que a diretoria manda ao associado
    activities/         tipos de participação e participações
    activity_poll/      enquete "vou participar?" e o resultado
    admin/              as ações excepcionais do administrador da plataforma
    approval_notices/   aviso no celular de presença esperando aprovação
    attendance/         presença marcada pelo associado e aprovada pela diretoria
    auth/               entrada no sistema
    club/               cadastro, acessos, mandatos e encerramento do ano
    club_lookup/        busca do clube por cidade
    gamification/       sequência de participações e comemorações
    location/           listas de CEP e cidades
    member_access/      a área do associado: início, perfil e ranking
    members/            associados
    membership_request/ pedido de entrada no clube
    pending_approvals/  fila de aprovações da diretoria
    ranking/            ranking, extrato, tabela de pontos, compartilhamento e planilha
supabase/         esquema versionado, RLS, gatilhos, massa de dados, função de aviso e agendamentos
worker/           fallback de rota do Worker da Cloudflare
tool/             scripts de build, hooks de Git e conferência de cobertura
```

Cada feature tem `domain/` (entidades, contratos, casos de uso), `data/` (datasource
Supabase, models, implementação) e `presentation/` (providers, páginas, widgets).

O caminho de uma leitura, da tela ao banco:

```mermaid
flowchart LR
    subgraph presentation
        page["Page"] --> notifier["Notifier"]
    end
    subgraph domain
        usecase["UseCase"] --> repo["Repository (interface)"]
    end
    subgraph data
        impl["RepositoryImpl"] --> source["RemoteDataSource"]
    end
    notifier --> usecase
    notifier -.->|"leitura de repasse"| repo
    repo <-.-|"implementada por"| impl
    source --> db[("Supabase: Postgres + RLS")]
```

As dependências apontam **para dentro**, rumo a `domain/`: `presentation/` usa o
domínio, `data/` implementa a interface dele, e `domain/` não conhece nenhuma das duas.
A resposta volta já convertida em entidades de domínio. A seta pontilhada do `Notifier`
ao repositório é a leitura de repasse puro, que dispensa caso de uso (decisão 6). Quem
amarra a interface à implementação é o Riverpod.

**A prova está no ar.** Em [`/demo`](https://lionspontos.tektonsoftware.com.br/demo)
roda **o app de produção** — telas, providers, casos de uso, tema e roteador são
exatamente os mesmos arquivos. A única troca é nos repositórios, por implementações em
memória ([`lib/main_demo.dart`](lib/main_demo.dart)), e os dados somem quando a aba
fecha. Essa troca é a demonstração mais direta da arquitetura descrita aqui e na
[decisão 3](#3-regra-de-negócio-só-em-domain--restrição-estrutural-não-estilo): o
backend inteiro saiu de cena — Supabase, Postgres, RLS, rede — e nenhuma tela, nenhum
caso de uso e nenhuma regra de negócio precisou ser tocada. Se houvesse regra em
`presentation/` ou em `data/`, o demo não subiria.

## Decisões técnicas e trade-offs

### 1. Sem backend próprio — o cliente fala direto com o Postgres, sob RLS

**Decisão.** Não existe camada de servidor entre o app e os dados. O app chama o
Supabase direto do navegador, e a autorização é **Row Level Security** no Postgres.
A única função no servidor, `approval-reminders`, não atende o app: ela só envia o
lembrete agendado no celular da diretoria.

**Por quê.** Um backend intermediário aqui seria, em quase toda rota, um repasse de
CRUD — e mais uma superfície para manter, testar e publicar. Um clube de serviço não
tem equipe de plantão.

**O trade-off, assumido.** A regra de autorização passa a viver em SQL, e escrevê-la
errado expõe dados. Foi por isso que o isolamento entre clubes virou **job próprio no
CI**, contra um Postgres de verdade — não confio em revisão de RLS a olho.

### 2. O isolamento entre clubes é RLS, não `where club_id` no Dart

O filtro por clube existe nas queries, mas ele é **conveniência de consulta**. A
garantia é a política no Postgres. A diferença aparece no dia em que alguém esquece
um filtro: com RLS, a consulta volta vazia; sem RLS, ela volta com os dados de outro
clube.

O visitante anônimo não enxerga tabela alguma — a leitura pública sai por **funções
que exigem o slug**, e é o que mantém o endereço não-enumerável
(`modelo-7k2m`, não `/clube/3`).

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
| Presidente e secretário do ano fora do ranking | `domain`, via `Term` |
| Empate compartilha posição (1º, 1º, 3º) | `domain` + `rank()` no banco |
| Ano encerrado bloqueia escrita | `domain` + RLS |
| Cancelar participação cancela os pontos junto | `domain` + gatilho no banco |
| Valor do tipo não altera o já lançado | `domain` (ponto copiado no lançamento) |
| Isolamento por clube | **banco (RLS)** |

Parte das regras é garantida **também** no Postgres. A duplicação é intencional: o
banco é o guardião, o `domain/` é a expressão em Dart. O que não se admite é uma regra
existir só em `data/` — se um `.eq()` no datasource é a única coisa que a faz valer,
ela está na camada errada.

### 4. As cinco fronteiras têm um arquivo cada

Camada correta isoladamente não basta: os erros caros nascem na junção. Cada travessia
do projeto tem **um** arquivo, e é lá que se mexe.

| Fronteira | Entra | Sai | Onde |
|---|---|---|---|
| SDK → datasource | `PostgrestException` | Exceção tipada | `core/error/error_mapper.dart` |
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

### 7. Migrations não são aplicadas pelo CI — e isso é decisão de segurança

Aplicar o esquema no workflow de deploy exigiria a senha do Postgres como segredo do
repositório, o que daria **DDL em produção a qualquer workflow** — incluindo qualquer
action de terceiro que venha a ser adicionada depois. O token da Cloudflare publica
arquivos estáticos; aquela credencial apagaria tabelas.

Quem guarda a ordem é o hook `pre-push`, que roda `db.sh status` e cancela o push com
migration pendente.

### 8. O login é o WhatsApp, não um e-mail

Decisão de produto, não atalho de implementação: o secretário de um clube de serviço não
vai decorar mais um usuário, e o número do próprio celular ele já sabe de cor. Muitos
associados sequer usam e-mail com frequência — o WhatsApp é onde o clube já conversa.

O campo tem máscara `(00) 00000-0000` para não deixar dúvida de formato. Por baixo, o
Supabase Auth continua trabalhando com e-mail: `AuthRepository.emailFor` reduz o que foi
digitado a dígitos e monta um endereço técnico a partir deles, de modo que
`(69) 99999-0000` e `69999990000` são a mesma conta. A conversão é **estática e existe
num lugar só** — quem precisa do endereço fora da tela de entrada (o cadastro do clube,
que cria a conta do secretário na mesma transação) chama a mesma função, em vez de
remontar a regra.

### 9. Detalhes que só aparecem em produção

- **Fallback de rota em [`worker/index.js`](worker/index.js)**, com `not_found_handling: "none"`.
  Sem ele, o link que o associado abre no WhatsApp (`/c/modelo-7k2m`) cairia num 404,
  porque não existe arquivo nesse caminho. O modo `"single-page-application"` da
  Cloudflare resolvia isso até o `/demo` entrar: ele sempre devolve o `index.html` da
  raiz, e recarregar uma tela do `/demo` abria o app de produção.
- **Cabeçalhos de cache** em `web/_headers`: revalidação a cada abertura, no lugar da
  hora padrão da Cloudflare — senão o associado vê o ranking da semana passada.
- **Tela de abertura em `web/index.html`**, para encurtar a tela branca do primeiro
  carregamento em conexão móvel ruim.
- **Chaves entram por `--dart-define`**, resolvidas em tempo de compilação. O
  `tool/run.sh` existe porque esquecer os defines não falha alto: o app sobe e só
  quebra no login, com um erro que parece problema de conta.

## Qualidade

O que roda **antes** do código sair da máquina:

| Momento | O quê |
|---|---|
| `pre-commit` | formata os `.dart` do commit e confere o código gerado |
| `pre-push` | migrations e esquema do banco em dia, código gerado em dia e número do build — segundos |
| CI | `analyze`, `test --coverage` e o piso de cobertura, mais o **teste de isolamento entre clubes contra um Postgres real** |
| Deploy | só depois do CI passar; publicação concorrente é cancelada, vale a última |

Testes unitários e de widget são obrigatórios; golden test no ranking. Toda regra de
negócio é testada **sem widget, sem `ProviderScope` e sem Supabase** — se testar uma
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
propaganda. O que agrupa por clube é um identificador interno (uuid), não o nome.

**Como sair:** abra qualquer endereço do sistema com `?no-metrics=1` — por exemplo,
`https://lionspontos.tektonsoftware.com.br/?no-metrics=1`. A escolha fica gravada
neste navegador e, a partir dali, **nada é inicializado**: nem o Sentry, nem o PostHog.
Não é um filtro no envio; as duas ferramentas simplesmente não começam.

## Rodar localmente

Tudo por **fvm** — a versão do Flutter está fixada em `.fvmrc` (3.44.8), a mesma do CI.
Nunca rode `flutter upgrade` global: a resolução de dependências depende dessa versão exata.

O caminho curto é o `Makefile` (`make help` lista os alvos):

```bash
make setup      # cria o .env.local a partir do exemplo, baixa as dependências e liga os hooks
make run        # app no Chrome, contra o Supabase do .env.local
make run-demo   # app com dados em memória, sem backend
make test-db    # testes de RLS; precisa de um Postgres descartável de pé (TEST_DATABASE_URL), pois apaga o schema public
```

Os mesmos passos, um a um:

```bash
fvm flutter pub get

# Alvo principal: lê as chaves de .env.local e repassa como --dart-define.
./tool/run.sh

# Ou sem Supabase nenhum: o app inteiro com repositórios em memória.
# Telas, providers, casos de uso, tema e roteador são os de produção.
./tool/demo.sh   # o mesmo que está publicado em /demo

fvm flutter analyze
fvm flutter test
fvm flutter test --coverage && fvm dart run tool/check_coverage.dart

# Geração de código (freezed + json_serializable + riverpod_generator).
# Os arquivos gerados são versionados: clonar e rodar funciona sem gerar nada.
fvm dart run build_runner build --delete-conflicting-outputs
```

Uma vez por clone, ligue os hooks — o Git não os traz sozinho:

```bash
git config core.hooksPath tool/hooks
```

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
