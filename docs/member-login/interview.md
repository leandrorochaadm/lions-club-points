# Entrevista — Lions Pontos: login do associado

_Levantado em 02/12/2026 · Última atualização em 03/12/2026_
_Entrevistado: Leandro, solicitante e desenvolvedor, respondendo pelo clube_
_Complementa `docs/requirements-lions-ji-parana.md`: traz para agora o item 1 de "Futuro" (login individual do associado)._

## Preparação (uso interno)

- **Objetivo de negócio em uma frase**: o associado lança a própria participação, para a
  diretoria deixar de lançar tudo sozinha e nenhuma participação ficar esquecida — a
  diretoria só confere e aprova.
- **Quem decide** (aprova escopo e responde às perguntas em aberto): Leandro, dono do produto.
- **Quem conhece a operação** (dá os exemplos): Leandro.
- **Histórias candidatas** (rascunho para corrigir, mostrado só depois das 5 perguntas):
  1. Como associado, quero entrar no aplicativo com meu próprio acesso, para lançar e
     acompanhar as minhas participações.
  2. Como associado, quero lançar uma participação minha, para não depender de a diretoria
     lembrar de mim.
  3. Como associado, quero ver só as minhas participações e a situação de cada uma, para
     saber o que já conta no ranking.
  4. Como membro da diretoria do clube, quero ver as participações pendentes do meu clube e
     aprovar, para só contar no ranking o que de fato aconteceu.
  5. Como membro da diretoria do clube, quero recusar uma participação lançada errado, para ela
     não contar pontos.
- **Conflito a levar para a entrevista**: hoje o ranking e o extrato de cada associado ficam
  abertos a quem tem o link do clube; o pedido diz que o associado vê "somente as
  participações dele".

## Quem usa

| Quem | O que faz | Decide/aprova algo? |
|------|-----------|---------------------|
| Associado (todos os do clube) | Entra no aplicativo e lança a própria participação | Não |
| Diretoria do clube (presidente e secretário) | Confere e aprova as participações lançadas pelos associados do clube dela; pergunta antes do evento quem vai (H8) | Sim — aprova a participação |

## Problema e objetivos

Hoje só a diretoria lança as participações, e a diretoria esquece de
lançar algumas. A participação esquecida não entra no ranking e o associado perde os
pontos dela.

**Vamos saber que funcionou quando:** nenhuma participação ficar sem lançar no ranking.

## Não faz parte (por enquanto)

_Confirmado no fechamento, em 03/12/2026._

- Convite para o clube de uma cidade que ainda não usa o aplicativo (H1, R4) — `Futuro`.
- Código de confirmação enviado pelo WhatsApp (H1, decisão de R14 a R16).
- Aviso no celular ao associado quando a presença dele é aprovada ou recusada (H3, R5).
- O associado trocar o próprio número de WhatsApp ou a senha sem a diretoria (H1, R13 e
  R19).
- O associado criar evento (H2, R1).
- Um mesmo associado em mais de um clube (H1, R3).

O associado **não** pode:

- alterar nem apagar uma participação dele que já foi aprovada;
- lançar, alterar ou apagar participação de outro associado;
- aprovar participação de ninguém.

Enquanto a participação está pendente, ele pode desfazê-la (H2, R5).

## Quando dá errado (panorama)

- [x] O associado lança uma participação em que não esteve (diz no aplicativo que
      participou, mas não participou de verdade) → H4 (conferência) e H5 (recusa)
- [x] O associado lança a mesma participação duas vezes → H2/H6 (uma presença por evento)
- [x] A diretoria marca a presença do associado na lista da reunião, o associado também
      lança, e a participação conta em dobro → H6
- [x] A diretoria esquece de cadastrar o evento, e o associado não tem onde marcar → H7
- [x] Duas pessoas da diretoria cadastram o mesmo evento → H7
- [x] A reunião é cancelada depois de os associados marcarem presença → H7

## Como funciona hoje

1. O clube realiza a reunião ou o evento.
2. A diretoria marca no aplicativo a presença de quem participou.
3. Às vezes ela esquece de marcar alguém.
4. O associado olha o ranking e percebe que a participação não está lá.
5. Ele reclama com a diretoria.
6. A diretoria confere na ata e nas fotos do evento.
7. Confirmado, a diretoria lança a participação, e ela entra no ranking.

```mermaid
flowchart TD
    A[Clube realiza reunião ou evento] --> B[Diretoria marca a presença no aplicativo]
    B --> C{Marcou todo mundo?}
    C -- sim --> D[Participação entra no ranking]
    C -- não --> E{Associado percebe no ranking?}
    E -- não --> F[Participação fica perdida]
    E -- sim --> G[Associado reclama com a diretoria]
    G --> H[Diretoria confere na ata e nas fotos do evento]
    H --> I{Esteve mesmo?}
    I -- sim --> J[Diretoria lança a participação]
    J --> D
    I -- não --> K[Participação não é lançada]
```

**O que dói:** a correção depende de o associado perceber e reclamar; quando ninguém
percebe, a participação se perde. E a diretoria faz o trabalho duas vezes: esquece,
depois confere e lança.

_Fluxo confirmado pelo entrevistado em 02/12/2026._ Com a mudança, **cada associado passa a
ser responsável por verificar se as próprias participações estão lançadas.**

## Mapa de exemplos

Histórias confirmadas pelo entrevistado em 02/12/2026 (as 5 candidatas, mais a H6). A H7
e a H8 entraram em 03/12/2026.

### 🟨 H1 — Como associado, quero entrar no aplicativo com meu próprio acesso, para lançar e acompanhar as minhas participações

Prioridade: Essencial (1ª entrega, tudo junto)
Estado: pronta (paráfrase confirmada em 03/12/2026)

**Cadastro de quem é novo no aplicativo**

- 🟦 R1 — Na primeira vez, o associado se cadastra sozinho, pela própria tela de entrada
  do aplicativo.
  - 🟩 João Silva abre o aplicativo pela primeira vez e escolhe criar o cadastro.
- 🟦 R2 — Para achar o clube, o associado informa o CEP, e o aplicativo descobre o estado
  e a cidade. Qualquer CEP da cidade serve (o da casa, o do clube ou outro): o CEP só
  indica a cidade. O CEP não é obrigatório: quem não sabe escolhe o estado e a cidade
  numa lista.
  - 🟩 O João informa o CEP; o aplicativo preenche "Rondônia" e "Ji-Paraná".
  - 🟩 O João informa o CEP da casa dele, e o Pedro, o CEP do clube; os dois ficam em
    Ji-Paraná, e os dois veem a mesma lista de clubes de Ji-Paraná.
  - 🟩 O João não sabe o CEP; escolhe "Rondônia" e depois "Ji-Paraná" nas listas.
  - 🟩 O João digita o CEP com um número trocado; o aplicativo avisa "CEP não encontrado",
    e ele escolhe "Rondônia" e "Ji-Paraná" nas listas.
- 🟦 R3 — Com o estado e a cidade escolhidos, aparecem todos os clubes daquela cidade, em
  ordem alfabética, e o associado escolhe um só.
  - 🟩 O João vê os clubes de Ji-Paraná em ordem alfabética e escolhe o Lions Clube de
    Ji-Paraná.
- 🟦 R4 — Se a cidade escolhida não tiver nenhum clube no aplicativo, o aplicativo avisa
  que ainda não há clube dessa cidade.
  - 🟩 A Ana escolhe "Rondônia" e "Presidente Médici"; nenhum clube de lá usa o aplicativo,
    e ela vê o aviso.
  - _Futuro (decisão de 03/12/2026): junto com o aviso, um link para o associado mandar à
    diretoria do clube da cidade dele, para conhecer o aplicativo. Não resolve a participação esquecida, que é a dor de hoje._
- 🟦 R5 — O associado informa nome e sobrenome, número de WhatsApp, senha e a senha de
  novo, para confirmar.
  - 🟩 O João informa "João Silva", o WhatsApp dele, a senha e repete a senha.
- 🟦 R6 — Um clube não pode ter duas pessoas com o mesmo nome e sobrenome. Se o nome já
  existir no clube, o aplicativo avisa que já existe um associado com esse nome, pede
  outro sobrenome e orienta a falar com a diretoria, porque o cadastro pode já ter sido
  feito por ele.
  - 🟩 Já existe "Maria Souza" no clube; outra Maria se cadastra como "Maria Souza", e o
    aplicativo pede outro sobrenome, por exemplo "Maria Souza Lima".
  - 🟩 O João Silva, já cadastrado pela diretoria e com 120 pontos, tenta se cadastrar
    como "João Silva"; o aplicativo avisa que esse nome já existe no clube e pede que ele
    fale com a diretoria.

**Aprovação do cadastro**

- 🟦 R7 — O associado só entra no aplicativo depois que a diretoria do
  clube escolhido aprova o cadastro. Enquanto isso, quem tenta entrar vê um aviso de que
  o cadastro ainda aguarda a aprovação da diretoria.
  - 🟩 O João termina o cadastro no Lions Clube de Ji-Paraná; a diretoria aprova, e só
    então o João consegue entrar e marcar presença.
  - 🟩 O João termina o cadastro à noite e tenta entrar na manhã seguinte, antes da
    aprovação; o aplicativo avisa que o cadastro ainda aguarda a aprovação da diretoria.
- 🟦 R8 — A diretoria fica sabendo dos pedidos de cadastro do mesmo jeito
  que das presenças (H4, R3 a R5): os pedidos entram na tela "Aprovações pendentes", no
  mesmo número e no mesmo aviso agrupado. O número e o aviso separam presenças de
  cadastros.
  - 🟩 Na mesma noite, chegam 2 pedidos de cadastro e 25 presenças; uma hora depois do
    último, a diretoria recebe um aviso só: "25 presenças e 2 cadastros para aprovar".
- 🟦 R9 — No pedido, a diretoria vê o WhatsApp informado, para falar com a pessoa antes
  de decidir.
  - 🟩 Chega o pedido de "Carlos Pereira", que ninguém no clube conhece; a diretoria fala
    com ele pelo WhatsApp do pedido.
- 🟦 R10 — A diretoria pode recusar o pedido de cadastro. Quem foi
  recusado e tenta entrar vê um aviso de que o cadastro foi recusado e de que deve falar
  com a diretoria.
  - 🟩 O Carlos escolheu o Lions Clube de Ji-Paraná por engano; a diretoria recusa.
  - 🟩 O Carlos só estava curioso; a diretoria o convida para conhecer o clube (fora do
    aplicativo) e recusa o pedido, para não ficar fila de espera.
  - 🟩 Depois da recusa, o Carlos tenta entrar com o WhatsApp e a senha; o aplicativo avisa
    que o cadastro foi recusado e pede que ele fale com a diretoria.
- 🟦 R11 — Quem foi recusado pode pedir o cadastro de novo, em outro clube ou no mesmo.
  - 🟩 O Carlos, recusado por engano de clube, faz o cadastro no clube certo.
  - 🟩 Três meses depois, o Carlos vira associado do Lions Clube de Ji-Paraná, faz o
    cadastro de novo nesse clube, e a diretoria aprova.

**Associado que a diretoria já tinha cadastrado, e senha esquecida**

- 🟦 R12 — Para o associado que a diretoria já tinha cadastrado, a diretoria gera no
  aplicativo um link de acesso e envia para ele. Ao abrir o link, o associado cria uma
  senha e informa o WhatsApp; ao salvar, já entra ligado ao clube e ao cadastro que já
  existia, com os pontos dele, sem precisar de nova aprovação.
  - 🟩 A diretoria gera o link do João Silva e envia para ele; o João abre, cria a senha,
    informa o WhatsApp e salva; ao entrar, vê os 120 pontos dele.
- 🟦 R13 — Se o associado esquecer a senha, fala com a diretoria, que envia um novo link
  para ele criar outra senha.
  - 🟩 Um mês depois, o João não lembra a senha; liga para a diretoria, que gera um novo
    link; o João abre, cria outra senha e entra.
- 🟦 R14 — O link de acesso só pode ser usado uma vez e vale por 24 horas. Depois de usado
  ou vencido, para de funcionar, e a diretoria gera outro.
  - 🟩 A diretoria gera o link do João às 10h de 03/12; o João abre às 15h e cria a senha;
    se abrir o mesmo link de novo, ele já não funciona.
  - 🟩 O João só abre o link às 11h de 04/12 (25 horas depois); o link já venceu, e ele
    pede outro à diretoria.
- 🟦 R15 — A diretoria pode cancelar um link que ainda não foi usado.
  - 🟩 A diretoria manda o link do João por engano no grupo do clube; percebe na hora,
    cancela o link e manda outro só para o João.
- 🟦 R16 — A diretoria vê quem usou cada link: o dia e o WhatsApp informado. Se não foi o
  associado, a diretoria tira o acesso dessa pessoa e manda um link novo ao associado.
  - 🟩 O link do João foi usado às 9h de 03/12 com um WhatsApp que não é o dele; a
    diretoria tira esse acesso e manda um link novo ao João, que cria a própria senha.

_Decisão de 03/12/2026: código pelo WhatsApp foi descartado por custo mensal e trabalho de
montar; ficaram os três cuidados de R14 a R16._

**Entrar no dia a dia**

- 🟦 R17 — Depois do primeiro acesso, o associado entra com o número do WhatsApp e a senha.
  - 🟩 No dia seguinte, o João abre o aplicativo, digita o WhatsApp dele e a senha, e entra.
- 🟦 R18 — Cada WhatsApp só pode estar em um cadastro. Se o número já estiver em uso, o
  aplicativo avisa e orienta a usar outro número ou falar com a diretoria.
  - 🟩 A Maria, esposa do João, tenta se cadastrar com o mesmo WhatsApp dele; o aplicativo
    avisa que esse número já está em uso, e ela se cadastra com o número do filho.
- 🟦 R19 — Quem troca de número de WhatsApp fala com a diretoria, que manda um link novo
  (como na senha esquecida, R13); ao abrir, o associado informa o número novo e a senha.
  - 🟩 O João troca de número; pede o link à diretoria, abre, informa o número novo e
    uma senha, e passa a entrar com o número novo.
- 🟦 R20 — O WhatsApp do associado só aparece para ele mesmo e para a diretoria do clube
  dele. Nunca aparece no ranking nem no extrato aberto.
  - 🟩 A Maria, associada do mesmo clube, abre o ranking e o extrato do João e não vê o
    WhatsApp dele; a diretoria vê.
- 🟦 R21 — O associado pode apagar o próprio acesso no aplicativo, com confirmação. O
  WhatsApp e a senha são apagados, e ele não entra mais. O nome e as presenças aprovadas
  continuam no ranking do clube, como antes do login existir; as pendentes são desfeitas.
  - 🟩 O João toca em "Apagar meu acesso" e confirma; o WhatsApp dele some do aplicativo,
    e os 120 pontos dele continuam no ranking.
  - 🟩 Meses depois, o João quer voltar; como o nome dele já existe no clube, pede à
    diretoria um link (R12) e cria o acesso de novo.

### 🟨 H2 — Como associado, quero lançar uma participação minha, para não depender de a diretoria lembrar de mim

Prioridade: Essencial (1ª entrega, tudo junto)
Estado: pronta (paráfrase confirmada em 02/12/2026)

- 🟦 R1 — Só a diretoria cadastra o evento e o
  disponibiliza para os associados. O associado não cria evento nem edita nada dele:
  escolhe um evento já cadastrado e marca **só a própria presença**.
  - 🟩 A diretoria cadastra "Reunião de 5 de agosto" e a disponibiliza; João Silva abre
    o aplicativo, escolhe essa reunião e marca a presença dele, que fica pendente.
- 🟦 R2 — Todo evento cadastrado já fica aberto para os associados marcarem presença; a
  diretoria não precisa liberar.
  - 🟩 A diretoria cadastra "Reunião de 5 de agosto", e ela já aparece para o João
    marcar presença.
- 🟦 R3 — O associado só consegue marcar presença a partir do dia do evento.
  - 🟩 Em 02/12 a diretoria cadastra a "Campanha do agasalho" de 20/12; o João só
    consegue marcar presença nela a partir de 20/12.
- 🟦 R4 — O associado pode marcar presença até 30 dias depois do evento. Passado esse
  prazo, o evento deixa de aparecer para ele, e só a diretoria pode
  lançar a presença dele.
  - 🟩 Reunião em 05/08; o João lembra em 20/10 (76 dias depois) e não consegue mais
    marcar presença.
  - 🟩 Reunião em 05/08: o último dia para marcar é 04/09 (30 dias depois do evento);
    em 05/09 já não dá mais.
  - 🟩 Em 20/10 o João avisa a diretoria que esteve na reunião de 05/08; o João já não
    vê mais esse evento, e a diretoria lança a presença dele.
- 🟦 R5 — O associado pode desfazer a própria presença enquanto ela estiver pendente.
  Depois de aprovada pela diretoria, não pode mais.
  - 🟩 O João marca por engano a reunião de 12/08, em que não esteve; a presença ainda
    está pendente, e ele mesmo desfaz.
  - 🟩 Se a diretoria já aprovou a presença do João em 12/08, o João não consegue mais
    desfazer.
  - 🟩 O João desfaz a presença de 12/08 e, no dia seguinte, lembra que esteve lá; como
    ainda está dentro dos 30 dias, marca de novo, e ela volta a ficar pendente.

- 🟦 R6 — Um evento pode durar mais de um dia. O associado marca uma presença para cada
  dia em que esteve, e cada dia conta os pontos do evento. Cada dia só abre para marcar
  na própria data, e todos os dias do evento fecham juntos, 30 dias depois do último dia.
  - 🟩 Campanha de 20 a 22/12; o João foi nos três dias e marca três presenças, uma por
    dia, e cada uma soma os pontos da campanha.
  - 🟩 Em 20/12 o João só consegue marcar o dia 20; o dia 21 abre em 21/12.
  - 🟩 O último dia para marcar qualquer dia da campanha é 21/01 (30 dias depois de 22/12);
    em 22/01 a campanha já não aparece para o João.

_Decisão de 02/12/2026: antes se pensou em o associado informar tipo, nome e data, e
juntar lançamentos do mesmo tipo e data numa reunião só. Foi descartado por ser
complexo demais._

### 🟨 H3 — Como associado, quero ver só as minhas participações e a situação de cada uma, para conferir o que já conta no ranking

Prioridade: Essencial (1ª entrega, tudo junto)
Estado: pronta (paráfrase confirmada em 03/12/2026)

- 🟦 R1 — O associado vê a situação das próprias presenças em dois lugares: na tela "Minhas
  presenças" e em cada evento da lista de eventos para marcar presença.
  - 🟩 O João quer saber se a presença da reunião de 05/08 foi aprovada; vê "aprovada"
    tanto em "Minhas presenças" quanto no próprio evento.
- 🟦 R2 — "Minhas presenças" mostra todas as presenças do associado, as que ele marcou e as
  que a diretoria lançou, de todos os anos, da mais recente para a mais
  antiga, 20 por vez.
  - 🟩 O João tem 45 presenças; a tela mostra as 20 mais recentes, e ele pede as próximas
    20, e depois as últimas 5.
  - 🟩 A presença que a diretoria lançou para o João em 20/10 aparece na lista dele, como
    "aprovada".
- 🟦 R3 — A tela tem um filtro pela situação: Todas, Pendentes, Aprovadas, Recusadas e
  Canceladas (H7, R6).
  - 🟩 O João escolhe "Pendentes" e vê só as 2 presenças que esperam aprovação.
- 🟦 R4 — Cada presença mostra o nome do evento, a data, a situação e os pontos. Na
  pendente, na recusada e na cancelada, os pontos aparecem em cinza, porque ainda não
  contam ou não contam mais.
  - 🟩 "Reunião de 5 de agosto — 05/08 — aprovada — 10 pontos".
  - 🟩 "Campanha de 9 de agosto — 09/08 — recusada — 10 pontos" (em cinza).
- 🟦 R5 — O associado não recebe aviso no celular quando a presença é aprovada ou
  recusada: fica sabendo ao abrir o aplicativo.
  - 🟩 A diretoria recusa a presença do João em 05/08; o João só descobre ao abrir
    "Minhas presenças" e ver "recusada".
- 🟦 R6 — O associado desfaz uma presença pendente (H2, R5) pela própria "Minhas
  presenças".
  - 🟩 O João abre "Minhas presenças", filtra "Pendentes" e desfaz a presença de 12/08.
- 🟦 R7 — Depois dos 30 dias o evento sai da lista para marcar presença (H2, R4); a partir
  daí, a situação da presença só aparece em "Minhas presenças".
  - 🟩 Em 20/10 o João não vê mais a reunião de 05/08 na lista de eventos, mas vê
    "Reunião de 5 de agosto — aprovada" em "Minhas presenças".

_Decisão de 03/12/2026: o ranking e os extratos continuam abertos pelo link do clube; só o
próprio associado vê as presenças pendentes, recusadas e canceladas._

### 🟨 H4 — Como membro da diretoria do clube, quero ver as participações pendentes do meu clube e aprovar, para só contar no ranking o que conferi na ata e nas fotos

Prioridade: Essencial (1ª entrega, tudo junto)
Estado: pronta (paráfrase confirmada em 02/12/2026)

- 🟦 R1 — A diretoria aprova várias presenças pendentes de uma vez, com
  o menor esforço possível.
  - 🟩 25 associados marcaram presença na reunião de 05/08; a diretoria aprova as 25 de
    uma vez, em vez de uma por uma.
- 🟦 R2 — As presenças pendentes aparecem numa lista única, separadas por evento.
  - 🟩 Há 25 pendentes da reunião de 05/08 e 8 da campanha de 09/08; a diretoria vê as
    33 numa lista só, em dois grupos: "Reunião de 5 de agosto (25)" e "Campanha de 9 de
    agosto (8)".
- 🟦 R3 — Há uma tela "Aprovações pendentes". A diretoria fica sabendo que
  há presenças esperando de dois jeitos: um número no aplicativo, visível ao abrir, e um
  aviso no celular.
  - 🟩 A diretoria abre o aplicativo e vê "33 para aprovar"; toca e cai na tela
    "Aprovações pendentes".
- 🟦 R4 — O aviso no celular não sai a cada presença: é um aviso só, agrupando o número
  de aprovações pendentes.
  - 🟩 Na noite da reunião, 25 associados marcam presença; a diretoria recebe um aviso
    "25 presenças para aprovar", e não 25 avisos.
- 🟦 R5 — O aviso agrupado sai 1 hora depois da última presença marcada. Se ainda houver
  pendências, sai de novo todos os dias às 9h (horário de Brasília), até não restar nenhuma.
  - 🟩 A última presença da reunião é marcada às 21h30; às 22h30 a diretoria recebe
    "25 presenças para aprovar". Ela aprova 20 e deixa 5; no dia seguinte, às 9h, recebe
    "5 presenças para aprovar", e o aviso se repete a cada dia às 9h até ela resolver as 5.
  - 🟩 Se ela aprova as 25 antes da manhã seguinte, não recebe aviso de manhã.
- 🟦 R6 — No iPhone, o aviso no celular só chega com o aplicativo na tela inicial. Ao
  entrar pela primeira vez no iPhone, a diretoria vê um passo a passo
  curto para colocar o aplicativo na tela inicial. O número no aplicativo funciona sempre.
  - 🟩 Alguém da diretoria entra pela primeira vez pelo iPhone, vê o passo a passo, coloca o
    aplicativo na tela inicial e passa a receber "25 presenças para aprovar".

### 🟨 H5 — Como membro da diretoria do clube, quero recusar uma participação que não aconteceu, para ela não contar pontos

Prioridade: Essencial (1ª entrega, tudo junto)
Estado: pronta (paráfrase confirmada em 02/12/2026)

- 🟦 R1 — A presença recusada não conta pontos e continua aparecendo para o associado,
  marcada como "recusada".
  - 🟩 O João marcou presença na reunião de 05/08; a diretoria confere a ata e as fotos,
    vê que ele não esteve e recusa; o João passa a ver essa presença como "recusada", e
    ela não soma pontos.
- 🟦 R2 — Se a recusa foi um engano, a diretoria muda a presença
  recusada para aprovada.
  - 🟩 O João mostra à diretoria que aparece na foto do evento de 05/08; a diretoria
    muda a presença de "recusada" para "aprovada", e ela passa a contar no ranking.
- 🟦 R3 — Com a presença recusada, o associado não consegue marcar presença de novo naquele
  evento, mesmo dentro dos 30 dias: o caminho é falar com a diretoria.
  - 🟩 Presença do João em 05/08 recusada em 10/08; em 12/08 ele tenta marcar de novo e não
    consegue; fala com a diretoria.

### 🟨 H6 — Como membro da diretoria do clube, quero continuar lançando as participações de todos os associados, sem que nenhuma conte em dobro, para o ranking ficar certo mesmo quando o associado já lançou

Prioridade: Essencial (1ª entrega, tudo junto)
Estado: pronta (paráfrase confirmada em 03/12/2026)

- 🟦 R1 — A diretoria continua lançando participações de todos os
  associados do clube, e o que ela lança conta direto no ranking, sem
  passar por aprovação.
  - 🟩 Em 20/10 a diretoria lança a presença do João na reunião de 05/08; ela já entra no
    ranking, sem ficar pendente.
- 🟦 R2 — A mesma participação não pode ficar lançada duas vezes: se o associado já
  lançou, a diretoria não consegue lançar de novo, e vice-versa.
  Como todos marcam presença no mesmo evento cadastrado, cada associado tem no máximo
  uma presença por dia do evento (H2, R6).
  - 🟩 O João marcou presença na reunião de 05/08 e ela está pendente; a diretoria abre
    a lista de presença desse evento e não consegue lançar outra presença para o João.
  - 🟩 A diretoria já lançou a presença do João na reunião de 05/08; o João abre o
    aplicativo e não consegue marcar presença nesse evento de novo.
  - 🟩 Na campanha de 20 a 22/12, a diretoria lançou o João no dia 20; o João ainda pode
    marcar os dias 21 e 22, mas não o 20.
- 🟦 R3 — Na lista de presença do evento, a presença que o associado marcou e ainda está
  pendente aparece como "pendente", e a diretoria pode aprovar ou
  recusar ali mesmo, sem ir à tela "Aprovações pendentes".
  - 🟩 A diretoria abre a lista da reunião de 05/08 e vê "João Silva — pendente"; aprova
    ali, e a presença passa a contar no ranking.

### 🟨 H7 — Como membro da diretoria do clube, quero cadastrar o evento no fim dele, para cada associado marcar a própria presença

Prioridade: Essencial (1ª entrega, tudo junto)
Estado: pronta (paráfrase confirmada em 03/12/2026)

- 🟦 R1 — No fim do evento, a diretoria só cadastra o evento. Quem
  marca a presença é cada associado.
  - 🟩 Hoje: a reunião termina, a diretoria toca em "nova reunião" e marca as presenças.
    Com a mudança: ela toca em "nova reunião", cadastra, e os associados marcam a própria
    presença naquela noite.
- 🟦 R2 — O atalho "nova reunião" pede o tipo, cadastra o evento com a data de hoje e
  mostra "Reunião de hoje cadastrada". A diretoria continua na tela em que estava, sem
  ir para a lista de presença.
  - 🟩 A diretoria toca em "nova reunião", escolhe "Reunião ordinária", vê "Reunião de
    hoje cadastrada" e continua na tela inicial.
- 🟦 R3 — O associado que não entra no aplicativo (sem celular, sem acesso criado ou com
  o cadastro esperando aprovação) tem a presença lançada depois pela diretoria, como
  hoje (H6, R1).
  - 🟩 O Antônio não tem celular; a diretoria abre a lista de presença da reunião de
    05/08 no dia seguinte e lança a presença dele.
- 🟦 R4 — Se a diretoria esquecer de cadastrar o evento, o associado não encontra onde
  marcar e avisa a diretoria, fora do aplicativo. A diretoria cadastra, e o associado
  marca a presença, dentro dos 30 dias (H2, R4).
  - 🟩 O João abre o aplicativo na noite de 05/08 e não encontra a reunião; manda
    mensagem à diretoria, que cadastra a reunião de 05/08, e o João marca a presença.
- 🟦 R5 — Se já existir outro evento do mesmo tipo no mesmo dia, o aplicativo avisa "Já
  existe um evento desse tipo neste dia" e só salva se a diretoria
  confirmar. Vale no atalho "nova reunião", no cadastro completo do evento e ao alterar a
  data ou o tipo de um evento já cadastrado.
  - 🟩 Alguém da diretoria cadastra a "Reunião ordinária" de 05/08 às 21h; às 21h05 outra
    pessoa da diretoria toca em "nova reunião" e escolhe "Reunião ordinária"; o aplicativo
    avisa "Já existe um evento desse tipo neste dia", e ela desiste.
  - 🟩 Caso possível, ainda sem exemplo real: o clube faz duas reuniões do mesmo tipo no
    mesmo dia; a diretoria vê o aviso, confirma, e a segunda reunião é cadastrada.
  - 🟩 A diretoria cadastra a "Campanha" de 20 a 22/12, mas já existe uma "Campanha" em
    21/12; o aplicativo avisa, porque um dos dias já tem evento do mesmo tipo.
  - 🟩 Ao alterar um evento já cadastrado: a diretoria muda a data da "Reunião ordinária"
    de 04/08 para 05/08, e já existe outra "Reunião ordinária" em 05/08; o aplicativo
    mostra o mesmo aviso e só salva se ela confirmar.
- 🟦 R6 — Se o evento for cancelado (reunião, campanha ou outro), ele sai da lista de
  eventos para marcar presença e das "Aprovações pendentes". Todas as presenças dele,
  pendentes ou aprovadas, passam a aparecer como "cancelada" e não contam pontos.
  - 🟩 A reunião de 12/08 tem 20 presenças aprovadas e 5 pendentes; a diretoria cancela;
    as 25 aparecem como "cancelada" em "Minhas presenças" de cada associado, com os
    pontos em cinza, e as 5 pendentes saem das "Aprovações pendentes".
  - 🟩 O João filtra "Canceladas" em "Minhas presenças" e vê a reunião de 12/08.

_Decisão de 03/12/2026: o cadastro completo do evento continua com tipo, nome, pontos (vindos
do tipo), causa global e "O que aconteceu?"; a data vira data de início e data de fim. Sem
horário._

### 🟨 H8 — Como membro da diretoria do clube, quero perguntar antes do evento quem vai e com quantas pessoas, para encomendar a quantidade certa e já deixar o evento cadastrado antes de lançar as presenças

Prioridade: Essencial (1ª entrega, tudo junto)
Estado: pronta (paráfrase confirmada em 03/12/2026)

_Por quê: hoje a diretoria faz a enquete no grupo do WhatsApp. No aplicativo, além de contar
quem vai, a enquete faz a diretoria cadastrar o evento antes de ele acontecer, e assim ela não
esquece de cadastrar (H7, R4)._

- 🟦 R1 — No cadastro do evento, a diretoria escolhe se ele tem enquete. Com enquete, ela
  manda o link aos associados. Evento sem essa escolha não tem enquete.
  - 🟩 Jantar de confraternização: a diretoria precisa saber quantos pratos encomendar,
    cadastra o jantar com enquete e manda o link.
  - 🟩 A reunião ordinária é cadastrada sem enquete, e ninguém recebe pergunta.
- 🟦 R2 — As respostas são "Vou" e "Não vou". Quem vai informa quantas pessoas leva junto.
  - 🟩 O João responde "Vou" e diz que leva 2 pessoas: na soma, são 3 pratos.
- 🟦 R3 — Só responde quem entra no aplicativo com WhatsApp e senha. A diretoria pode
  responder no lugar de qualquer associado: de quem não tem acesso e de quem avisou a ela
  fora do aplicativo.
  - 🟩 O Antônio não tem celular e vai ao jantar; a diretoria responde "Vou" por ele.
  - 🟩 A diretoria liga para o Carlos, que diz que não vai; ela marca "Não vou" para ele.
- 🟦 R4 — Quem é da diretoria também responde por si, com quantas pessoas leva, e a
  resposta entra na soma, mesmo sem marcar presença como associado.
  - 🟩 O presidente responde "Vou" e leva 1 pessoa: entram 2 pratos na soma.
- 🟦 R5 — Dá para responder e mudar a resposta até 1 dia antes do evento. A tela da enquete
  mostra esse prazo em destaque.
  - 🟩 O João responde "Vou, levo 2" na segunda e, na quinta, muda para "Não vou".
  - 🟩 Jantar em 20/12: a tela mostra "Responda até 19/12"; em 20/12 a enquete já não
    aceita resposta.
- 🟦 R6 — A diretoria vê o total e a lista de todos os associados que ainda não
  responderam, com o nome e os botões "Ligar" e "WhatsApp", que abrem a ligação ou a
  conversa no WhatsApp. Quem não tem acesso aparece só com o nome, sem os botões. Ao lado
  de cada nome, a diretoria marca "Vou" (com quantas pessoas leva) ou "Não vou".
  - 🟩 Em 19/12 a diretoria abre a enquete do jantar, vê quem ainda não respondeu e toca em
    "WhatsApp" ao lado do nome do Carlos para confirmar com ele.
  - 🟩 O Antônio aparece na lista só com o nome; a diretoria marca "Vou" para ele ali mesmo.

- 🟦 R7 — A enquete também aparece no aplicativo, na lista de eventos, para quem não viu o
  link.
  - 🟩 O João não viu o link no grupo; abre o aplicativo, vê o jantar de 20/12 na lista de
    eventos e responde "Vou, levo 2".
- 🟦 R8 — Responder "Vou" não conta como presença. No dia do evento, o associado marca a
  presença como em qualquer evento (H2), porque às vezes quem disse que ia não vai.
  - 🟩 O João respondeu "Vou" e foi ao jantar de 20/12; em 20/12 ele marca a presença, que
    fica pendente até a diretoria aprovar.
  - 🟩 O Pedro respondeu "Vou", mas não foi; não marca presença e não ganha pontos.
- 🟦 R9 — No evento de mais de um dia, o associado responde "Vou" ou "Não vou" para cada dia,
  e o prazo de cada dia é 1 dia antes dele.
  - 🟩 Campanha de 20 a 22/12: o João marca "Vou" no dia 21 e "Não vou" nos dias 20 e 22.
  - 🟩 A resposta do dia 20 fecha em 19/12; a do dia 22 o João ainda muda até 21/12.
- 🟦 R10 — No evento de mais de um dia, o associado informa um só número de acompanhantes
  para o evento inteiro. A diretoria vê a quantidade de pessoas do evento inteiro, e, em
  cada dia, só a lista de quem vai e de quem não vai, sem quantidade por dia.
  - 🟩 O João leva 2 pessoas e marca "Vou" nos dias 21 e 22: no total da campanha entram 3
    pessoas; nos dias 21 e 22 a diretoria vê "João Silva — vai", e no dia 20 "João Silva —
    não vai".
- 🟦 R11 — Se a diretoria mudar a data do evento, as respostas da enquete são apagadas, a
  enquete recomeça com o prazo da data nova, e todos respondem de novo.
  - 🟩 O jantar de 20/12 tem 30 respostas e muda para 27/12; as 30 respostas são apagadas,
    a tela mostra "Responda até 26/12", e cada um responde de novo.
- 🟦 R12 — Se a diretoria cancelar um evento com enquete, ele continua na lista de eventos até
  a data dele, marcado como "Cancelado", e a enquete não aceita mais resposta. O associado
  fica sabendo ao abrir o aplicativo, sem aviso no celular (H3, R5).
  - 🟩 O João respondeu "Vou" para o jantar de 20/12; a diretoria cancela o jantar em 15/12;
    em 16/12 o João abre o aplicativo e vê "Jantar de confraternização — Cancelado".
  - 🟩 Em 21/12, o jantar cancelado já não aparece na lista de eventos.
- 🟦 R13 — Quem abre o link da enquete sem ter entrado no aplicativo passa primeiro pela tela
  de entrar e, depois de entrar, cai direto na enquete do evento.
  - 🟩 O João abre o link do jantar no grupo, entra com o WhatsApp e a senha, e já vê a
    enquete do jantar de 20/12.
- 🟦 R14 — Não há limite de pessoas que cada associado leva junto: 0 ou mais.
  - 🟩 O João vai sozinho e informa 0; o Pedro leva a família toda e informa 6.

_Decisão de 03/12/2026: a resposta "Talvez" foi retirada; ficam só "Vou" e "Não vou"._

## Informações e volume

- **Associados e eventos** (vindo de `docs/requirements-lions-ji-parana.md`): de 21 a 50
  associados por clube e de 2 a 4 eventos por mês.
- **Pico**: a noite da reunião, quando até 50 associados marcam presença no mesmo evento
  em poucas horas.
- **Dados novos do associado**: o WhatsApp e a senha, só de quem cria o acesso. A
  diretoria continua cadastrando associados só com o nome, como hoje; o clube não queria
  guardar telefone, e o WhatsApp entra apenas para quem quer entrar no aplicativo.
- **De onde vêm**: o próprio associado informa no cadastro (H1, R5) ou ao abrir o link da
  diretoria (H1, R12). O CEP só serve para achar a cidade e não fica guardado.
- **Quem vê o WhatsApp**: o próprio associado e a diretoria (H1, R20).

## Limites

- **Prazo**: sem data fixa. Entra quando ficar pronto, entregue em partes.
- **Orçamento**: _não se aplica_ — produto próprio, feito pelo Leandro.
- **Sistemas que já existem**: o aplicativo atual do clube (ranking, extrato, lista de
  presença), que continua funcionando; e a consulta pública de CEP, usada só para achar a
  cidade.
- **Aviso no celular**: o aplicativo abre pelo navegador; no iPhone, o aviso só chega com
  o aplicativo na tela inicial (H4, R6).
- **Links no Android** (decisão de 03/12/2026): com o aplicativo na tela inicial do
  Android, o link da enquete (H8) e o link de acesso (H1, R12) abrem direto no aplicativo;
  sem ele na tela inicial, abrem no navegador. No iPhone, abrem sempre no navegador.
- **Lei de proteção de dados (LGPD)**: o WhatsApp é dado pessoal. Só quem cria o acesso
  informa; só ele e a diretoria veem (H1, R20); e ele mesmo pode apagar o
  acesso a qualquer momento (H1, R21).

## Pontos em aberto

Nenhum ponto em aberto. Resolvidos:

- ✅ Uso interno, feito em 03/12/2026: a H7, a H8, a situação "cancelada" e o filtro com 5
  opções foram para `docs/member-login/requirements.md` (R52 a R71) e
  `docs/member-login/wireframes.md` (telas 6 e 7); "diretoria" no lugar de "secretário
  e presidente" nos dois arquivos e na ADR-001.
- ✅ H8: sem limite de pessoas que cada associado leva junto, 0 ou mais (decisão de
  03/12/2026; Parte 7, nº 3 dos requisitos).

## Glossário

| Termo | O que significa |
|---|---|
| Evento | O mesmo que reunião: reunião, campanha ou atividade que a diretoria cadastra; pode durar mais de um dia. |
| Diretoria | O presidente e o secretário do clube. Aprovam presenças e cadastros, cadastram eventos e geram o link de acesso. |
| Presença | O registro de que o associado esteve num dia do evento; vale os pontos do evento. |
| Pendente | Presença marcada pelo associado que ainda espera a diretoria. Não conta pontos. |
| Aprovada | Presença conferida pela diretoria, ou lançada por ela. Conta no ranking. |
| Recusada | Presença que a diretoria viu que não aconteceu. Não conta pontos. |
| Cancelada | Presença de um evento que a diretoria cancelou. Não conta pontos. |
| Nova reunião | Atalho da diretoria: escolhe o tipo e cadastra o evento com a data de hoje. |
| Aprovações pendentes | Tela da diretoria com as presenças e os cadastros esperando decisão. |
| Minhas presenças | Tela do associado com todas as presenças dele e a situação de cada uma. |
| Enquete | Pergunta que a diretoria liga ao evento, no cadastro, para saber antes quem vai ("Vou" ou "Não vou") e com quantas pessoas. Não conta presença. |
| Link de acesso | Link que a diretoria gera para o associado criar a senha; vale uma vez e por 24 horas. |

## Cobertura da entrevista

- [x] Preparação — objetivo em uma frase, quem decide, quem conhece a operação, histórias candidatas
- [x] As 5 perguntas — quem usa, problema, como saber que funcionou, o que fica de fora, quando dá errado
- [x] Hoje — processo atual, o que dói e diagrama validado
- [x] Mapa de exemplos — todas as histórias com regras e exemplos
- [x] Panorama de erros distribuído nas histórias
- [x] Informações — dados e de onde vêm
- [x] Volume e ritmo — quantidades, picos
- [x] Limites — prazo, orçamento, sistemas existentes, obrigações legais
- [x] Prioridade — essencial × depois, em cada história (todas Essenciais, entrega única)
- [x] Fora do escopo confirmado no fechamento
- [x] Paráfrase confirmada de cada história Essencial

## Histórico de sessões

- 02/12/2026 — Preparação — objetivo, quem decide, quem conhece a operação, 5 histórias candidatas — 🟥 abertos: 1
- 02/12/2026 — As 5 perguntas, processo de hoje com diagrama, Example Mapping e paráfrase — H2, H4 e H5 prontas; H6 com regras, falta um exemplo; H1 e H3 não conversadas — 🟥 abertos: 2
- 03/12/2026 — Example Mapping e paráfrase da H1 (entrar no aplicativo): 17 regras, convite a clube de outra cidade ficou como Futuro — 🟥 abertos: 5 (2 da H1, 1 da H6, 1 em Pontos em aberto, mais o exemplo da H6)
- 03/12/2026 — Perguntas fechadas: um WhatsApp por cadastro, aviso separa presenças e cadastros, lista de presença mostra "pendente", eventos de vários dias (uma presença por dia), ranking continua aberto — H1 e H6 prontas; falta a H3 — 🟥 abertos: 0
- 03/12/2026 — Example Mapping e paráfrase da H3 (ver as próprias presenças): 5 regras — todas as 6 histórias prontas — 🟥 abertos: 0
- 03/12/2026 — Informações e volume: WhatsApp só de quem entra, visível só ao secretário e ao presidente, troca de número pelo link — 🟥 abertos: 0
- 03/12/2026 — Limites: sem prazo fixo, apagar o próprio acesso (LGPD), passo a passo de instalação no iPhone — 🟥 abertos: 0
- 03/12/2026 — Fechamento: todas as 6 histórias Essenciais, numa entrega só; fora do escopo confirmado — entrevista completa — 🟥 abertos: 0
- 03/12/2026 — Pendências do documento de requisitos: senha com pelo menos 8 caracteres, sem outra exigência; Aprovações pendentes do evento mais antigo para o mais recente — 🟥 abertos: 0
- 03/12/2026 — Example Mapping e paráfrase da H7 (secretário cadastra o evento): 6 regras; nova situação "cancelada" na H3, visível só ao associado; aviso de evento repetido no atalho, no cadastro completo e na alteração; cadastro de evento sem horário — 🟥 abertos: 1 (levar a H7 ao documento de requisitos)
- 03/12/2026 — Termos unificados: "diretoria" (presidente e secretário) no lugar dos dois cargos em todo o caderno; evento e reunião como sinônimos, com "evento" nas regras — 🟥 abertos: 1 (levar a H7 ao documento de requisitos)
- 03/12/2026 — Example Mapping e paráfrase da H8 (enquete de quem vai ao evento): 12 regras;
  "Talvez" retirado; resposta por dia com um número só de acompanhantes; data mudada
  recomeça a enquete; Essencial, na mesma entrega — 🟥 abertos: 1 (levar a H7 e a H8 ao
  documento de requisitos e aos wireframes)
- 03/12/2026 — H7 e H8 levadas aos requisitos (R52 a R71) e aos wireframes (7 telas); termos
  trocados por "diretoria"; link da enquete sem login passa por Entrar e volta (H8, R13);
  links abrem no aplicativo instalado no Android; acompanhantes sem limite (H8, R14) — 🟥 abertos: 0
- 03/12/2026 — Lacunas para a spec, requisitos na versão 1.1: diretoria entra com WhatsApp
  (R72), prazos no horário do clube (R73), nome repetido ignora maiúsculas, acentos e
  espaços, WhatsApp de recusado fica livre, link vence no minuto exato das 24 h, tirar
  acesso desfaz pendentes, cancelado não conta como repetido, cancelamento sem volta
  (R74), data travada com presenças (R75), ViaCEP e IBGE (ADR-002) — 🟥 abertos: 0
