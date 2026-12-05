# Presença marcada pelo associado

Origem: docs/member-login/requirements.md, v1.4, hash e85f7c0f8570

## REQ-018 Eventos do Clube para o Associado [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R18 (H2).
Implementado: sim (passo attendance/02, impressão 1c5a5c7f221e)

O sistema deve mostrar ao Associado os Eventos que a Diretoria cadastrou no Clube dele, sem que ninguém precise
liberar. O sistema não deve deixar o Associado criar nem alterar Evento: ele só marca a própria Presença.

Cenários:
- Diretoria cadastra a "Reunião de 5 de agosto" de 05/08: 1 Evento na lista do João em 05/08
- Evento de outro Clube em 05/08: 0 Eventos dele na lista do João
- João tenta alterar o nome da reunião de 05/08: 0 alterações salvas

## REQ-019 Presença só a partir do dia do Evento [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R19 (H2).
Implementado: sim (passo attendance/05, impressão d56a2207f2d3)

Enquanto não chegar o dia do Evento no Horário do clube (REQ-073), o sistema não deve deixar o Associado marcar
Presença nele.

Cenários:
- "Campanha do agasalho" de 20/12 cadastrada em 02/12, João tenta marcar em 02/12: 0 Presenças
- reunião de 05/08, João tenta às 23h59 de 04/08 no Horário do clube: 0 Presenças
- reunião de 05/08, João marca às 0h00 de 05/08 no Horário do clube: 1 Presença pendente

## REQ-020 Prazo para marcar a Presença [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R20 (H2, H6).
Implementado: sim (passo attendance/06, impressão 7a40fb0d2698)

O sistema deve deixar o Associado marcar Presença até o fim do 30º dia depois do último dia do Evento, no Horário do
clube (REQ-073). Quando passarem esses 30 dias, o sistema deve tirar o Evento da lista do Associado; depois disso,
só a Diretoria lança a Presença dele (REQ-043).

Cenários:
- reunião de 05/08, João marca em 03/09 (29 dias depois): 1 Presença pendente
- reunião de 05/08, João marca às 23h59 de 04/09 (30 dias depois): 1 Presença pendente
- reunião de 05/08, em 05/09 (31 dias depois): 0 Eventos de 05/08 na lista do João
- João lembra em 20/10 (76 dias depois): 0 Presenças marcadas por ele, Diretoria lança 1 aprovada

## REQ-021 Evento de vários dias [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R21 (H2).
Implementado: sim (passo attendance/08, impressão f171e3f9afe8)

Onde o Evento durar mais de um dia, o sistema deve deixar o Associado marcar uma Presença para cada dia do Evento.
Cada dia vale os Pontos do Evento, abre para marcar na própria data e todos fecham juntos, 30 dias depois do último
dia (REQ-020).

Cenários:
- campanha de 20 a 22/12 de 10 pontos, João marca os 3 dias e a Diretoria aprova: 3 Presenças, 30 pontos
- em 20/12, João tenta marcar o dia 21: 0 Presenças no dia 21
- em 21/12, João marca o dia 21: 1 Presença pendente no dia 21
- campanha de 20 a 22/12, João marca o dia 20 em 21/01: 1 Presença pendente
- campanha de 20 a 22/12, em 22/01: 0 Eventos da campanha na lista

## REQ-022 Presença marcada fica pendente [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R22 (H3).
Implementado: sim (passo attendance/04, impressão c88cb2bfa346)

Quando o Associado marcar Presença, o sistema deve deixá-la pendente, sem contar Pontos, até a Diretoria aprovar.

Cenários:
- João marca a reunião de 05/08 de 10 pontos: 1 Presença pendente, 0 pontos no ranking
- Diretoria aprova a Presença: 1 Presença aprovada, 10 pontos no ranking

## REQ-023 Desfazer Presença pendente [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R23 (H3).
Implementado: sim (passo attendance/09, impressão 73ecff175e16)

Enquanto a Presença estiver pendente, o sistema deve deixar o Associado desfazê-la. Depois de aprovada, o sistema não
deve deixar desfazer. Desfeita, o sistema deve deixar marcar de novo dentro do Prazo para marcar.

Cenários:
- João marca por engano a reunião de 12/08 e desfaz: 0 Presenças em 12/08
- Presença do João em 12/08 já aprovada: 0 botões "Desfazer"
- João desfaz a de 12/08 e marca de novo em 13/08: 1 Presença pendente

## REQ-024 Uma Presença por dia do Evento [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R24 (H5).
Implementado: sim (passo attendance/10, impressão cfa3c6ac385d)

Se já existir uma Presença do Associado naquele dia do Evento, lançada por ele ou pela Diretoria, então o sistema não
deve deixar marcar outra.

Cenários:
- Diretoria já lançou o João na reunião de 05/08, João tenta marcar: 1 Presença, sem nova
- campanha de 20 a 22/12, Diretoria lançou o João no dia 20, João marca os dias 21 e 22: 3 Presenças, 1 por dia
- João já marcou 05/08 e está pendente, tenta marcar de novo: 1 Presença

## REQ-025 Presença recusada não volta [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R25 (H5).
Implementado: sim (passo attendance/11, impressão 2823d96b4bca)

Se a Presença do Associado naquele dia foi recusada, então o sistema não deve deixar marcar de novo, mesmo dentro do
Prazo para marcar, e o sistema deve mostrar "Sua presença foi recusada. Fale com a diretoria.".

Cenários:
- Presença do João em 05/08 recusada em 10/08, ele tenta marcar em 12/08: 0 Presenças novas, 1 aviso de recusa

## REQ-026 Situação da Presença no Evento [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R26 (H3).
Implementado: sim (passo attendance/12, impressão d956a1543b94)

O sistema deve mostrar em cada Evento da lista a Situação da presença do Associado: pendente, aprovada ou recusada.

Cenários:
- Presença do João em 05/08 aprovada: Evento de 05/08 mostra "aprovada"
- Presença do João em 12/08 pendente: Evento de 12/08 mostra "pendente"
- lista sem Evento aberto: mensagem "Nenhum evento aberto para marcar presença agora.", 0 Eventos

## REQ-027 Minhas presenças [pronto]

Fonte: docs/member-login/requirements.md, Tela Minhas presenças, R27 (H3, H7).
Implementado: sim (passo attendance/14, impressão 460ce8faf516)

O sistema deve mostrar ao Associado todas as Presenças dele, as que ele marcou e as que a Diretoria lançou, de todos
os anos, da mais recente para a mais antiga, 20 por vez, com "Ver mais" enquanto houver outras. Sem Presença, o
sistema deve mostrar "Você ainda não tem presenças.".

Cenários:
- João com 45 Presenças abre a tela e toca 2 vezes em "Ver mais": 20, depois 40, depois 45 mostradas, sem "Ver mais"
- João com 20 Presenças: 20 mostradas, 0 botões "Ver mais"
- João com 21 Presenças: 20 mostradas, 1 botão "Ver mais"
- Diretoria lançou a do João em 20/10: 1 Presença "aprovada" na lista dele
- em 20/10, reunião de 05/08 fora da lista de Eventos: "Reunião de 5 de agosto — aprovada" em Minhas presenças, 1
  item
- Associado novo, sem Presença: 0 itens, "Você ainda não tem presenças."

## REQ-028 Filtro por situação [pronto]

Fonte: docs/member-login/requirements.md, Tela Minhas presenças, R28 (H3).
Implementado: sim (passo attendance/15, impressão bd17eaf38c87)

O sistema deve oferecer o filtro Todas, Pendentes, Aprovadas, Recusadas e Canceladas. Se o filtro não encontrar
nada, então o sistema deve mostrar "Nenhuma presença nesta situação.".

Cenários:
- João com 2 pendentes escolhe "Pendentes": 2 Presenças
- João escolhe "Canceladas", com a reunião de 12/08 cancelada: 1 Presença, a de 12/08
- João sem recusada escolhe "Recusadas": 0 Presenças, "Nenhuma presença nesta situação."

## REQ-029 Dados de cada Presença [pronto]

Fonte: docs/member-login/requirements.md, Tela Minhas presenças, R29 (H3).
Implementado: sim (passo attendance/16, impressão d69a65192990)

O sistema deve mostrar em cada Presença o nome do Evento, a data, a situação e os Pontos. Na pendente, na recusada e
na cancelada, o sistema deve mostrar os Pontos em cinza.

Cenários:
- reunião de 05/08 aprovada: "Reunião de 5 de agosto — 05/08 — aprovada — 10 pontos", em cor normal
- campanha de 09/08 recusada: "Campanha de 9 de agosto — 09/08 — recusada — 10 pontos", em cinza
- reunião de 12/08 cancelada: "Reunião de 12 de agosto — 12/08 — cancelada — 10 pontos", em cinza

## REQ-030 Desfazer em Minhas presenças [pronto]

Fonte: docs/member-login/requirements.md, Tela Minhas presenças, R30 (H3).
Implementado: sim (passo attendance/17, impressão 2886ea3f3279)

Enquanto a Presença estiver pendente, o sistema deve deixar o Associado desfazê-la também em Minhas presenças (ver
REQ-023).

Cenários:
- João filtra "Pendentes" e desfaz a de 12/08: 1 pendente a menos, 0 Presenças em 12/08

## REQ-031 Ranking e extrato só com aprovadas [pronto]

Fonte: docs/member-login/requirements.md, Tela Minhas presenças, R31 (H3).
Implementado: sim (passo attendance/18, impressão df8eb46084e4)

O sistema deve mostrar as Presenças pendentes, recusadas e canceladas só ao próprio Associado. O ranking e o extrato
abertos pelo link do Clube só devem mostrar as aprovadas: o sistema não deve mostrar ali as outras.

Cenários:
- Presença do João em 05/08 pendente: 1 item em Minhas presenças, 0 itens no extrato aberto
- Presença do João em 05/08 aprovada, de 10 pontos: 1 item no extrato aberto, 10 pontos

## REQ-032 Sem aviso no celular ao Associado [pronto]

Fonte: docs/member-login/requirements.md, Tela Minhas presenças, R32 (H3).
Implementado: sim (passo attendance/23, impressão c8a7947bf4b6)

O sistema não deve mandar aviso no celular ao Associado quando a Presença for aprovada, recusada ou cancelada.

Cenários:
- Diretoria recusa a Presença do João em 05/08: 0 avisos ao João, "recusada" em Minhas presenças
- Diretoria aprova a Presença do João em 12/08: 0 avisos ao João

## REQ-034 Lista de Aprovações pendentes [pronto]

Fonte: docs/member-login/requirements.md, Tela Aprovações pendentes, R34 (H4, H1).
Implementado: sim (passo attendance/20, impressão e32325b8b6a4)

O sistema deve mostrar à Diretoria, numa lista única, as Presenças pendentes do Clube agrupadas por Evento, do
Evento mais antigo para o mais recente, com o número de cada grupo, e depois os Pedidos de cadastro, do mais antigo
para o mais recente, todos de uma vez. Sem nada pendente, o sistema deve mostrar "Nenhuma aprovação pendente.".

Cenários:
- 25 pendentes da reunião de 05/08 e 8 da campanha de 09/08: 1º "Reunião de 5 de agosto (25)", 2º "Campanha de 9 de
  agosto (8)"
- 2 Pedidos de cadastro, de 01/12 e 03/12, mais os grupos acima: 2 pedidos depois dos grupos, o de 01/12 primeiro
- nada pendente: 0 itens, "Nenhuma aprovação pendente."

## REQ-035 Aprovar várias Presenças [pronto]

Fonte: docs/member-login/requirements.md, Tela Aprovações pendentes, R35 (H4).
Implementado: sim (passo attendance/21, impressão 6ce126a6c6fe)

O sistema deve deixar a Diretoria aprovar de uma vez todas as Presenças pendentes de um Evento ("Aprovar todas") ou
uma só ("Aprovar").

Cenários:
- 25 pendentes da reunião de 05/08 e a Diretoria toca em "Aprovar todas": 25 aprovadas, 0 pendentes de 05/08
- a Diretoria aprova só a do João: 1 aprovada, 24 pendentes

## REQ-036 Recusar Presença [pronto]

Fonte: docs/member-login/requirements.md, Tela Aprovações pendentes, R36 (H5).
Implementado: sim (passo attendance/22, impressão f7de2b20b6f9)

Quando a Diretoria recusar uma Presença, o sistema deve deixar de contar os Pontos dela e mostrá-la ao Associado como
"recusada".

Cenários:
- Diretoria recusa a Presença do João em 05/08, de 10 pontos: 0 pontos dessa Presença, "recusada" para o João

## REQ-054 Evento cancelado sai das Aprovações pendentes [pronto]

Fonte: docs/member-login/requirements.md, Tela Aprovações pendentes, R54 (H7).
Implementado: sim (passo attendance/24, impressão f22c91edd41c)

Se a Diretoria cancelar um Evento, então o sistema deve tirar das Aprovações pendentes as Presenças pendentes dele
(ver REQ-057).

Cenários:
- reunião de 12/08 com 5 pendentes, 30 pendentes no total, e a Diretoria cancela: 0 de 12/08, 25 pendentes no total

## REQ-042 Diretoria lança Presença aprovada [pronto]

Fonte: docs/member-login/requirements.md, Tela Lista de presença do evento, R42 (H6).
Implementado: sim (passo attendance/25, impressão 546ac3beade8)

O sistema deve deixar a Diretoria lançar Presença de qualquer Associado do Clube, e a Presença lançada por ela deve
entrar aprovada, contando no ranking sem passar por aprovação.

Cenários:
- em 20/10, Diretoria lança o João na reunião de 05/08, de 10 pontos: 1 Presença aprovada, 10 pontos no ranking
- Antônio, sem celular, lançado pela Diretoria na reunião de 05/08: 1 Presença aprovada

## REQ-043 Diretoria lança depois do Prazo para marcar [pronto]

Fonte: docs/member-login/requirements.md, Tela Lista de presença do evento, R43 (H6).
Implementado: sim (passo attendance/26, impressão 577ec512f3fe)

O sistema deve deixar a Diretoria lançar a Presença mesmo depois do Prazo para marcar do Associado (REQ-020).

Cenários:
- em 20/10 (76 dias depois), João avisa que esteve na reunião de 05/08 e a Diretoria lança: 1 Presença aprovada

## REQ-044 Pendente na Lista de presença do evento [pronto]

Fonte: docs/member-login/requirements.md, Tela Lista de presença do evento, R44 (H5).
Implementado: sim (passo attendance/27, impressão a77d13ad50cc)

O sistema deve mostrar na Lista de presença do evento a Presença que o Associado marcou como "pendente" e deixar a
Diretoria aprovar ou recusar ali mesmo.

Cenários:
- lista da reunião de 05/08 com "João Silva — pendente" e a Diretoria aprova: 1 Presença aprovada, 10 pontos no
  ranking
- a Diretoria recusa ali: 1 Presença recusada, 0 pontos

## REQ-045 Diretoria não duplica Presença [pronto]

Fonte: docs/member-login/requirements.md, Tela Lista de presença do evento, R45 (H5).
Implementado: sim (passo attendance/28, impressão d1629798a2fd)

Se o Associado já tiver Presença pendente ou aprovada naquele dia do Evento, então o sistema não deve deixar a
Diretoria lançar outra. Cada Associado tem no máximo uma Presença por dia do Evento.

Cenários:
- João com Presença pendente em 05/08, Diretoria tenta lançar: 1 Presença do João em 05/08
- João com Presença aprovada em 05/08, Diretoria tenta lançar: 1 Presença do João em 05/08

## REQ-046 Corrigir recusa por engano [pronto]

Fonte: docs/member-login/requirements.md, Tela Lista de presença do evento, R46 (H5).
Implementado: sim (passo attendance/29, impressão e014ea48d6d5)

O sistema deve mostrar a Presença recusada como "recusada" na Lista de presença do evento e deixar a Diretoria
mudá-la para aprovada.

Cenários:
- João aparece na foto de 05/08 e a Diretoria muda de "recusada" para "aprovada": 1 Presença aprovada, 10 pontos no
  ranking
