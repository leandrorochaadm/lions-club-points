# Requisitos — Lions Pontos: login do associado

Versão: 1.9 | Data: 13/12/2026
Status: [ ] Rascunho  [ ] Em revisão  [x] Aprovado
Quem aprova: Leandro — dono do produto

Complementa `docs/requirements-lions-ji-parana.md` e vem da entrevista em
`docs/member-login/interview.md`. Esta é a versão indicada no topo. Depois de aprovada,
qualquer mudança vira uma nova versão.

**Para que serve:** o associado passa a lançar a própria presença, para a diretoria não
lançar tudo sozinha e nenhuma presença ficar esquecida. A diretoria só confere e aprova.
Antes do evento, a diretoria também pergunta quem vai, e assim o evento já fica cadastrado
antes de acontecer.

**Diretoria** é o presidente e o secretário do clube.

---

## PARTE 1 — O CAMINHO ENTRE AS TELAS

### 1.1 Por onde a pessoa passa

1. **Entrar** → WhatsApp e senha
   - Cadastro aprovado → associado vai para a aba **Presença**, na parte **Marcar** (Eventos
     para marcar presença), com a barra embaixo (R88); a diretoria vai para **Aprovações
     pendentes**, com a barra da diretoria embaixo (R105)
   - Cadastro aguardando aprovação ou recusado → aviso, e a pessoa continua em Entrar
   - "Criar cadastro" → **Criar cadastro**
2. **Criar cadastro** → cidade, clube, nome, WhatsApp e senha
   - Concluído → aviso de que o cadastro aguarda a aprovação da diretoria → Entrar
3. **Link de acesso recebido da diretoria** → **Criar senha pelo link**
   - Salvo → Eventos para marcar presença
4. **Link da enquete recebido da diretoria** → **Responder enquete**
   - Quem ainda não entrou passa por Entrar e volta direto para a enquete
5. **Eventos para marcar presença** (associado)
   - Evento com enquete → **Responder enquete**
   - Barra embaixo → **Ranking**, **Presença** (Marcar e Minhas presenças), **Extrato** e
     **Perfil** (R88)
   - Perfil → **Meu acesso**, sair e a versão do aplicativo (R89)
6. **Aprovações pendentes** (diretoria), aberta ao entrar, pela aba Aprovações ou pelo
   aviso no celular
7. **Nova reunião**, **Lista de presença do evento**, **Link de acesso** e **Cadastro de
   evento** (diretoria), a partir das telas de hoje
   - Cadastro de evento com enquete → **Resultado da enquete**

### 1.2 Desenho do caminho

```mermaid
flowchart TD
    A[Entrar] --> B{Cadastro aprovado?}
    B -->|Sim, associado| C[Eventos para marcar presença]
    B -->|Sim, diretoria| D[Tela inicial de hoje]
    B -->|Aguardando ou recusado| A
    A --> E[Criar cadastro]
    E --> F[Aguardando aprovação]
    F --> A
    G[Link de acesso da diretoria] --> H[Criar senha pelo link]
    H --> C
    P[Link da enquete] --> Q{Já entrou?}
    Q -->|Sim| R[Responder enquete]
    Q -->|Não| A
    C --> R
    C --> I[Minhas presenças]
    C --> U[Ranking]
    C --> V[Extrato]
    C --> W[Perfil]
    W --> J[Meu acesso]
    D --> S[Nova reunião]
    D --> K[Aprovações pendentes]
    D --> L[Lista de presença do evento]
    D --> M[Link de acesso]
    D --> N[Cadastro de evento]
    N --> T[Resultado da enquete]
```

### 1.3 Telas que só abrem para quem já entrou

- Eventos para marcar presença, Responder enquete, Minhas presenças, Perfil e Meu acesso
- Nova reunião, Aprovações pendentes, Lista de presença do evento, Link de acesso, Cadastro
  de evento e Resultado da enquete

O ranking e o extrato continuam abertos para quem tem o link do clube, como hoje.

### 1.4 Tipos de usuário e o que cada um enxerga

| Tipo de usuário | Telas que abre | Telas que não abre |
|---|---|---|
| Quem ainda não entrou | Entrar, Criar cadastro, Criar senha pelo link, ranking e extrato pelo link do clube | Todas as outras |
| Associado | Eventos para marcar presença, Responder enquete, Minhas presenças, Perfil, Meu acesso, ranking e extrato | Nova reunião, Aprovações pendentes, Lista de presença do evento, Link de acesso, Cadastro de evento, Resultado da enquete |
| Diretoria | Todas as de hoje, mais Nova reunião, Aprovações pendentes, Lista de presença do evento, Link de acesso, Cadastro de evento e Resultado da enquete | — |

### 1.5 Links que a diretoria envia

- **R71** — No Android, com o aplicativo na tela inicial, o link da enquete e o link de
  acesso devem abrir direto no aplicativo. Sem o aplicativo na tela inicial, e sempre no
  iPhone, os links abrem no navegador.
  - Exemplo: o João tem o aplicativo na tela inicial do Android e toca no link do jantar
    no grupo do WhatsApp → cai na enquete dentro do aplicativo.
  - Exemplo: o Pedro não colocou o aplicativo na tela inicial → o link abre no navegador,
    na mesma enquete.

**Histórias:** H1, H8

### 1.6 Barra do associado

**Histórias:** H1, H2, H3

- **R88** — Enquanto o associado estiver em qualquer tela dele, o aplicativo deve mostrar
  uma barra embaixo com 4 abas, nesta ordem: Ranking, Presença, Extrato e Perfil. Ranking
  mostra o ranking do clube do ano atual. Presença tem duas partes, Marcar (os eventos
  para marcar presença) e Minhas (Minhas presenças), e abre em Marcar. Extrato mostra o
  extrato dele no ano atual. A barra continua nas telas abertas a partir das abas, como
  Responder enquete e Meu acesso.
  - Exemplo: o João está em Presença e toca em Ranking → vê o ranking do clube do ano
    atual, com 1 Cartão Você.
  - Exemplo: o João, em Presença, toca em Minhas → vê as presenças dele, com 1 aba marcada
    na barra, a de Presença.
  - Exemplo: o João tem 120 pontos no ano e toca em Extrato → vê o extrato dele, com 120
    pontos.
  - Exemplo: o João abre Responder enquete do jantar de 20/12 → a barra continua embaixo,
    com 4 abas.
  - Exemplo: o presidente entra → 0 barras do associado; a diretoria vê a barra dela
    (R105).
- **R89** — Quando o associado tocar em Perfil, o aplicativo deve mostrar Meu acesso, o
  botão de sair e a versão do aplicativo: número da versão, número da compilação e o
  código da última alteração publicada.
  - Exemplo: o João toca em Perfil no aplicativo da versão 1.2.0, compilação 45, última
    alteração 81232bc → vê "Versão 1.2.0 (45) · 81232bc", 1 item Meu acesso e 1 botão
    Sair.
  - Exemplo: o João toca em Sair no Perfil → volta para Entrar, com 0 abas na barra.

### 1.7 Horário dos prazos

**Histórias:** H2, H4, H8

- **R73** — Todo prazo e todo horário seguem o horário da cidade do clube: o dia começa às
  0h00 e termina às 23h59 nesse horário. Vale para a presença que abre no dia do evento
  (R19), os 30 dias para marcar (R20, R21), o prazo da enquete (R63, R64) e o aviso das 9h
  (R39). Ji-Paraná fica em Rondônia, com 1 hora a menos que Brasília.
  - Exemplo: jantar em 20/12, "Responda até 19/12 às 18h00" → às 17h59 de 19/12 no
    horário de Rondônia (18h59 em Brasília) a resposta é aceita; às 18h00 de 19/12 em
    Rondônia, a enquete já está encerrada.
  - Exemplo: reunião em 05/08 → às 23h59 de 04/08 no horário do clube o João ainda não
    consegue marcar presença; às 0h00 de 05/08, consegue.
  - Exemplo: reunião em 05/08 → às 23h59 de 04/09 no horário do clube o João ainda
    marca; às 0h00 de 05/09, a reunião já saiu da lista.
  - Exemplo: há presenças pendentes → o aviso da manhã chega às 9h00 de Rondônia (10h00
    em Brasília).


### 1.8 Barra da diretoria

**Histórias:** H1, H4, H7

Pedido do dono (11/12/2026), a partir de `temp/plan/plano-barra-da-diretoria-2026-12-11.md`.

- **R105** — Enquanto a diretoria estiver em qualquer tela do clube, o aplicativo deve
  mostrar uma barra embaixo com 5 abas, nesta ordem: Aprovações, Eventos, Associados,
  Ranking e Perfil. A barra continua nas telas abertas a partir das abas, e a aba de onde
  a tela foi aberta fica marcada. Não há menu lateral. Voltar do Android numa aba que não
  é o Ranking leva ao Ranking. Quando houver aprovações pendentes, a aba Aprovações mostra
  um selo com o total, somando presenças e cadastros; sem pendências, sem selo.
  - Exemplo: o presidente está em Aprovações e toca em Ranking → vê o ranking do clube do
    ano atual, com 1 aba marcada, a de Ranking.
  - Exemplo: o presidente abre o extrato do João pela aba Associados → a barra continua,
    com a aba Associados marcada.
  - Exemplo: 25 presenças e 2 cadastros para aprovar → selo "27" na aba Aprovações; com 1
    presença e 0 cadastros, selo "1"; com 0 pendências, 0 selos.
  - Exemplo: o presidente está em Eventos e toca em voltar do Android → abre o Ranking.
- **R106** — Quando a diretoria tocar em Perfil, o aplicativo deve mostrar Tipos de
  evento, Quem tem acesso, Encerrar o ano, o botão Sair e a versão do aplicativo, no
  mesmo formato do Perfil do associado (R89).
  - Exemplo: o presidente toca em Perfil no aplicativo da versão 1.2.0, compilação 45,
    última alteração 81232bc → vê 3 itens (Tipos de evento, Quem tem acesso, Encerrar o
    ano), 1 botão Sair e "Versão 1.2.0 (45) · 81232bc".
  - Exemplo: o presidente toca em Tipos de evento → abre Tipos de evento, com a aba Perfil
    marcada; a seta volta ao Perfil.
  - Exemplo: o presidente toca em Sair → volta para Entrar, com 0 barras.
- Nos textos da tela, "participação" passa a "evento": "Você está na frente pelo número
  de eventos", "Nenhum evento lançado", "1 evento" / "2 eventos".

---

## PARTE 2 — COMO CADA TELA FUNCIONA

### Tela: Entrar

**Para que serve:** a pessoa entra no aplicativo com o WhatsApp e a senha.

**Quem abre esta tela:** todos.

**Histórias:** H1

**Como funciona:**

- **R01** — Quando a pessoa informar o WhatsApp e a senha de um cadastro aprovado, o
  aplicativo deve abrir a tela dela: para o associado, a aba Presença da barra embaixo
  (R88), na parte Marcar, que mostra os eventos para marcar presença; para a diretoria,
  Aprovações pendentes, com a aba Aprovações marcada na barra da diretoria (R105). Se ela
  chegou por um link da enquete, abre a enquete (ver R61).
  - Exemplo: no dia seguinte ao cadastro aprovado, o João digita o WhatsApp dele e a
    senha → entra nos eventos para marcar presença, com 1 aba marcada na barra, a de
    Presença.
  - Exemplo: o presidente digita o WhatsApp dele e a senha → entra em Aprovações
    pendentes, com 1 aba marcada na barra, a de Aprovações, e 0 barras do associado.
  - Exemplo: o João chegou pelo link da enquete do jantar de 20/12 e entra → abre a
    enquete do jantar de 20/12.
- **R72** — A diretoria também entra com o WhatsApp e a senha. Quem da diretoria entra hoje
  com nome de usuário recebe um link de acesso (R15), gerado por outro membro da
  diretoria ou pelo administrador da plataforma, e cadastra o WhatsApp; depois disso, o
  nome de usuário deixa de valer. Ao salvar pelo link, quem é da diretoria cai em
  Aprovações pendentes, como no R01.
  - Exemplo: o secretário entra hoje como "secretario.jp" → recebe o link do presidente,
    informa o WhatsApp e uma senha, e passa a entrar com o WhatsApp.
  - Exemplo: depois de cadastrar o WhatsApp, o secretário tenta entrar com
    "secretario.jp" → vê "WhatsApp ou senha não conferem".
- **R02** — Se o cadastro ainda aguarda aprovação, então o aplicativo deve avisar que o
  cadastro aguarda a aprovação da diretoria, e não deve deixar entrar.
  - Exemplo: o João termina o cadastro à noite e tenta entrar na manhã seguinte, antes da
    aprovação → vê o aviso de que o cadastro aguarda a aprovação da diretoria.
- **R03** — Se o cadastro foi recusado, então o aplicativo deve avisar que o cadastro foi
  recusado e pedir que a pessoa fale com a diretoria, e não deve deixar entrar.
  - Exemplo: depois da recusa, o Carlos tenta entrar com o WhatsApp e a senha → vê o
    aviso de que o cadastro foi recusado e de que deve falar com a diretoria.
- **R04** — Se o WhatsApp ou a senha não conferirem, então o aplicativo deve avisar e
  lembrar que, para criar outra senha, a pessoa fala com a diretoria (ver R16).
  - Exemplo: um mês depois, o João não lembra a senha → vê o aviso e liga para a
    diretoria, que gera um novo link.
- **R92** — Se a pessoa errar a senha de um mesmo WhatsApp 5 vezes seguidas, então o
  aplicativo deve travar esse WhatsApp por 15 minutos, mesmo com a senha certa, e avisar
  quantos minutos faltam e que ela pode falar com a diretoria. Entrar com a senha certa
  zera a contagem.
  - Exemplo: o João erra a senha 4 vezes e acerta na 5ª → entra.
  - Exemplo: o João erra a senha 5 vezes às 10h00 → vê "Muitas tentativas erradas. Tente
    de novo em 15 minutos ou fale com a diretoria."; às 10h14, com a senha certa, ainda
    não entra; às 10h15, entra.
- **R93** — Depois de entrar, a pessoa continua conectada, sem digitar o WhatsApp e a
  senha de novo, até tocar em Sair, salvar um novo link de acesso (R16), apagar o acesso
  (R33) ou a diretoria tirar o acesso (R50). A entrada não vence sozinha.
  - Exemplo: o João entra em 01/08 e só abre o aplicativo de novo 60 dias depois → abre
    direto na aba Presença, sem pedir a senha.

**O que o sistema confere:**

| Informação | O que precisa estar certo | O que aparece quando está errado |
|---|---|---|
| WhatsApp | 11 dígitos, com o DDD (ex.: (69) 99999-0001) | "Informe o seu WhatsApp com DDD." |
| Senha | Preenchida | "Informe a sua senha." |

**O que a pessoa vê em cada situação:**

- Enquanto confere: o botão "Entrar" mostra que está carregando e não aceita outro toque.
- Quando o celular está sem internet: "Sem internet. Confira a conexão e tente de novo."
- Quando as informações não voltam: "Não foi possível entrar agora. Tente de novo."
- Quando dá tudo certo: ver R01.

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| "Entrar" | O aplicativo confere o WhatsApp e a senha (R01 a R04) |
| "Criar cadastro" | Abre Criar cadastro |

---

### Tela: Criar cadastro

**Para que serve:** quem é novo no aplicativo pede para entrar num clube.

**Quem abre esta tela:** quem ainda não entrou.

**Histórias:** H1

**Como funciona:**

- **R05** — Quando a pessoa informar um CEP, o aplicativo deve preencher o estado e a
  cidade desse CEP. Qualquer CEP da cidade serve, porque o CEP só indica a cidade. A busca
  do CEP e as listas de estados e cidades vêm de serviços públicos (ver ADR-002).
  - Exemplo: o João informa o CEP → o aplicativo preenche "Rondônia" e "Ji-Paraná".
  - Exemplo: o João informa o CEP da casa dele, e o Pedro, o CEP do clube; os dois ficam
    em Ji-Paraná → os dois veem a mesma lista de clubes de Ji-Paraná.
- **R06** — O aplicativo deve deixar a pessoa escolher o estado e a cidade em listas, sem
  informar o CEP.
  - Exemplo: o João não sabe o CEP → escolhe "Rondônia" e depois "Ji-Paraná" nas listas.
- **R07** — Se o CEP não for encontrado, então o aplicativo deve avisar "CEP não
  encontrado" e deixar a pessoa escolher o estado e a cidade nas listas.
  - Exemplo: o João digita o CEP com um número trocado → vê "CEP não encontrado" e
    escolhe "Rondônia" e "Ji-Paraná" nas listas.
- **R08** — Quando o estado e a cidade estiverem escolhidos, o aplicativo deve mostrar
  todos os clubes dessa cidade, em ordem alfabética, e deixar escolher um só.
  - Exemplo: o João vê os clubes de Ji-Paraná em ordem alfabética → escolhe o Lions
    Clube de Ji-Paraná.
- **R09** — Se a cidade escolhida não tiver nenhum clube no aplicativo, então o aplicativo
  deve avisar que ainda não há clube dessa cidade.
  - Exemplo: a Ana escolhe "Rondônia" e "Presidente Médici", e nenhum clube de lá usa o
    aplicativo → vê o aviso.
- **R10** — O aplicativo deve pedir nome e sobrenome, WhatsApp, senha e a senha de novo,
  para confirmar.
  - Exemplo: o João informa "João Silva", o WhatsApp dele, a senha e repete a senha.
- **R11** — Se já existir no clube escolhido um associado com o mesmo nome e sobrenome,
  então o aplicativo deve avisar que esse nome já existe no clube, pedir outro sobrenome
  e orientar a falar com a diretoria, porque o cadastro pode já ter sido feito por ela.
  Na comparação, maiúsculas, acentos e espaços a mais não contam. Contam os associados
  ativos, os que saíram do clube e os pedidos de cadastro aguardando aprovação; o pedido
  recusado não conta.
  - Exemplo: já existe "Maria Souza" no clube; outra Maria se cadastra como "Maria Souza"
    → o aplicativo pede outro sobrenome, por exemplo "Maria Souza Lima".
  - Exemplo: o João Silva, já cadastrado pela diretoria e com 120 pontos, tenta se
    cadastrar como "João Silva" → vê que o nome já existe e que deve falar com a
    diretoria (ver R16).
  - Exemplo: o João Silva já existe no clube; alguém se cadastra como "joao  silva" → o
    aplicativo trata como o mesmo nome e mostra o aviso.
  - Exemplo: o Paulo Lima saiu do clube no ano passado; alguém se cadastra como "Paulo
    Lima" → vê o aviso.
  - Exemplo: o pedido da "Ana Costa" ainda aguarda aprovação; outra pessoa pede cadastro
    como "Ana Costa" no mesmo clube → vê o aviso.
  - Exemplo: o pedido da "Ana Costa" foi recusado → outra pessoa se cadastra como "Ana
    Costa" sem ver o aviso.
- **R12** — Se o WhatsApp informado já estiver em outro cadastro, então o aplicativo deve
  avisar que o número já está em uso e orientar a usar outro número ou falar com a
  diretoria. Cada WhatsApp fica em um cadastro só. O número de um cadastro recusado fica
  livre; o de um cadastro aguardando aprovação, não.
  - Exemplo: a Maria, esposa do João, tenta se cadastrar com o mesmo WhatsApp dele → vê
    que o número já está em uso e se cadastra com o número do filho.
  - Exemplo: o Carlos foi recusado no clube A → faz o cadastro no clube B com o mesmo
    WhatsApp, e o aplicativo aceita.
  - Exemplo: o pedido do Carlos no clube A ainda aguarda aprovação → ele tenta outro
    pedido no clube B com o mesmo WhatsApp e vê que o número já está em uso.
- **R13** — Quando a pessoa concluir o cadastro, o aplicativo deve deixá-lo aguardando a
  aprovação da diretoria do clube escolhido, e não deve deixar entrar antes disso (ver
  R02).
  - Exemplo: o João termina o cadastro no Lions Clube de Ji-Paraná; a diretoria aprova
    → só então o João consegue entrar e marcar presença.
- **R14** — Quem teve o cadastro recusado pode pedir o cadastro de novo, em outro clube
  ou no mesmo.
  - Exemplo: o Carlos, recusado porque escolheu o clube errado → faz o cadastro no clube
    certo.
  - Exemplo: três meses depois, o Carlos vira associado do Lions Clube de Ji-Paraná → faz
    o cadastro de novo nesse clube, e a diretoria aprova.

**O que o sistema confere:**

| Informação | O que precisa estar certo | O que aparece quando está errado |
|---|---|---|
| CEP | Opcional; quando informado, precisa existir | "CEP não encontrado. Escolha o estado e a cidade." |
| Estado e cidade | Escolhidos | "Escolha o estado e a cidade." |
| Clube | Um clube escolhido | "Escolha o seu clube." |
| Nome e sobrenome | Preenchidos; não podem repetir outro associado do clube | Ver R11 |
| WhatsApp | 11 dígitos, com o DDD; não pode estar em outro cadastro | "Informe o seu WhatsApp com DDD." e R12 |
| Senha | Pelo menos 8 caracteres, de qualquer tipo | "A senha precisa ter pelo menos 8 caracteres." |
| Senha de novo | Igual à senha | "As senhas não são iguais." |

**O que a pessoa vê em cada situação:**

- Enquanto procura o CEP: o campo da cidade mostra que está carregando.
- Quando a cidade não tem clube: ver R09.
- Quando o celular está sem internet: "Sem internet. Confira a conexão e tente de novo."
- Quando as informações não voltam: "Não foi possível enviar o cadastro. Tente de novo."
- Quando dá tudo certo: "Cadastro enviado. Agora é só esperar a diretoria do seu clube
  aprovar." → volta para Entrar.

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| "Enviar cadastro" | O aplicativo confere tudo (R10 a R12) e deixa o cadastro aguardando aprovação (R13) |
| "Voltar" | Volta para Entrar, sem guardar nada |

---

### Tela: Criar senha pelo link

**Para que serve:** o associado que a diretoria já tinha cadastrado cria o acesso dele;
o mesmo caminho serve para senha esquecida e troca de número.

**Quem abre esta tela:** quem recebeu um link de acesso da diretoria.

**Histórias:** H1

**Como funciona:**

- **R15** — Quando o associado abrir o link de acesso, o aplicativo deve pedir o WhatsApp,
  a senha e a senha de novo. Ao salvar, o associado já entra ligado ao clube e ao
  cadastro que já existia, com os pontos dele, sem nova aprovação. No Android, o link abre
  direto no aplicativo quando ele está na tela inicial (ver R71).
  - Exemplo: a diretoria gera o link do João Silva e envia para ele; o João abre, cria
    a senha, informa o WhatsApp e salva → ao entrar, vê os 120 pontos dele.
- **R16** — O mesmo link serve para quem esqueceu a senha e para quem trocou de número de
  WhatsApp: ao abrir, o associado informa o número e cria uma senha nova.
  - Exemplo: um mês depois, o João não lembra a senha; liga para a diretoria, que gera
    um novo link → o João abre, cria outra senha e entra.
  - Exemplo: o João troca de número; pede o link à diretoria → abre, informa o número
    novo e uma senha, e passa a entrar com o número novo.
  - Ao salvar pelo link, as entradas abertas com o acesso antigo em outros aparelhos são
    encerradas; só o aparelho em que salvou continua conectado.
  - Exemplo: o João continua conectado no celular velho e salva o link no celular novo →
    o celular velho volta para Entrar; 1 aparelho conectado, o novo.
- **R17** — Se o link já foi usado, venceu (mais de 24 horas) ou foi cancelado, então o
  aplicativo deve avisar que o link não vale mais e orientar a pedir outro à diretoria.
  - Exemplo: a diretoria gera o link do João às 10h de 03/12; o João abre às 15h e cria
    a senha → se abrir o mesmo link de novo, ele já não funciona.
  - Exemplo: o João só abre o link às 11h de 04/12 (25 horas depois) → o link já venceu,
    e ele pede outro à diretoria.

O WhatsApp informado segue a mesma regra do cadastro (ver R12).

**O que o sistema confere:**

| Informação | O que precisa estar certo | O que aparece quando está errado |
|---|---|---|
| WhatsApp | 11 dígitos, com o DDD; não pode estar em outro cadastro | "Informe o seu WhatsApp com DDD." e R12 |
| Senha | Pelo menos 8 caracteres, de qualquer tipo | "A senha precisa ter pelo menos 8 caracteres." |
| Senha de novo | Igual à senha | "As senhas não são iguais." |

**O que a pessoa vê em cada situação:**

- Enquanto confere o link: a tela mostra que está carregando.
- Quando o link não vale mais: ver R17.
- Quando o celular está sem internet: "Sem internet. Confira a conexão e tente de novo."
- Quando dá tudo certo: vai para Eventos para marcar presença.

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| "Salvar" | O aplicativo guarda o WhatsApp e a senha, e o associado entra (R15) |

---

### Tela: Eventos para marcar presença

**Para que serve:** o associado marca a própria presença nos eventos do clube e responde
as enquetes.

**Quem abre esta tela:** associado.

**Histórias:** H2, H3, H5, H6, H7, H8

**Como funciona:**

- **R18** — O aplicativo deve mostrar ao associado os eventos que a diretoria cadastrou no
  clube dele, sem que ninguém precise liberar. O associado não cria evento nem altera
  nada dele: só marca a própria presença.
  - Exemplo: a diretoria cadastra "Reunião de 5 de agosto" → ela já aparece para o João
    marcar presença.
- **R19** — Enquanto não chegar o dia do evento, o aplicativo não deve deixar o associado
  marcar presença nele.
  - Exemplo: em 02/12 a diretoria cadastra a "Campanha do agasalho" de 20/12 → o João só
    consegue marcar presença nela a partir de 20/12.
- **R20** — Quando passarem 30 dias do último dia do evento, o aplicativo deve tirar o
  evento da lista do associado. Depois disso, só a diretoria lança a presença dele (ver
  R43).
  - Exemplo: reunião em 05/08 → o último dia para marcar é 04/09; em 05/09 ela já não
    aparece.
  - Exemplo: o João lembra em 20/10 (76 dias depois) → não consegue mais marcar, avisa a
    diretoria, e a diretoria lança a presença dele.
- **R21** — Onde o evento durar mais de um dia, o aplicativo deve deixar o associado marcar
  uma presença para cada dia em que esteve. Cada dia vale os pontos do evento, abre para
  marcar na própria data, e todos fecham juntos, 30 dias depois do último dia.
  - Exemplo: campanha de 20 a 22/12; o João foi nos três dias → marca três presenças, e
    cada uma soma os pontos da campanha.
  - Exemplo: em 20/12 o João só consegue marcar o dia 20 → o dia 21 abre em 21/12.
  - Exemplo: o último dia para marcar qualquer dia da campanha é 21/01 → em 22/01 a
    campanha já não aparece.
- **R22** — Quando o associado marcar presença, o aplicativo deve deixá-la pendente, sem
  contar pontos, até a diretoria aprovar.
  - Exemplo: o João escolhe a reunião de 05/08 e marca a presença → ela fica pendente.
- **R23** — Enquanto a presença estiver pendente, o aplicativo deve deixar o associado
  desfazê-la. Depois de aprovada, não. Desfeita, ele pode marcar de novo dentro do prazo.
  - Exemplo: o João marca por engano a reunião de 12/08, em que não esteve → ele mesmo
    desfaz.
  - Exemplo: a diretoria já aprovou a presença do João em 12/08 → o João não consegue
    mais desfazer.
  - Exemplo: o João desfaz a presença de 12/08 e, no dia seguinte, lembra que esteve lá
    → marca de novo, e ela volta a ficar pendente.
- **R24** — Se já existir uma presença do associado naquele dia do evento, lançada por ele
  ou pela diretoria, então o aplicativo não deve deixar marcar outra.
  - Exemplo: a diretoria já lançou a presença do João na reunião de 05/08 → o João não
    consegue marcar de novo.
  - Exemplo: na campanha de 20 a 22/12, a diretoria lançou o João no dia 20 → o João
    ainda pode marcar os dias 21 e 22, mas não o 20.
- **R25** — Se a presença do associado naquele dia foi recusada, então o aplicativo não deve
  deixar marcar de novo, mesmo dentro dos 30 dias, e deve orientar a falar com a
  diretoria.
  - Exemplo: presença do João em 05/08 recusada em 10/08; em 12/08 ele tenta marcar de
    novo → não consegue e fala com a diretoria.
- **R26** — O aplicativo deve mostrar, em cada evento, a situação da presença do associado:
  pendente, aprovada ou recusada.
  - Exemplo: o João quer saber se a presença da reunião de 05/08 foi aprovada → vê
    "aprovada" no próprio evento.
- **R52** — Onde o evento tiver enquete, o aplicativo deve mostrá-lo na lista desde o
  cadastro, antes do dia dele, para o associado responder (ver R61). A presença continua
  abrindo só no dia do evento (R19).
  - Exemplo: a diretoria cadastra em 01/12 o jantar de 20/12 com enquete → o João vê o
    jantar na lista em 02/12, com a faixa "Falta responder a enquete" e "Responda até 19/12
    às 18h00" (R90), e responde "Vou, levo 2".
- **R53** — Se a diretoria cancelar o evento, então o aplicativo deve tirá-lo da lista. O
  evento com enquete é a exceção: fica na lista até o primeiro dia dele, marcado como
  "Cancelado" (ver R66).
  - Exemplo: a diretoria cancela a reunião de 12/08 → ela sai da lista do João.
  - Exemplo: a campanha de 20 a 22/12, com enquete, é cancelada → aparece como "Cancelado"
    até 20/12 e sai da lista em 21/12.
- **R90** — Onde o evento tiver enquete, o aplicativo deve mostrar no cartão do evento uma
  faixa larga, que abre Responder enquete ao ser tocada (R61), com a situação da enquete
  para o associado, por ícone, cor e frase:
  - enquanto ele não respondeu e o prazo não passou: "Falta responder a enquete", em tom de
    alerta, com "Responda até" e o prazo logo abaixo;
  - quando ele já respondeu: "Enquete respondida", em tom de sucesso, mesmo depois do
    prazo;
  - se o prazo passou e ele não respondeu: "Enquete encerrada", em tom neutro.

  No evento cancelado, a marca "Cancelado" fica no lugar da faixa (R66).
  - Exemplo: jantar de 20/12, prazo 19/12 às 18h00; o João ainda não respondeu e abre a
    lista às 17h59 de 19/12 → 1 faixa "Falta responder a enquete", com "Responda até 19/12
    às 18h00".
  - Exemplo: o mesmo jantar, às 18h00 de 19/12, sem resposta do João → 1 faixa "Enquete
    encerrada".
  - Exemplo: o João respondeu "Vou" em 10/12 e abre a lista às 18h01 de 19/12 → 1 faixa
    "Enquete respondida".
  - Exemplo: o João toca na faixa do jantar de 20/12 → abre a enquete do jantar de 20/12.
  - Exemplo: reunião de 23/12 sem enquete → 0 faixas de enquete no cartão.
- **R91** — O aplicativo deve mostrar cada evento num cartão com o nome, o dia da semana e
  a data, o tipo, a faixa da enquete (R90) e, para cada dia já aberto, o botão "Marcar
  presença" na largura do cartão. Enquanto o dia do evento não chegar (R19), no lugar do
  botão, deve aparecer a frase "A presença abre no dia do evento.". Para caber mais na
  tela, o cartão junta e corta o que se repete, sem diminuir letra nem botão.
  - Exemplo: jantar de sábado, 20/12, social → o cartão mostra "Sábado, 20/12 · Social".
  - Exemplo: em 20/12 o João abre o jantar de 20/12 → 1 botão "Marcar presença", da
    largura do cartão.
  - Exemplo: em 19/12 o João abre o jantar de 20/12 → 0 botões "Marcar presença" e 1 frase
    "A presença abre no dia do evento.".

**O que a pessoa vê em cada situação:**

- Enquanto carrega: a lista mostra que está carregando.
- Quando não há nada para mostrar: "Nenhum evento aberto para marcar presença agora."
- Quando o celular está sem internet: "Sem internet. Confira a conexão e tente de novo."
- Quando as informações não voltam: "Não foi possível carregar os eventos. Tente de novo."
- Quando dá tudo certo ao marcar: o evento passa a mostrar "pendente".

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| "Marcar presença" | A presença fica pendente (R22) |
| "Desfazer" | A presença pendente é desfeita (R23) |
| Faixa da enquete, no evento com enquete | Abre Responder enquete (R90) |
| "Minhas", no topo da aba Presença | Mostra Minhas presenças (R88) |

---

### Tela: Responder enquete

**Para que serve:** o associado avisa antes do evento se vai e com quantas pessoas, para a
diretoria encomendar a quantidade certa.

**Quem abre esta tela:** associado.

**Histórias:** H8

**Como funciona:**

- **R61** — O aplicativo deve abrir a enquete pelo link que a diretoria enviou ou pelo
  evento na lista (R52). Quem ainda não entrou passa por Entrar e, depois de entrar, cai
  direto na enquete. No Android, o link abre direto no aplicativo quando ele está na tela
  inicial (ver R71).
  - Exemplo: o João abre o link do jantar no grupo, entra com o WhatsApp e a senha → já
    vê a enquete do jantar de 20/12.
  - Exemplo: o João não viu o link no grupo → abre o aplicativo, vê o jantar na lista de
    eventos e responde ali.
- **R62** — O aplicativo deve oferecer só as respostas "Vou" e "Não vou". Com "Vou", deve
  pedir quantas pessoas o associado leva junto.
  - Exemplo: o João responde "Vou" e diz que leva 2 pessoas → na soma, são 3 pessoas.
- **R63** — O aplicativo deve deixar responder e mudar a resposta até a data e a hora do
  prazo que a diretoria definiu na enquete (R58), e mostrar esse prazo em destaque, com a
  data e a hora. Passado o prazo, não aceita resposta do associado.
  - Exemplo: o João responde "Vou, levo 2" na segunda e, na quinta, muda para "Não vou".
  - Exemplo: jantar em 20/12, prazo 19/12 às 18h00 → a tela mostra "Responda até 19/12 às
    18h00"; às 17h59 de 19/12 o João ainda responde; às 18h00 a enquete mostra "Enquete
    encerrada" e já não aceita resposta.
- **R64** — Onde o evento durar mais de um dia, o aplicativo deve pedir "Vou" ou "Não vou"
  para cada dia, com um prazo só para todos os dias, e um só número de acompanhantes para
  o evento inteiro.
  - Exemplo: campanha de 20 a 22/12 → o João marca "Vou" no dia 21, "Não vou" nos dias 20
    e 22, e informa que leva 2 pessoas.
  - Exemplo: prazo 18/12 às 20h00 → até 19h59 de 18/12 o João muda a resposta de
    qualquer dia; às 20h00 todas fecham juntas.
- **R65** — Responder "Vou" não deve contar como presença. No dia do evento, o associado
  marca a presença como em qualquer evento (R22).
  - Exemplo: o João respondeu "Vou" e foi ao jantar de 20/12 → em 20/12 ele marca a
    presença, que fica pendente até a diretoria aprovar.
  - Exemplo: o Pedro respondeu "Vou", mas não foi → não marca presença e não ganha pontos.
- **R66** — Se a diretoria cancelar o evento, então o aplicativo deve mostrar a enquete
  como "Cancelado" até o primeiro dia do evento, sem aceitar resposta, e não deve mandar aviso no
  celular (ver R32).
  - Exemplo: o João respondeu "Vou" para o jantar de 20/12; a diretoria cancela o jantar
    em 15/12 → em 16/12 o João abre o aplicativo e vê "Jantar de confraternização —
    Cancelado".
  - Exemplo: em 21/12, o jantar cancelado já não aparece na lista de eventos.

**O que o sistema confere:**

| Informação | O que precisa estar certo | O que aparece quando está errado |
|---|---|---|
| Resposta | "Vou" ou "Não vou", em cada dia | "Escolha se você vai." |
| Pessoas que leva junto | Número inteiro, 0 ou mais, sem limite, quando houver "Vou" | "Informe quantas pessoas você leva. Se for sozinho, deixe 0." |

**O que a pessoa vê em cada situação:**

- Enquanto carrega: a tela mostra que está carregando.
- Quando o prazo passou: "Enquete encerrada."
- Quando o evento foi cancelado: "Este evento foi cancelado."
- Quando o celular está sem internet: "Sem internet. Confira a conexão e tente de novo."
- Quando as informações não voltam: "Não foi possível enviar a sua resposta. Tente de novo."
- Quando dá tudo certo: "Resposta enviada. Você pode mudar até 19/12 às 18h00."

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| "Vou" / "Não vou" | Marca a resposta daquele dia (R62, R64) |
| "Enviar resposta" | Guarda a resposta; pode ser mudada até o prazo (R63) |

---

### Tela: Minhas presenças

**Para que serve:** o associado confere todas as presenças dele e a situação de cada uma.

**Quem abre esta tela:** associado.

**Histórias:** H3, H7

**Como funciona:**

- **R27** — O aplicativo deve mostrar todas as presenças do associado, as que ele marcou e
  as que a diretoria lançou, de todos os anos, da mais recente para a mais antiga, 20 por
  vez.
  - Exemplo: o João tem 45 presenças → a tela mostra as 20 mais recentes; ele pede as
    próximas 20, e depois as últimas 5.
  - Exemplo: a presença que a diretoria lançou para o João em 20/10 → aparece na lista
    dele, como "aprovada".
  - Exemplo: em 20/10 o João não vê mais a reunião de 05/08 na lista de eventos → vê
    "Reunião de 5 de agosto — aprovada" em Minhas presenças.
- **R28** — O aplicativo deve oferecer um filtro pela situação: Todas, Pendentes, Aprovadas,
  Recusadas e Canceladas.
  - Exemplo: o João escolhe "Pendentes" → vê só as 2 presenças que esperam aprovação.
  - Exemplo: o João escolhe "Canceladas" → vê a reunião de 12/08, que a diretoria cancelou.
- **R29** — O aplicativo deve mostrar, em cada presença, o nome do evento, a data, a
  situação e os pontos. Na pendente, na recusada e na cancelada, os pontos aparecem em
  cinza, porque ainda não contam ou não contam mais.
  - Exemplo: "Reunião de 5 de agosto — 05/08 — aprovada — 10 pontos".
  - Exemplo: "Campanha de 9 de agosto — 09/08 — recusada — 10 pontos", em cinza.
  - Exemplo: "Reunião de 12 de agosto — 12/08 — cancelada — 10 pontos", em cinza.
- **R30** — O aplicativo deve deixar o associado desfazer uma presença pendente também
  nesta tela (ver R23).
  - Exemplo: o João abre Minhas presenças, filtra "Pendentes" → desfaz a presença de 12/08.
- **R31** — Só o próprio associado deve ver as presenças pendentes, recusadas e canceladas
  dele. O ranking e o extrato, abertos pelo link do clube, mostram só as aprovadas.
  - Exemplo: a presença do João em 05/08 está pendente → ela aparece em Minhas presenças,
    mas não no extrato aberto do João.
- **R32** — O aplicativo não deve mandar aviso no celular ao associado quando a presença
  for aprovada, recusada ou cancelada: ele fica sabendo ao abrir o aplicativo.
  - Exemplo: a diretoria recusa a presença do João em 05/08 → o João só descobre ao abrir
    Minhas presenças e ver "recusada".

**O que a pessoa vê em cada situação:**

- Enquanto carrega: a lista mostra que está carregando.
- Quando não há nada para mostrar: "Você ainda não tem presenças."
- Quando o filtro não encontra nada: "Nenhuma presença nesta situação."
- Quando o celular está sem internet: "Sem internet. Confira a conexão e tente de novo."
- Quando as informações não voltam: "Não foi possível carregar as suas presenças. Tente
  de novo."

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| Filtro (Todas, Pendentes, Aprovadas, Recusadas, Canceladas) | A lista mostra só as daquela situação (R28) |
| "Ver mais" | Mostra as próximas 20 (R27) |
| "Desfazer", na pendente | A presença é desfeita (R30) |

---

### Tela: Meu acesso

**Para que serve:** o associado apaga o próprio acesso, quando quiser.

**Quem abre esta tela:** associado.

**Histórias:** H1

**Como funciona:**

- **R33** — Quando o associado pedir para apagar o próprio acesso e confirmar, o aplicativo
  deve apagar o WhatsApp e a senha dele e desfazer as presenças pendentes. O nome e as
  presenças aprovadas continuam no ranking do clube, como antes do login existir.
  - Exemplo: o João toca em "Apagar meu acesso" e confirma → o WhatsApp dele some do
    aplicativo, e os 120 pontos dele continuam no ranking.
  - Exemplo: meses depois, o João quer voltar; como o nome dele já existe no clube → pede
    à diretoria um link (R15) e cria o acesso de novo.

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| "Apagar meu acesso" | Pede confirmação: "Seu WhatsApp e sua senha serão apagados, e você não vai mais conseguir entrar. Seus pontos continuam no ranking." |
| "Apagar", na confirmação | Apaga o acesso (R33) e volta para Entrar |
| "Sair" | Sai do aplicativo e volta para Entrar |

---

### Tela: Nova reunião (atalho da tela inicial)

**Para que serve:** no fim do evento, a diretoria cadastra o evento com um toque, e cada
associado marca a própria presença.

**Quem abre esta tela:** diretoria.

**Histórias:** H7

**Como funciona:**

- **R60** — Quando a diretoria tocar em "Nova reunião" no Ranking, o aplicativo deve abrir
  o Cadastro de evento com a data de início e a data de fim de hoje; a diretoria escolhe o
  tipo e salva (R55). Ao salvar ou voltar, a diretoria volta ao Ranking, sem ir para a
  lista de presença. Quem marca a presença é cada associado; quem não entra no aplicativo
  tem a presença lançada depois pela diretoria (R42).
  - Exemplo: a diretoria toca em "Nova reunião" em 05/08 → abre o Cadastro de evento com
    05/08 nas duas datas; escolhe "Reunião ordinária", salva e volta ao Ranking; os
    associados marcam a própria presença naquela noite.
  - Exemplo: a diretoria toca em "Nova reunião" e volta sem salvar → 0 eventos, continua
    no Ranking.
- **R107** — Enquanto o ano mostrado no Ranking estiver encerrado, o aplicativo deve
  mostrar o botão "Nova reunião" desligado, com o texto "Ano encerrado", e não abrir o
  Cadastro de evento. Se o ano for reaberto, o botão volta a ser "Nova reunião".
  - Exemplo: o ano 2026/27 foi encerrado em 30/06/2027 → a diretoria vê "Ano encerrado"
    no botão e, ao tocar, nada abre.
  - Exemplo: o ano 2026/27 foi reaberto em 02/07/2027 → o botão volta a ser "Nova
    reunião".
  - Exemplo: o Antônio não tem celular → a diretoria abre a lista de presença da reunião
    de 05/08 no dia seguinte e lança a presença dele.

O aviso de evento repetido (R56) também vale neste atalho.

**O que a pessoa vê em cada situação:**

- Enquanto cadastra: o botão mostra que está carregando e não aceita outro toque.
- Quando o celular está sem internet: "Sem internet. Confira a conexão e tente de novo."
- Quando as informações não voltam: "Não foi possível cadastrar a reunião. Tente de novo."
- Quando dá tudo certo: "Reunião de hoje cadastrada".

---

### Tela: Aprovações pendentes

**Para que serve:** a diretoria aprova ou recusa as presenças e os cadastros que esperam
decisão.

**Quem abre esta tela:** diretoria.

**Histórias:** H4, H5, H1, H7

**Como funciona:**

- **R34** — O aplicativo deve mostrar numa lista única as presenças pendentes do clube,
  separadas por evento, do evento mais antigo para o mais recente, e os pedidos de cadastro.
  - Exemplo: há 25 pendentes da reunião de 05/08 e 8 da campanha de 09/08 → a diretoria
    vê primeiro "Reunião de 5 de agosto (25)" e depois "Campanha de 9 de agosto (8)".
- **R35** — O aplicativo deve deixar aprovar várias presenças pendentes de uma vez.
  - Exemplo: 25 associados marcaram presença na reunião de 05/08 → a diretoria aprova as
    25 de uma vez, em vez de uma por uma.
- **R36** — Quando a diretoria recusar uma presença, o aplicativo deve deixar de contar os
  pontos dela e mostrá-la ao associado como "recusada".
  - Exemplo: a diretoria confere a ata e as fotos, vê que o João não esteve em 05/08 e
    recusa → o João vê "recusada", e ela não soma pontos.
- **R37** — O aplicativo deve mostrar, em cada pedido de cadastro, o nome, o clube e o
  WhatsApp informado, e deixar aprovar ou recusar. O WhatsApp serve para a diretoria
  falar com a pessoa antes de decidir.
  - Exemplo: chega o pedido de "Carlos Pereira", que ninguém no clube conhece → a
    diretoria fala com ele pelo WhatsApp do pedido.
  - Exemplo: o Carlos escolheu o clube errado → a diretoria recusa.
  - Exemplo: o Carlos só estava curioso → a diretoria o convida para conhecer o clube,
    fora do aplicativo, e recusa o pedido, para não ficar fila de espera.
- **R38** — O aplicativo deve mostrar à diretoria, no topo de Aprovações pendentes, o
  número de aprovações pendentes, separando presenças e cadastros, e o total no selo da
  aba Aprovações (R105).
  - Exemplo: a diretoria entra e vê, no topo de Aprovações pendentes, "25 presenças e 2
    cadastros para aprovar", com o selo "27" na aba.
- **R39** — Quando houver aprovações pendentes, o aplicativo deve mandar à diretoria um
  aviso só no celular, agrupando presenças e cadastros, 1 hora depois do último pedido.
  Se ainda houver pendências, o aviso sai de novo todos os dias às 9h, no horário do
  clube (R73), até não restar nenhuma.
  - Exemplo: a última presença da reunião é marcada às 21h30 → às 22h30 a diretoria
    recebe "25 presenças para aprovar", e não 25 avisos.
  - Exemplo: na mesma noite chegam 2 pedidos de cadastro e 25 presenças → um aviso só:
    "25 presenças e 2 cadastros para aprovar".
  - Exemplo: ela aprova 20 e deixa 5 → no dia seguinte, às 9h, recebe "5 presenças para
    aprovar", e o aviso se repete a cada dia às 9h até ela resolver as 5.
  - Exemplo: ela aprova as 25 antes da manhã seguinte → não recebe aviso de manhã.
- **R40** — Quando alguém da diretoria entrar pela primeira vez num iPhone, o aplicativo
  deve mostrar um passo a passo curto para colocar o aplicativo na tela inicial, porque só
  assim o aviso no celular chega. O número no aplicativo (R38) funciona sempre.
  - Exemplo: alguém da diretoria entra pela primeira vez pelo iPhone, vê o passo a passo
    e coloca o aplicativo na tela inicial → passa a receber "25 presenças para aprovar".
- **R41** — O WhatsApp do associado só deve aparecer para ele mesmo e para a diretoria do
  clube dele. Nunca no ranking nem no extrato aberto. Exceção: o WhatsApp de quem está na
  diretoria do ano aparece aos associados do clube, para falar com ela (R87).
  - Exemplo: a Maria, associada do mesmo clube, abre o ranking e o extrato do João → não
    vê o WhatsApp dele; a diretoria vê.
- **R54** — Se a diretoria cancelar um evento, então o aplicativo deve tirar daqui as
  presenças pendentes dele (ver R57).
  - Exemplo: a reunião de 12/08 tem 5 presenças pendentes; a diretoria cancela → as 5
    saem de Aprovações pendentes, e o número diminui.

**O que a pessoa vê em cada situação:**

- Enquanto carrega: a lista mostra que está carregando.
- Quando não há nada para mostrar: "Nenhuma aprovação pendente."
- Quando o celular está sem internet: "Sem internet. Confira a conexão e tente de novo."
- Quando as informações não voltam: "Não foi possível carregar as aprovações. Tente de
  novo."
- Quando dá tudo certo ao aprovar ou recusar: o item sai da lista, e o número diminui.

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| "Aprovar todas", no grupo do evento | Aprova as presenças pendentes daquele evento (R35) |
| "Aprovar", numa presença | Aprova só aquela presença |
| "Recusar", numa presença | Recusa a presença (R36) |
| "Aprovar", num cadastro | O associado passa a conseguir entrar (R13) |
| "Recusar", num cadastro | O cadastro é recusado (R03, R14) |

---

### Tela: Lista de presença do evento (já existe, muda)

**Para que serve:** a diretoria lança a presença dos associados num evento, como hoje.

**Quem abre esta tela:** diretoria.

**Histórias:** H6, H5

**Como funciona:**

- **R42** — A diretoria continua lançando presenças de todos os associados do clube, e o
  que ela lança conta direto no ranking, sem passar por aprovação.
  - Exemplo: em 20/10 a diretoria lança a presença do João na reunião de 05/08 → ela já
    entra no ranking, sem ficar pendente.
- **R43** — O aplicativo deve deixar a diretoria lançar a presença mesmo depois dos 30 dias
  em que o associado podia marcar (ver R20).
  - Exemplo: em 20/10 o João avisa a diretoria que esteve na reunião de 05/08 → a
    diretoria lança a presença dele.
- **R44** — O aplicativo deve mostrar como "pendente" a presença que o associado marcou e
  ainda espera aprovação, e deixar aprovar ou recusar ali mesmo.
  - Exemplo: a diretoria abre a lista da reunião de 05/08 e vê "João Silva — pendente"
    → aprova ali, e a presença passa a contar no ranking.
- **R45** — Se o associado já tiver presença naquele dia do evento, pendente ou aprovada,
  então o aplicativo não deve deixar lançar outra. Cada associado tem no máximo uma
  presença por dia do evento.
  - Exemplo: o João marcou presença na reunião de 05/08 e ela está pendente → a
    diretoria não consegue lançar outra presença para o João.
- **R46** — O aplicativo deve mostrar como "recusada" a presença recusada e deixar a
  diretoria mudá-la para aprovada, se a recusa foi um engano.
  - Exemplo: o João mostra à diretoria que aparece na foto do evento de 05/08 → a
    diretoria muda de "recusada" para "aprovada", e ela passa a contar no ranking.

---

### Tela: Link de acesso

**Para que serve:** a diretoria gera o link para o associado que ela já tinha cadastrado
criar o acesso, trocar a senha ou trocar o número.

**Quem abre esta tela:** diretoria, a partir do cadastro do associado.

**Histórias:** H1

**Como funciona:**

- **R47** — Quando a diretoria pedir o link de um associado do clube, o aplicativo deve
  gerar um link de acesso para a diretoria enviar a ele.
  - Exemplo: o João Silva liga dizendo que o aplicativo avisou que o nome dele já existe
    → a diretoria gera o link do João e envia para ele.
  - Se o associado já tiver um link ativo, gerar outro cancela o anterior: só vale o mais
    novo.
  - Exemplo: o link do João gerado às 10h00 ainda está ativo; a diretoria gera outro às
    11h00 → o das 10h00, aberto às 11h05, avisa que o link não vale mais.
- **R48** — O link só pode ser usado uma vez e vale por 24 horas (ver R17).
  - Exemplo: a diretoria gera o link às 10h00 de 03/12 → às 9h59 de 04/12 ele ainda
    funciona; às 10h00 de 04/12 já venceu.
- **R49** — O aplicativo deve deixar a diretoria cancelar um link que ainda não foi usado.
  - Exemplo: a diretoria manda o link do João por engano no grupo do clube; percebe na
    hora → cancela o link e manda outro só para o João.
- **R50** — O aplicativo deve mostrar quem usou cada link: o dia e o WhatsApp informado. Se
  não foi o associado, a diretoria tira o acesso dessa pessoa e manda um link novo ao
  associado. Tirar o acesso apaga o WhatsApp e a senha e desfaz as presenças pendentes
  marcadas com ele; as aprovadas continuam (como em R33).
  - Exemplo: o link do João foi usado às 9h de 03/12 com um WhatsApp que não é o dele →
    a diretoria tira esse acesso e manda um link novo ao João, que cria a própria senha.
  - Exemplo: quem usou o link do João marcou 2 presenças, ainda pendentes → ao tirar o
    acesso, as 2 são desfeitas; a presença de 05/08, já aprovada, continua.

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| "Gerar link de acesso" | Gera o link (R47) e oferece copiar ou enviar |
| "Cancelar link" | O link para de funcionar (R49) |
| "Tirar acesso" | O WhatsApp e a senha usados com o link são apagados, e quem entrou com eles sai (R50) |

---

### Tela: Cadastro de evento (já existe, muda)

**Para que serve:** a diretoria cadastra, altera e cancela o evento, como hoje, e escolhe
se ele tem enquete.

**Quem abre esta tela:** diretoria.

**Histórias:** H2, H7, H8

**Como funciona:**

- **R51** — O aplicativo deve pedir a data de início e a data de fim do evento. No evento
  de um dia só, as duas são iguais.
  - Exemplo: a diretoria cadastra a campanha de 20 a 22/12 → os associados marcam uma
    presença por dia (ver R21).
  - Exemplo: a diretoria cadastra a reunião de 05/08, com início e fim em 05/08 → o
    evento funciona como hoje.
- **R55** — O aplicativo deve pedir tipo, nome, pontos (vindos do tipo), causa global, "O
  que aconteceu?", data de início e data de fim. O evento não tem horário.
  - Exemplo: a diretoria cadastra "Campanha do agasalho", do tipo "Campanha", com os
    pontos do tipo, de 20 a 22/12.
- **R56** — Se já existir outro evento do mesmo tipo em algum dos dias, então o aplicativo
  deve avisar "Já existe um evento desse tipo neste dia" e só salvar se a diretoria
  confirmar. Vale no cadastro, na alteração da data ou do tipo e no atalho Nova reunião
  (R60). Evento cancelado não conta.
  - Exemplo: alguém da diretoria cadastra a "Reunião ordinária" de 05/08 às 21h; às 21h05
    outra pessoa da diretoria toca em "Nova reunião" e escolhe "Reunião ordinária" → vê o
    aviso e desiste.
  - Exemplo: o clube faz duas reuniões do mesmo tipo no mesmo dia → a diretoria vê o
    aviso, confirma, e a segunda reunião é cadastrada.
  - Exemplo: a diretoria cadastra a "Campanha" de 20 a 22/12, mas já existe uma
    "Campanha" em 21/12 → vê o aviso, porque um dos dias já tem evento do mesmo tipo.
  - Exemplo: a diretoria muda a data da "Reunião ordinária" de 04/08 para 05/08, e já
    existe outra "Reunião ordinária" em 05/08 → vê o mesmo aviso e só salva se confirmar.
  - Exemplo: a "Reunião ordinária" de 05/08 foi cancelada → a diretoria cadastra outra
    "Reunião ordinária" em 05/08 sem ver o aviso.
- **R57** — Quando a diretoria cancelar o evento, o aplicativo deve mostrar todas as
  presenças dele, pendentes ou aprovadas, como "cancelada", sem contar pontos, e tirar o
  evento da lista de eventos (R53) e das Aprovações pendentes (R54). A presença recusada
  continua recusada.
  - Exemplo: a reunião de 12/08 tem 20 presenças aprovadas e 5 pendentes; a diretoria
    cancela → as 25 aparecem como "cancelada" em Minhas presenças de cada associado, com
    os pontos em cinza.
  - Exemplo: a presença do Carlos em 12/08 estava recusada; a diretoria cancela a reunião
    → a do Carlos continua "recusada".
- **R58** — O aplicativo deve deixar a diretoria escolher, no cadastro, se o evento tem
  enquete. Evento sem essa escolha não tem enquete. Com enquete, a diretoria informa
  obrigatoriamente a data e a hora do prazo para responder, no horário do clube (R73),
  sem limite de data. Ao salvar, abre o Resultado da enquete, com o link para enviar
  (R70).
  - Exemplo: a diretoria precisa saber quantos pratos encomendar → cadastra o jantar de
    confraternização de 20/12 com enquete, prazo 19/12 às 18h00, e manda o link no grupo.
  - Exemplo: a diretoria marca a enquete e deixa o prazo em branco → vê "Informe a data e
    a hora do prazo da enquete." e o evento não é salvo.
  - Exemplo: a reunião ordinária é cadastrada sem enquete → ninguém recebe pergunta.
- **R59** — Se a diretoria mudar a data de um evento com enquete, então o aplicativo deve
  apagar as respostas, pedir um prazo novo e recomeçar a enquete.
  - Exemplo: o jantar de 20/12 tem 30 respostas e muda para 27/12 → a diretoria informa o
    prazo 26/12 às 18h00, as 30 respostas são apagadas, a enquete mostra "Responda até
    26/12 às 18h00", e cada um responde de novo.
- **R74** — Quando a diretoria tocar em "Cancelar evento", o aplicativo deve pedir
  confirmação, porque o cancelamento não pode ser desfeito. Cancelou por engano: a
  diretoria cadastra o evento de novo, e os associados marcam a presença outra vez.
  - Exemplo: a diretoria toca em "Cancelar evento" na reunião de 12/08 → vê "O
    cancelamento não pode ser desfeito. Cancelar o evento?" e confirma.
  - Exemplo: a diretoria cancelou a reunião de 12/08 por engano → não há como reativar;
    ela cadastra a reunião de 12/08 de novo.
- **R75** — Se o evento já tiver alguma presença, pendente, aprovada ou recusada, então o
  aplicativo não deve deixar mudar a data de início nem a de fim, e deve orientar a
  cancelar e cadastrar de novo.
  - Exemplo: a reunião de 05/08 tem 20 presenças; a diretoria tenta mudar para 06/08 → vê
    "Este evento já tem presenças. Para mudar a data, cancele e cadastre de novo."
  - Exemplo: a reunião de 05/08 ainda não tem nenhuma presença → a diretoria muda para
    06/08 e salva.

---

### Tela: Resultado da enquete

**Para que serve:** a diretoria vê quantas pessoas vão ao evento, confirma com quem ainda
não respondeu e envia o link da enquete.

**Quem abre esta tela:** diretoria, a partir do cadastro do evento com enquete.

**Histórias:** H8

**Como funciona:**

- **R67** — O aplicativo deve mostrar o total de pessoas do evento inteiro (quem vai, mais
  as pessoas que cada um leva) e, em cada dia, a lista de quem vai e de quem não vai, sem
  quantidade por dia.
  - Exemplo: no jantar de 20/12, o João vai e leva 2 pessoas → entram 3 no total.
  - Exemplo: na campanha de 20 a 22/12, o João leva 2 pessoas e marca "Vou" nos dias 21 e
    22 → no total entram 3 pessoas; nos dias 21 e 22 aparece "João Silva — vai", e no dia
    20, "João Silva — não vai".
- **R68** — O aplicativo deve mostrar todos os associados do clube que ainda não
  responderam, com o nome e os botões "Ligar" e "WhatsApp", que abrem a ligação ou a
  conversa no WhatsApp. Quem não tem acesso aparece só com o nome, sem os botões.
  - Exemplo: em 19/12 a diretoria abre a enquete do jantar, vê quem ainda não respondeu e
    toca em "WhatsApp" ao lado do nome do Carlos para confirmar com ele.
  - Exemplo: o Antônio não tem celular → aparece na lista só com o nome.
- **R69** — O aplicativo deve deixar a diretoria marcar a resposta de qualquer associado,
  ao lado do nome: "Vou", com quantas pessoas leva, ou "Não vou". A diretoria também
  responde por si, e a resposta entra no total. A diretoria marca mesmo depois do prazo
  (R63), para fechar a contagem.
  - Exemplo: o Antônio vai ao jantar → a diretoria marca "Vou" para ele ali mesmo.
  - Exemplo: a diretoria liga para o Carlos, que diz que não vai → ela marca "Não vou"
    para ele.
  - Exemplo: o presidente responde "Vou" e leva 1 pessoa → entram 2 pessoas no total.
  - Exemplo: o prazo fechou em 19/12 às 18h00; às 19h00 o Carlos liga dizendo que vai →
    a diretoria marca "Vou" para ele.
- **R70** — O aplicativo deve deixar a diretoria copiar ou enviar o link da enquete.
  - Exemplo: a diretoria toca em "Enviar link" e escolhe o grupo do clube no WhatsApp.

**O que a pessoa vê em cada situação:**

- Enquanto carrega: a tela mostra que está carregando.
- Quando todos responderam: a lista "Sem resposta" mostra "Todos responderam."
- Quando o celular está sem internet: "Sem internet. Confira a conexão e tente de novo."
- Quando as informações não voltam: "Não foi possível carregar a enquete. Tente de novo."
- Quando dá tudo certo ao marcar uma resposta: o nome sai de "Sem resposta" e o total
  muda.

**O que acontece quando a pessoa toca em cada coisa:**

| A pessoa toca em | O que acontece |
|---|---|
| "Ligar" | Abre a ligação para o WhatsApp do associado (R68) |
| "WhatsApp" | Abre a conversa com o associado no WhatsApp (R68) |
| "Vou" / "Não vou", ao lado do nome | Guarda a resposta daquele associado (R69) |
| "Copiar link" / "Enviar link" | Copia ou compartilha o link da enquete (R70) |

### Gamificação: Cartão Você, comemoração e sequência

**Para que serve:** dar ao associado um motivo para voltar: ver quanto falta para subir no
ranking, comemorar a presença aprovada e manter a sequência de reuniões.

**Quem abre esta tela:** o associado logado que concorre no ranking do ano.

**Como funciona:**

- **R76** — Quando o associado logado abrir o ranking do ano atual, o aplicativo deve
  mostrar no topo o Cartão Você: a posição dele, quanto falta para subir, o aviso sobre
  quem está abaixo e a sequência de reuniões. Só pontos, nunca o nome de outra pessoa.
  Não aparece para a diretoria do ano, em ano passado nem para quem abriu pelo link.
  O Cartão Você, a sequência e a comemoração de cada associado só aparecem para ele
  mesmo: nem outro associado nem a diretoria veem.
  - Exemplo: o João está em 3º → vê "3º lugar" no topo do ranking.
- **R77** — O aplicativo deve mostrar "Faltam X pontos para você subir de posição", em
  que X é a diferença para quem está logo acima, mais 1. O desempate não entra na conta.
  - Exemplo: acima com 40 pontos, João com 32 → "Faltam 9 pontos para você subir de
    posição".
- **R78** — O aplicativo deve mostrar "Faltam X pontos para alguém te passar", em que X é
  a diferença para quem está logo abaixo, mais 1. O último colocado não vê esse aviso.
  - Exemplo: João com 32 pontos, abaixo com 25 → "Faltam 8 pontos para alguém te passar".
- **R79** — Em 1º lugar sozinho, o aplicativo mostra só "Você tem X pontos de vantagem".
  Empatado com outra pessoa, mostra "Você está empatado. 1 ponto e você passa." no lugar
  de quanto falta para subir.
  - Exemplo: João em 1º com 50, 2º com 42 → "Você tem 8 pontos de vantagem".
  - Exemplo: João e Maria em 1º com 42 → "Você está empatado. 1 ponto e você passa."
- **R80** — Quando o associado abrir o aplicativo, ou voltar a ele, com presenças aprovadas que ainda não viu
  naquele aparelho, o aplicativo deve comemorar uma vez: confete leve, "+X pontos" subindo
  e uma vibração curta. Na primeira vez que a pessoa entra no aparelho, não comemora as antigas. Com
  "reduzir movimento" ligado, mostra "+X pontos" direto, sem confete e sem contagem.
  - Exemplo: presenças de 10 e 5 pontos aprovadas → uma comemoração com "+15 pontos".
- **R81** — O Cartão Você deve mostrar "X reuniões seguidas": eventos seguidos, de tipo que
  conta na sequência, com presença aprovada em ao menos um dia. Evento cancelado, presença pendente e prazo
  ainda aberto não quebram; presença recusada ou falta com o prazo vencido quebram. Não
  volta a zero na virada do ano.
  - Exemplo: reuniões de 05/08 e 19/08 aprovadas, 12/08 cancelada → "2 reuniões
    seguidas".
- **R82** — O aplicativo deve deixar a diretoria marcar, em cada tipo de evento, se ele
  conta na sequência. "Reunião ordinária" já vem marcado.
  - Exemplo: clube novo → "Reunião ordinária" marcado, "Evento" e "Campanha" não.
  - Exemplo: "Reunião ordinária" arquivado e ainda marcado → as reuniões dele continuam
    contando.

### Gamificação: incentivo à Diretoria

**Para que serve:** a diretoria aprova as presenças mais rápido, porque vê quem está
esperando, confere com a ajuda da enquete e sente que fechou o trabalho.

**Quem abre esta tela:** a diretoria.

**Como funciona:**

- **R83** — Enquanto houver presenças pendentes, o topo de Aprovações pendentes deve mostrar,
  abaixo do número de pendências (R38), quantos associados esperam e há quantos dias a
  presença mais antiga espera. Cadastros não entram nessa conta.
  - Exemplo: 25 presenças de 8 associados, a mais antiga de 05/08, hoje 11/08 → "8
    associados esperam para ver os pontos" e "A mais antiga espera há 6 dias".
- **R84** — Quando alguém da diretoria aprovar ou recusar a última pendência do clube
  (presenças e cadastros), o aplicativo deve mostrar "Tudo em dia!" com confete leve. Abrir
  a lista já vazia ou zerar por cancelamento de evento não comemora.
  - Exemplo: a diretoria toca em "Aprovar todas" nas últimas 25 → "Tudo em dia!".
- **R85** — Em evento com enquete, a diretoria deve ver, ao lado de cada presença pendente,
  "Disse que ia" ou "Disse que não ia", conforme a resposta daquele dia. A marca só
  informa; a enquete continua sem contar presença.
  - Exemplo: o Carlos respondeu "Não vou" e marcou presença → "Disse que não ia".
- **R86** — Quando a presença do associado estiver pendente há 3 dias ou mais, o aplicativo
  deve mostrar a ele "Sua presença espera a aprovação há N dias" e o botão "Falar com a
  Diretoria", que abre o WhatsApp de quem ele escolher da diretoria, com uma mensagem
  amigável pronta, com o nome dele e o evento.
  - Exemplo: presença de 05/08, hoje 08/08 → o João toca no botão, escolhe o Carlos e
    a conversa abre com "Oi, Carlos! Aqui é o João Silva. Marquei presença em Reunião
    ordinária de 05/08 e ela ainda está esperando aprovação. Quando puder, dá uma
    olhadinha? Obrigado!".
- **R87** — Os associados do clube passam a ver o WhatsApp de quem está na diretoria do
  ano, só para falar com ela. Muda o R41.
  - Exemplo: associado de outro clube → não vê o WhatsApp da diretoria.

### Gamificação: efeitos na tela

**Para que serve:** cada mudança na gamificação aparece na tela com um efeito curto que
explica o que mudou; o que não muda fica parado. Os efeitos e componentes vêm do
tekton_core e seguem a skill flutter-ui-design. Com "reduzir movimento" ligado, o valor
novo aparece no lugar, sem deslocamento; o texto sempre diz o que mudou, nunca só o
movimento.

**Como funciona:**

- **R76** — Enquanto o ranking carrega, o lugar do Cartão Você mostra um esqueleto no
  formato dele (`Skeleton`). Ao terminar, o cartão entra uma vez (`Reveal`). Ao atualizar o
  ranking, a posição nova desliza para cima quando melhora e para baixo quando piora
  (`ValueSwitcher`).
  - Exemplo: o João passa de 3º para 2º → "2º lugar" entra subindo.
- **R77, R78 e R79** — Ao atualizar o ranking, o número da frase conta do valor antigo até o
  novo (`AnimatedCount`). Quando a frase muda de tipo (subir, empate, vantagem), a nova
  entra deslizando (`ValueSwitcher`).
  - Exemplo: "Faltam 9 pontos" passa a "Faltam 4 pontos" → o número conta de 9 até 4.
  - Exemplo: "Faltam 2 pontos para você subir de posição" passa a "Você está empatado. 1
    ponto e você passa." → a frase nova entra deslizando.
- **R80** — O confete é o `CelebrationBurst` (a criar no tekton_core), "+X pontos" conta
  de 0 até X (`AnimatedCount`) e a vibração vem no fim da contagem. Com "reduzir
  movimento", o valor final aparece na hora, sem contagem, e a vibração vem junto.
- **R81** — Quando a sequência aumenta, o número conta do valor antigo até o novo
  (`AnimatedCount`). Quando a sequência quebra, a frase sai do cartão sem comemoração.
  - Exemplo: "2 reuniões seguidas" passa a "3 reuniões seguidas" → o número conta de 2 até 3.
- **R82** — A marca "Conta na sequência" é um interruptor (`AppSwitchTile`), com vibração
  leve ao tocar.
- **R83** — As duas frases aparecem e somem crescendo (`ExpandReveal`), e o número de
  associados conta até o novo valor (`AnimatedCount`) quando muda.
  - Exemplo: a última presença pendente é aprovada → as duas frases somem.
- **R84** — O confete é o `CelebrationBurst`, com o sinal de pronto (`SuccessCheck`) ao
  lado de "Tudo em dia!" e vibração no fim. Com "reduzir movimento", o sinal aparece pronto.
- **R85** — A marca "Disse que ia" / "Disse que não ia" é parada (a lista é conferida
  muitas vezes ao dia), com ícone e cor do tema: sucesso para "Disse que ia", aviso para
  "Disse que não ia".
- **R86** — O aviso de espera aparece com o tom de aviso do tema. "Falar com a Diretoria"
  é um botão do tekton_core (`AppButton`), e a escolha da pessoa da Diretoria abre numa
  folha de baixo (`showAppBottomSheet`).

---

## PARTE 3 — O QUE APARECE EM CADA TELA

### O que a pessoa preenche em: Entrar

| Ordem | Informação pedida | Como é preenchida | Obrigatória? | Formato / limite | Observação |
|---|---|---|---|---|---|
| 1 | WhatsApp | Digitando | Sim | (00) 00000-0000 | |
| 2 | Senha | Digitando | Sim | | com o olho para mostrar ou esconder |

### O que a pessoa preenche em: Criar cadastro

| Ordem | Informação pedida | Como é preenchida | Obrigatória? | Formato / limite | Observação |
|---|---|---|---|---|---|
| 1 | CEP | Digitando | Não | 00000-000 | só para achar a cidade; não fica guardado |
| 2 | Estado | Escolhendo na lista | Sim | | preenchido pelo CEP, quando houver |
| 3 | Cidade | Escolhendo na lista | Sim | | preenchida pelo CEP, quando houver |
| 4 | Clube | Escolhendo na lista | Sim | um só | clubes da cidade, em ordem alfabética |
| 5 | Nome e sobrenome | Digitando | Sim | | não pode repetir no clube (R11) |
| 6 | WhatsApp | Digitando | Sim | (00) 00000-0000 | um cadastro por número (R12) |
| 7 | Senha | Digitando | Sim | pelo menos 8 caracteres | |
| 8 | Senha de novo | Digitando | Sim | igual à senha | |

### O que a pessoa preenche em: Criar senha pelo link

| Ordem | Informação pedida | Como é preenchida | Obrigatória? | Formato / limite | Observação |
|---|---|---|---|---|---|
| 1 | WhatsApp | Digitando | Sim | (00) 00000-0000 | um cadastro por número (R12) |
| 2 | Senha | Digitando | Sim | pelo menos 8 caracteres | |
| 3 | Senha de novo | Digitando | Sim | igual à senha | |

### O que a pessoa preenche em: Responder enquete

| Ordem | Informação pedida | Como é preenchida | Obrigatória? | Formato / limite | Observação |
|---|---|---|---|---|---|
| 1 | Vou / Não vou | Escolhendo, um por dia do evento | Sim | | prazo de cada dia: 1 dia antes dele (R63, R64) |
| 2 | Pessoas que leva junto | Digitando | Sim, com algum "Vou" | número inteiro, 0 ou mais, sem limite | um número só para o evento inteiro (R64) |

### O que a pessoa preenche em: Nova reunião

| Ordem | Informação pedida | Como é preenchida | Obrigatória? | Formato / limite | Observação |
|---|---|---|---|---|---|
| 1 | Os campos do Cadastro de evento | Como no Cadastro de evento | | | abre com a data de hoje (R60) |

### O que a pessoa preenche em: Cadastro de evento

| Ordem | Informação pedida | Como é preenchida | Obrigatória? | Formato / limite | Observação |
|---|---|---|---|---|---|
| 1 | Tipo | Escolhendo na lista | Sim | | traz os pontos |
| 2 | Nome | Digitando | Sim | | |
| 3 | Pontos | Vindos do tipo | Sim | | |
| 4 | Causa global | Escolhendo na lista | Como hoje | | |
| 5 | O que aconteceu? | Digitando | Como hoje | | |
| 6 | Data de início | Escolhendo no calendário | Sim | dd/mm/aaaa | sem horário (R55) |
| 7 | Data de fim | Escolhendo no calendário | Sim | igual ou depois do início | igual ao início no evento de um dia (R51) |
| 8 | Tem enquete? | Marcando | Não | sim ou não | (R58) |
| 9 | Prazo da enquete | Escolhendo data e hora | Sim, com enquete | dd/mm/aaaa hh:mm | horário do clube, sem limite (R58) |

### Lista de: Minhas presenças

- O que aparece de cada item, nesta ordem: nome do evento, data, situação e pontos.
- Como vem ordenado quando a tela abre: da mais recente para a mais antiga.
- O que a pessoa pode usar para reduzir a lista: filtro Todas, Pendentes, Aprovadas,
  Recusadas, Canceladas.
- Quantidade por vez: 20 itens, e carrega mais ao tocar em "Ver mais".
- O que acontece ao tocar em um item: na pendente, aparece "Desfazer".

### Lista de: Aprovações pendentes

- O que aparece de cada item, nesta ordem: grupos por evento ("Reunião de 5 de agosto
  (25)"), com o nome de cada associado; depois, os pedidos de cadastro, com nome, clube e
  WhatsApp.
- Como vem ordenado quando a tela abre: do evento mais antigo para o mais recente; os
  pedidos de cadastro também, do mais antigo para o mais recente.
- Quantidade por vez: todas.
- O que acontece ao tocar em um item: aparecem "Aprovar" e "Recusar".

### Lista de: Resultado da enquete

- O que aparece no topo: total de pessoas do evento inteiro e o prazo da enquete.
- Em cada dia: quem vai e quem não vai, só com o nome.
- "Sem resposta": nome de cada associado, com "Ligar" e "WhatsApp" para quem tem acesso, e
  "Vou" / "Não vou" ao lado de cada nome.
- Como vem ordenado: em ordem alfabética.
- Quantidade por vez: todos.

### Menu

Associado: barra embaixo com 4 abas (R88), em todas as telas dele.

1. Ranking
2. Presença — Marcar (abre ao entrar) e Minhas
3. Extrato
4. Perfil — Meu acesso, Sair e a versão do aplicativo (R89)

Diretoria: barra com Aprovações, Eventos, Associados, Ranking e Perfil (R105); o Perfil
reúne Tipos de evento, Quem tem acesso, Encerrar o ano, Sair e a versão (R106). O Ranking
ganha o botão flutuante "Nova reunião".

### Textos que aparecem escritos na tela

| Onde | Texto |
|---|---|
| Entrar, cadastro aguardando | "Seu cadastro ainda está aguardando a aprovação da diretoria." |
| Entrar, cadastro recusado | "Seu cadastro foi recusado. Fale com a diretoria do seu clube." |
| Entrar, dados não conferem | "WhatsApp ou senha não conferem. Esqueceu a senha? Fale com a diretoria." |
| Criar cadastro, CEP | "CEP não encontrado. Escolha o estado e a cidade." |
| Criar cadastro, cidade sem clube | "Ainda não há clube desta cidade no aplicativo." |
| Criar cadastro, nome repetido | "Já existe um associado com este nome no clube. Use outro sobrenome ou fale com a diretoria: talvez ela já tenha feito o seu cadastro." |
| Criar cadastro, WhatsApp em uso | "Este WhatsApp já está em uso. Use outro número ou fale com a diretoria." |
| Senha curta | "A senha precisa ter pelo menos 8 caracteres." |
| Criar cadastro, enviado | "Cadastro enviado. Agora é só esperar a diretoria do seu clube aprovar." |
| Link que não vale mais | "Este link não vale mais. Peça um novo à diretoria." |
| Evento, presença recusada | "Sua presença foi recusada. Fale com a diretoria." |
| Evento com enquete, prazo | "Responda até 19/12 às 18h00" |
| Evento com enquete, sem resposta | "Falta responder a enquete" |
| Evento com enquete, respondida | "Enquete respondida" |
| Evento com enquete, prazo passou sem resposta | "Enquete encerrada" |
| Evento, antes do dia | "A presença abre no dia do evento." |
| Cadastro de evento, prazo em branco | "Informe a data e a hora do prazo da enquete." |
| Enquete fora do prazo | "Enquete encerrada." |
| Evento cancelado | "Cancelado" |
| Enquete, resposta enviada | "Resposta enviada. Você pode mudar até 19/12 às 18h00." |
| Nova reunião, ano encerrado | "Ano encerrado" |
| Evento repetido | "Já existe um evento desse tipo neste dia" |
| Cancelar evento, confirmação | "O cancelamento não pode ser desfeito. Cancelar o evento?" |
| Mudar data com presenças | "Este evento já tem presenças. Para mudar a data, cancele e cadastre de novo." |
| Resultado da enquete, todos responderam | "Todos responderam." |
| Número da tela inicial | "25 presenças e 2 cadastros para aprovar" |
| Aviso no celular | "25 presenças e 2 cadastros para aprovar" |
| Minhas presenças vazia | "Você ainda não tem presenças." |
| Aprovações vazia | "Nenhuma aprovação pendente." |

---

## PARTE 4 — DESENHO DAS TELAS PRINCIPAIS

São desenhos simples das telas principais, em texto e sem acabamento visual de
propósito: a ideia é validar a estrutura e o caminho, não a aparência final.

- Telas desenhadas: [1] Criar cadastro [2] Eventos para marcar presença [3] Minhas
  presenças [4] Aprovações pendentes [5] Link de acesso [6] Responder enquete
  [7] Resultado da enquete
- Desenhos em texto das 7 telas principais em `docs/member-login/wireframes.md`.
  São 7, e não 5, porque a enquete (H8) entrou com duas telas novas (decisão de
  03/12/2026).
- Sem versão navegável: decisão de 03/12/2026, porque o dono do produto também
  desenvolve e os desenhos em texto bastam.

---

## PARTE 5 — FORA DO ESCOPO

- Convite para o clube de uma cidade que ainda não usa o aplicativo — fica para o futuro.
- Código de confirmação enviado pelo WhatsApp.
- Aviso no celular ao associado quando a presença dele é aprovada, recusada ou cancelada,
  ou quando o evento com enquete é cancelado.
- O associado trocar o próprio número de WhatsApp ou a senha sem a diretoria.
- O associado criar evento.
- Um mesmo associado em mais de um clube.
- O associado alterar ou apagar presença já aprovada, mexer na presença de outro
  associado ou aprovar presenças.
- A resposta "Talvez" na enquete: ficam só "Vou" e "Não vou".

---

## PARTE 6 — AS PALAVRAS DO SEU NEGÓCIO

| Termo | O que significa |
|---|---|
| Diretoria | O presidente e o secretário do clube. Aprovam presenças e cadastros, cadastram eventos, abrem enquetes e geram o link de acesso. |
| Evento | O mesmo que reunião: reunião, campanha ou atividade que a diretoria cadastra; pode durar mais de um dia. |
| Presença | O registro de que o associado esteve num dia do evento; vale os pontos do evento. |
| Pendente | Presença marcada pelo associado que ainda espera a diretoria. Não conta pontos. |
| Aprovada | Presença conferida pela diretoria, ou lançada por ela. Conta no ranking. |
| Recusada | Presença que a diretoria viu que não aconteceu. Não conta pontos. |
| Cancelada | Presença de um evento que a diretoria cancelou. Não conta pontos. |
| Nova reunião | Atalho da diretoria no Ranking: abre o Cadastro de evento com a data de hoje. |
| Enquete | Pergunta que a diretoria liga ao evento, no cadastro, para saber antes quem vai ("Vou" ou "Não vou") e com quantas pessoas. Não conta presença. |
| Aprovações pendentes | Tela da diretoria com as presenças e os cadastros esperando decisão. |
| Minhas presenças | Tela do associado com todas as presenças dele e a situação de cada uma. |
| Link de acesso | Link que a diretoria gera para o associado criar a senha; vale uma vez e por 24 horas. |
| Associado | Membro de um clube, em um clube só. Pode ter sido cadastrado pela diretoria (só com o nome) ou ter feito o próprio cadastro. |
| Clube | O Lions Clube de uma cidade. Tem os associados, a diretoria, os eventos e o ranking dele. |
| Acesso | O WhatsApp e a senha com que a pessoa entra no aplicativo. Só quem cria o acesso informa o WhatsApp. |
| Pedido de cadastro | Cadastro feito pelo próprio associado. Fica "aguardando aprovação" até a diretoria decidir: "aprovado" ou "recusado". |
| Situação do link | "Ativo" (ainda pode ser usado), "usado", "vencido" (passaram 24 horas) ou "cancelado" pela diretoria. |
| Tipo de evento | Reunião ordinária, campanha e os outros tipos que o clube já usa. Define os pontos do evento. |
| Pontos | O valor do evento, vindo do tipo. Cada presença aprovada soma esses pontos no ranking. |
| Pessoas que leva junto | Quantas pessoas o associado leva ao evento além dele, na enquete. Número inteiro, 0 ou mais. |
| Prazo da enquete | Data e hora, definidas pela diretoria no cadastro do evento, até quando o associado pode responder a enquete (R58, R63). |
| Horário do clube | O horário da cidade do clube, usado em todos os prazos (R73). |

---

## PARTE 7 — PENDÊNCIAS

| # | Pendência | Responsável | Prazo |
|---|---|---|---|
| 1 | Tamanho mínimo da senha (e se precisa ter número ou letra) | Leandro | ✅ Respondida em 03/12/2026: pelo menos 8 caracteres, sem outra exigência |
| 2 | Ordem dos grupos em Aprovações pendentes: evento mais antigo ou mais recente primeiro? | Leandro | ✅ Respondida em 03/12/2026: do mais antigo para o mais recente |
| 3 | Enquete: existe um limite de pessoas que cada associado pode levar junto? | Leandro | ✅ Respondida em 03/12/2026: sem limite, 0 ou mais |
| 4 | Como a diretoria entra depois do login do associado? | Leandro | ✅ Respondida em 03/12/2026: com WhatsApp e senha (R72) |
| 5 | Em que horário viram os dias dos prazos? | Leandro | ✅ Respondida em 03/12/2026: no horário da cidade do clube (R73) |
| 6 | Nome repetido: maiúsculas, acentos e espaços contam? | Leandro | ✅ Respondida em 03/12/2026: não contam (R11) |
| 7 | WhatsApp de cadastro recusado ou aguardando continua em uso? | Leandro | ✅ Respondida em 03/12/2026: recusado libera, aguardando não (R12) |
| 8 | O link ainda vale no minuto exato das 24 horas? | Leandro | ✅ Respondida em 03/12/2026: não, vale até 1 minuto antes (R48) |
| 9 | Tirar acesso desfaz as presenças pendentes? | Leandro | ✅ Respondida em 03/12/2026: sim (R50) |
| 10 | Evento cancelado conta no aviso de evento repetido? | Leandro | ✅ Respondida em 03/12/2026: não (R56) |
| 11 | O cancelamento de evento pode ser desfeito? | Leandro | ✅ Respondida em 03/12/2026: não, com confirmação antes (R74) |
| 12 | Mudar a data de evento que já tem presenças? | Leandro | ✅ Respondida em 03/12/2026: não pode (R75) |
| 13 | De onde vêm o CEP e as listas de estados e cidades? | Leandro | ✅ Respondida em 03/12/2026: ViaCEP e IBGE (ADR-002) |
| 14 | Presença recusada de evento cancelado vira cancelada? | Leandro | ✅ Respondida em 03/12/2026: não, continua recusada (R57) |
| 15 | Quais cadastros contam no nome repetido? | Leandro | ✅ Respondida em 03/12/2026: ativos, os que saíram e pedidos aguardando (R11) |
| 16 | Prazo da enquete: fixo ou definido pela diretoria? | Leandro | ✅ Respondida em 03/12/2026: data e hora obrigatórias, definidas pela diretoria, um prazo só, sem limite; a diretoria marca depois do prazo; mudar a data pede prazo novo (R58, R59, R63, R64, R69) |
| 17 | Evento de vários dias com enquete cancelado aparece até quando? | Leandro | ✅ Respondida em 03/12/2026: até o primeiro dia (R53, R66) |
| 18 | Gerar link novo com outro ainda ativo? | Leandro | ✅ Esclarecimento 2026-12-11, P1: o anterior é cancelado (R47) |
| 19 | Trocar senha ou número pelo link encerra a entrada em outros aparelhos? | Leandro | ✅ Esclarecimento 2026-12-11, P2: sim, só fica o aparelho em que salvou (R16) |
| 20 | Por quanto tempo a pessoa continua conectada? | Leandro | ✅ Esclarecimento 2026-12-11, P3: até tocar em Sair; não vence sozinha (R93) |
| 21 | Senha errada várias vezes seguidas? | Leandro | ✅ Esclarecimento 2026-12-11, P4: no 5º erro seguido, trava o WhatsApp por 15 minutos (R92) |
| 22 | Quantos dígitos tem o WhatsApp com DDD? | Leandro | ✅ Esclarecimento 2026-12-11, P5: só 11 (DDD + 9 dígitos de celular) (R04, R10) |
| 23 | Com a diretoria entrando em Aprovações, onde ficam o número de pendências e as frases do R83? | Leandro | ✅ Esclarecimento 2026-12-11, P6: no topo de Aprovações pendentes, com selo do total na aba (R38, R83, R105) |
| 24 | Quem é da diretoria e salva pelo link de acesso vai para onde? | Leandro | ✅ Esclarecimento 2026-12-11, P7: Aprovações pendentes (R72) |
| 25 | Voltar do Android numa aba da diretoria? | Leandro | ✅ Esclarecimento 2026-12-11, P8: vai para o Ranking (R105) |

---

## PARTE 8 — APROVAÇÃO

O dono do produto também é quem desenvolve, então não há termo assinado nem contrato:
basta registrar a versão e a data da aprovação.

| Campo | Conteúdo |
|---|---|
| Versão aprovada | 1.9 |
| Data da aprovação | 13/12/2026 |
| Aprovado por | Leandro |

Histórico de versões:

- 1.0 (03/12/2026) — primeira versão aprovada.
- 1.1 (03/12/2026) — respostas das pendências 4 a 13: login da diretoria por WhatsApp
  (R72), horário do clube nos prazos (R73), cancelamento sem volta (R74), data travada com
  presenças (R75), ajustes em R11, R12, R39, R48, R50 e R56, glossário completo e ADR-002.
- 1.2 (03/12/2026) — respostas das pendências 14 a 17, levantadas ao escrever a spec:
  prazo da enquete com data e hora definidas pela diretoria (R58, R59, R63, R64, R69,
  R73), nome repetido (R11), presença recusada em evento cancelado (R57) e evento
  cancelado de vários dias (R53, R66).
- 1.3 (04/12/2026) — gamificação: Cartão Você no ranking com quanto falta para subir,
  aviso sobre quem está abaixo, primeiro lugar e empate (R76 a R79), comemoração da
  presença aprovada (R80), sequência de reuniões (R81, R82) e incentivo à diretoria (R83 a
  R87), com ajuste no R41.
- 1.4 (04/12/2026) — efeitos na tela da gamificação, com componentes do tekton_core e a
  skill flutter-ui-design (R76 a R86).
- 1.5 (05/12/2026) — o associado entra direto em Eventos para marcar presença (R01) e
  navega por uma barra embaixo com Ranking, Presença (Marcar e Minhas), Extrato e Perfil
  (R88); o Perfil reúne Meu acesso, sair e a versão do aplicativo (R89). O extrato deixa
  de ser a tela inicial dele.
- 1.6 (05/12/2026) — cartão do evento mais enxuto para o público de 50 anos ou mais: faixa
  da enquete com a situação "Falta responder", "Respondida" ou "Encerrada" no lugar do
  botão "Responder" (R90, ajuste no R52), dia da semana na data, botão "Marcar presença"
  na largura do cartão e frase quando a presença ainda não abriu (R91).
- 1.7 (11/12/2026) — esclarecimentos do acesso (pendências 18 a 22): link novo cancela o
  anterior (R47), troca pelo link encerra os outros aparelhos (R16), entrada sem
  vencimento (R93), trava de 15 minutos no 5º erro seguido de senha (R92) e WhatsApp com
  11 dígitos (R04, R10).
- 1.8 (11/12/2026) — barra da diretoria com Aprovações, Eventos, Associados, Ranking e
  Perfil (R105, R106), sem menu lateral; a diretoria entra em Aprovações pendentes (R01,
  R72), com o número de pendências no topo e selo na aba (R38, R83); "participação" vira
  "evento" nos textos de tela (pendências 23 a 25); "Nova reunião" abre o Cadastro de
  evento com a data de hoje, no lugar de cadastrar direto pelo tipo (R60), e fica
  desligado em ano encerrado (R107).
- 1.9 (13/12/2026) — com "reduzir movimento", a comemoração mostra "+X pontos" direto, sem
  a contagem curta de 150 ms (R80), como no quanto falta para subir (R77).

---

## Checklist antes da primeira linha de código

- [x] Caminho entre as telas escrito
- [x] Regras escritas tela a tela, cada uma com pelo menos um exemplo
- [x] Cada exemplo de erro do caderno virou uma regra "Se ..., então ..."
- [x] Campos e conteúdo listados
- [x] Pendências da Parte 7 respondidas
- [x] Desenhos das 7 telas principais (Parte 4)
- [x] Decisões com alternativa real registradas em `docs/adr/` (ADR-001 e ADR-002)
- [x] Aprovação registrada (Parte 8)
