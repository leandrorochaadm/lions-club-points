# Entrevista — Lions Pontos: login do associado

_Levantado em 02/12/2026 · Última atualização em 02/12/2026_
_Entrevistado: Leandro, solicitante e desenvolvedor, respondendo pelo clube_
_Complementa `requisitos-lions-ji-parana.md`: traz para agora o item 1 de "Futuro" (login individual do associado)._

## Preparação (uso interno)

- **Objetivo de negócio em uma frase**: o associado lança a própria participação, para o
  secretário deixar de lançar tudo sozinho e nenhuma participação ficar esquecida — o
  presidente ou o secretário só confere e aprova.
- **Quem decide** (aprova escopo e responde às perguntas em aberto): Leandro, dono do produto.
- **Quem conhece a operação** (dá os exemplos): Leandro.
- **Histórias candidatas** (rascunho para corrigir, mostrado só depois das 5 perguntas):
  1. Como associado, quero entrar no aplicativo com meu próprio acesso, para lançar e
     acompanhar as minhas participações.
  2. Como associado, quero lançar uma participação minha, para não depender de o secretário
     lembrar de mim.
  3. Como associado, quero ver só as minhas participações e a situação de cada uma, para
     saber o que já conta no ranking.
  4. Como presidente ou secretário, quero ver as participações pendentes do meu clube e
     aprovar, para só contar no ranking o que de fato aconteceu.
  5. Como presidente ou secretário, quero recusar uma participação lançada errado, para ela
     não contar pontos.
- **Conflito a levar para a entrevista**: hoje o ranking e o extrato de cada associado ficam
  abertos a quem tem o link do clube; o pedido diz que o associado vê "somente as
  participações dele".

## Quem usa

| Quem | O que faz | Decide/aprova algo? |
|------|-----------|---------------------|
| Associado (todos os do clube) | Entra no aplicativo e lança a própria participação | Não |
| Presidente do clube | Confere e aprova as participações lançadas pelos associados do clube dele | Sim — aprova a participação |
| Secretário do clube | Confere e aprova as participações lançadas pelos associados do clube dele | Sim — aprova a participação |

## Problema e objetivos

Hoje só o secretário e o presidente lançam as participações, e o secretário esquece de
lançar algumas. A participação esquecida não entra no ranking e o associado perde os
pontos dela.

**Vamos saber que funcionou quando:** nenhuma participação ficar sem lançar no ranking.

## Não faz parte (por enquanto)

O associado **não** pode:

- alterar nem apagar uma participação dele que já foi aprovada;
- lançar, alterar ou apagar participação de outro associado;
- aprovar participação de ninguém.

Enquanto a participação está pendente, ele pode desfazê-la (H2, R5).

## Quando dá errado (panorama)

- [x] O associado lança uma participação em que não esteve (diz no aplicativo que
      participou, mas não participou de verdade) → H4 (conferência) e H5 (recusa)
- [x] O associado lança a mesma participação duas vezes → H2/H6 (uma presença por evento)
- [ ] O secretário marca a presença do associado na lista da reunião, o associado também
      lança, e a participação conta em dobro → H6

## Como funciona hoje

1. O clube realiza a reunião ou o evento.
2. O secretário marca no aplicativo a presença de quem participou.
3. Às vezes ele esquece de marcar alguém.
4. O associado olha o ranking e percebe que a participação não está lá.
5. Ele reclama com o secretário.
6. O secretário confere na ata e nas fotos do evento.
7. Confirmado, o secretário lança a participação, e ela entra no ranking.

```mermaid
flowchart TD
    A[Clube realiza reunião ou evento] --> B[Secretário marca a presença no aplicativo]
    B --> C{Marcou todo mundo?}
    C -- sim --> D[Participação entra no ranking]
    C -- não --> E{Associado percebe no ranking?}
    E -- não --> F[Participação fica perdida]
    E -- sim --> G[Associado reclama com o secretário]
    G --> H[Secretário confere na ata e nas fotos do evento]
    H --> I{Esteve mesmo?}
    I -- sim --> J[Secretário lança a participação]
    J --> D
    I -- não --> K[Participação não é lançada]
```

**O que dói:** a correção depende de o associado perceber e reclamar; quando ninguém
percebe, a participação se perde. E o secretário faz o trabalho duas vezes: esquece,
depois confere e lança.

_Fluxo confirmado pelo entrevistado em 02/12/2026._ Com a mudança, **cada associado passa a
ser responsável por verificar se as próprias participações estão lançadas.**

## Mapa de exemplos

Histórias confirmadas pelo entrevistado em 02/12/2026 (as 5 candidatas, mais a H6).

### 🟨 H1 — Como associado, quero entrar no aplicativo com meu próprio acesso, para lançar e acompanhar as minhas participações

Prioridade: _a definir_
Estado: em conversa

_Ainda não conversado._

### 🟨 H2 — Como associado, quero lançar uma participação minha, para não depender de o secretário lembrar de mim

Prioridade: _a definir_
Estado: pronta (paráfrase confirmada em 02/12/2026)

- 🟦 R1 — Só o secretário ou o presidente cadastra a reunião ou o evento e o
  disponibiliza para os associados. O associado não cria evento nem edita nada dele:
  escolhe um evento já cadastrado e marca **só a própria presença**.
  - 🟩 O secretário cadastra "Reunião de 5 de agosto" e a disponibiliza; João Silva abre
    o aplicativo, escolhe essa reunião e marca a presença dele, que fica pendente.
- 🟦 R2 — Todo evento cadastrado já fica aberto para os associados marcarem presença; o
  secretário não precisa liberar.
  - 🟩 O secretário cadastra "Reunião de 5 de agosto", e ela já aparece para o João
    marcar presença.
- 🟦 R3 — O associado só consegue marcar presença a partir do dia do evento.
  - 🟩 Em 02/12 o secretário cadastra a "Campanha do agasalho" de 20/12; o João só
    consegue marcar presença nela a partir de 20/12.
- 🟦 R4 — O associado pode marcar presença até 30 dias depois do evento. Passado esse
  prazo, o evento deixa de aparecer para ele, e só o secretário ou o presidente pode
  lançar a presença dele.
  - 🟩 Reunião em 05/08; o João lembra em 20/10 (76 dias depois) e não consegue mais
    marcar presença.
  - 🟩 Reunião em 05/08: o último dia para marcar é 04/09 (30 dias depois do evento);
    em 05/09 já não dá mais.
  - 🟩 Em 20/10 o João avisa o secretário que esteve na reunião de 05/08; o João já não
    vê mais esse evento, e o secretário lança a presença dele.
- 🟦 R5 — O associado pode desfazer a própria presença enquanto ela estiver pendente.
  Depois de aprovada pelo secretário ou pelo presidente, não pode mais.
  - 🟩 O João marca por engano a reunião de 12/08, em que não esteve; a presença ainda
    está pendente, e ele mesmo desfaz.
  - 🟩 Se o secretário já aprovou a presença do João em 12/08, o João não consegue mais
    desfazer.
  - 🟩 O João desfaz a presença de 12/08 e, no dia seguinte, lembra que esteve lá; como
    ainda está dentro dos 30 dias, marca de novo, e ela volta a ficar pendente.

_Decisão de 02/12/2026: antes se pensou em o associado informar tipo, nome e data, e
juntar lançamentos do mesmo tipo e data numa reunião só. Foi descartado por ser
complexo demais._

### 🟨 H3 — Como associado, quero ver só as minhas participações e a situação de cada uma, para conferir o que já conta no ranking

Prioridade: _a definir_
Estado: em conversa

_Ainda não conversado._

### 🟨 H4 — Como presidente ou secretário, quero ver as participações pendentes do meu clube e aprovar, para só contar no ranking o que conferi na ata e nas fotos

Prioridade: _a definir_
Estado: pronta (paráfrase confirmada em 02/12/2026)

- 🟦 R1 — O secretário ou o presidente aprova várias presenças pendentes de uma vez, com
  o menor esforço possível.
  - 🟩 25 associados marcaram presença na reunião de 05/08; o secretário aprova as 25 de
    uma vez, em vez de uma por uma.
- 🟦 R2 — As presenças pendentes aparecem numa lista única, separadas por evento.
  - 🟩 Há 25 pendentes da reunião de 05/08 e 8 da campanha de 09/08; o secretário vê as
    33 numa lista só, em dois grupos: "Reunião de 5 de agosto (25)" e "Campanha de 9 de
    agosto (8)".
- 🟦 R3 — Há uma tela "Aprovações pendentes". O secretário e o presidente ficam sabendo que
  há presenças esperando de dois jeitos: um número no aplicativo, visível ao abrir, e um
  aviso no celular.
  - 🟩 O secretário abre o aplicativo e vê "33 para aprovar"; toca e cai na tela
    "Aprovações pendentes".
- 🟦 R4 — O aviso no celular não sai a cada presença: é um aviso só, agrupando o número
  de aprovações pendentes.
  - 🟩 Na noite da reunião, 25 associados marcam presença; o secretário recebe um aviso
    "25 presenças para aprovar", e não 25 avisos.
- 🟦 R5 — O aviso agrupado sai 1 hora depois da última presença marcada. Se ainda houver
  pendências, sai de novo todos os dias às 9h (horário de Brasília), até não restar nenhuma.
  - 🟩 A última presença da reunião é marcada às 21h30; às 22h30 o secretário recebe
    "25 presenças para aprovar". Ele aprova 20 e deixa 5; no dia seguinte, às 9h, recebe
    "5 presenças para aprovar", e o aviso se repete a cada dia às 9h até ele resolver as 5.
  - 🟩 Se ele aprova as 25 antes da manhã seguinte, não recebe aviso de manhã.

### 🟨 H5 — Como presidente ou secretário, quero recusar uma participação que não aconteceu, para ela não contar pontos

Prioridade: _a definir_
Estado: pronta (paráfrase confirmada em 02/12/2026)

- 🟦 R1 — A presença recusada não conta pontos e continua aparecendo para o associado,
  marcada como "recusada".
  - 🟩 O João marcou presença na reunião de 05/08; o secretário confere a ata e as fotos,
    vê que ele não esteve e recusa; o João passa a ver essa presença como "recusada", e
    ela não soma pontos.
- 🟦 R2 — Se a recusa foi um engano, o secretário (ou o presidente) muda a presença
  recusada para aprovada.
  - 🟩 O João mostra ao secretário que aparece na foto do evento de 05/08; o secretário
    muda a presença de "recusada" para "aprovada", e ela passa a contar no ranking.
- 🟦 R3 — Com a presença recusada, o associado não consegue marcar presença de novo naquele
  evento, mesmo dentro dos 30 dias: o caminho é falar com o secretário.
  - 🟩 Presença do João em 05/08 recusada em 10/08; em 12/08 ele tenta marcar de novo e não
    consegue; fala com o secretário.

### 🟨 H6 — Como presidente ou secretário, quero continuar lançando as participações de todos os associados, sem que nenhuma conte em dobro, para o ranking ficar certo mesmo quando o associado já lançou

Prioridade: _a definir_
Estado: em conversa

- 🟦 R1 — O presidente e o secretário continuam lançando participações de todos os
  associados do clube, e o que eles lançam conta direto no ranking, sem
  passar por aprovação.
  - 🟩 Em 20/10 o secretário lança a presença do João na reunião de 05/08; ela já entra no
    ranking, sem ficar pendente.
- 🟦 R2 — A mesma participação não pode ficar lançada duas vezes: se o associado já
  lançou, o secretário (ou o presidente) não consegue lançar de novo, e vice-versa.
  Como todos marcam presença no mesmo evento cadastrado, cada associado tem no máximo
  uma presença por evento.
  - 🟩 _exemplo concreto a levantar_

| 🟥 Pergunta em aberto | Dono | Prazo |
|---|---|---|
| O que o secretário vê no nome do associado que já marcou presença (pendente), ao abrir a lista de presença do evento? | Leandro | próxima sessão |

## Informações e volume

_Ainda não conversado._

## Limites

_Ainda não conversado._

## Pontos em aberto

| Pergunta | Dono | Prazo |
|---|---|---|
| O ranking e os extratos continuam abertos pelo link do clube, ou o associado passa a ver só o que é dele? | Leandro | próxima sessão |

## Glossário

_Ainda não conversado._

## Cobertura da entrevista

- [x] Preparação — objetivo em uma frase, quem decide, quem conhece a operação, histórias candidatas
- [x] As 5 perguntas — quem usa, problema, como saber que funcionou, o que fica de fora, quando dá errado
- [x] Hoje — processo atual, o que dói e diagrama validado
- [ ] Mapa de exemplos — todas as histórias com regras e exemplos
- [ ] Panorama de erros distribuído nas histórias
- [ ] Informações — dados e de onde vêm
- [ ] Volume e ritmo — quantidades, picos
- [ ] Limites — prazo, orçamento, sistemas existentes, obrigações legais
- [ ] Prioridade — essencial × depois, em cada história
- [ ] Fora do escopo confirmado no fechamento
- [ ] Paráfrase confirmada de cada história Essencial

## Histórico de sessões

- 02/12/2026 — Preparação — objetivo, quem decide, quem conhece a operação, 5 histórias candidatas — 🟥 abertos: 1
- 02/12/2026 — As 5 perguntas, processo de hoje com diagrama, Example Mapping e paráfrase — H2, H4 e H5 prontas; H6 com regras, falta um exemplo; H1 e H3 não conversadas — 🟥 abertos: 2
