# Cadastro de evento

Origem: docs/member-login/requirements.md, v1.8, hash 25e98bb20c44

## REQ-073 Horário do clube nos prazos [pronto]

Fonte: docs/member-login/requirements.md, Horário dos prazos, R73 (H2, H4, H8).

O sistema deve contar todo prazo e todo horário no Horário do clube: o dia começa às 0h00 e termina às 23h59 nesse
horário. Vale para o dia em que a Presença abre (REQ-019), o Prazo para marcar (REQ-020, REQ-021), o Prazo da
enquete (REQ-063) e o aviso das 9h00 (REQ-039).

Cenários:
- Clube em Ji-Paraná (Rondônia), jantar com Prazo da enquete 19/12 às 18h00, resposta às 17h59 de Rondônia (18h59 em
  Brasília): 1 resposta aceita
- mesmo jantar, resposta às 18h00 de Rondônia: 0 respostas aceitas, "Enquete encerrada."
- reunião de 05/08, João marca às 23h59 de 04/08 no Horário do clube (0h59 de 05/08 em Brasília): 0 Presenças
- reunião de 05/08, João marca às 0h00 de 05/08 no Horário do clube: 1 Presença pendente
- reunião de 05/08, João marca às 23h59 de 04/09 no Horário do clube: 1 Presença pendente
- reunião de 05/08, às 0h00 de 05/09 no Horário do clube: 0 Eventos de 05/08 na lista
- pendências na manhã: aviso às 9h00 de Rondônia, 10h00 em Brasília

## REQ-051 Data de início e Data de fim [pronto]

Fonte: docs/member-login/requirements.md, Tela Cadastro de evento, R51 (H2).

O sistema deve pedir a Data de início e a Data de fim do Evento. No Evento de um dia só, as duas são iguais. Se a
Data de fim for antes da Data de início, então o sistema não deve salvar.

Cenários:
- campanha de 20/12 a 22/12: 3 dias do Evento, 1 Presença possível por dia
- reunião com início e fim em 05/08: 1 dia do Evento
- início 22/12 e fim 20/12: 0 Eventos salvos

## REQ-055 Campos do Cadastro de evento [pronto]

Fonte: docs/member-login/requirements.md, Tela Cadastro de evento, R55 (H2).

O sistema deve pedir Tipo de evento, nome, Pontos (vindos do Tipo de evento), causa global, "O que aconteceu?", Data
de início e Data de fim. O sistema não deve pedir horário no Evento.

Cenários:
- "Campanha do agasalho", tipo "Campanha" de 10 pontos, de 20 a 22/12: 1 Evento salvo com 10 pontos e sem horário

## REQ-056 Aviso de Evento repetido [pronto]

Fonte: docs/member-login/requirements.md, Tela Cadastro de evento, R56 (H7).

Se já existir outro Evento não cancelado do mesmo Tipo de evento em algum dos dias, então o sistema deve avisar "Já
existe um evento desse tipo neste dia" e o sistema só deve salvar se a Diretoria confirmar. Vale no cadastro, na
alteração da data ou do tipo e no atalho Nova reunião (REQ-060).

Cenários:
- "Reunião ordinária" de 05/08 cadastrada às 21h00, outra pessoa toca em "Nova reunião" com o mesmo tipo às 21h05 e
  desiste: 1 aviso, 1 Evento em 05/08
- duas reuniões do mesmo tipo no mesmo dia e a Diretoria confirma: 1 aviso, 2 Eventos em 05/08
- "Campanha" de 20 a 22/12 com outra "Campanha" já em 21/12: 1 aviso, 0 Eventos salvos sem confirmação
- muda a "Reunião ordinária" de 04/08 para 05/08, com outra "Reunião ordinária" em 05/08: 1 aviso, salva só se
  confirmar
- "Reunião ordinária" de 05/08 cancelada, nova "Reunião ordinária" em 05/08: 0 avisos, 1 Evento salvo
- "Campanha" em 05/08 e nova "Reunião ordinária" em 05/08: 0 avisos, 1 Evento salvo

## REQ-060 Atalho Nova reunião [pronto]

Fonte: docs/member-login/requirements.md, Tela Nova reunião, R60 (H7).

Quando a Diretoria tocar em "Nova reunião" no Ranking, o sistema deve abrir o Cadastro de evento com a Data de início
e a Data de fim de hoje, para a Diretoria escolher o Tipo de evento e salvar (REQ-055).

Quando a Diretoria salvar ou voltar do Cadastro de evento aberto por "Nova reunião", o sistema deve voltar ao Ranking,
sem abrir a lista de presença.

Enquanto o Evento estiver sendo salvo, o sistema não deve aceitar outro toque no botão de salvar.

Cenários:
- Diretoria toca em "Nova reunião" em 05/08: 1 Cadastro de evento aberto, Data de início 05/08 e Data de fim 05/08
- Diretoria escolhe "Reunião ordinária" e salva: 1 Evento de 05/08, volta ao Ranking, 0 listas de presença abertas
- Diretoria volta do Cadastro de evento sem salvar: 0 Eventos criados, volta ao Ranking
- toque duplo no botão de salvar: 1 Evento criado
- Antônio, sem celular, lançado pela Diretoria em 06/08 na reunião de 05/08: 1 Presença aprovada

## REQ-107 Nova reunião em ano encerrado [pronto]

Fonte: docs/member-login/requirements.md, Tela Nova reunião, R107 (H7).

Enquanto o ano mostrado no Ranking estiver encerrado (`YearStatus.isClosed`), o sistema deve mostrar o botão "Nova
reunião" desligado, com o texto "Ano encerrado", e não deve abrir o Cadastro de evento ao toque.

Quando o ano for reaberto depois de encerrado, o sistema deve voltar a mostrar o botão "Nova reunião" ligado.

Cenários:
- ano 2026/27 aberto: 1 botão "Nova reunião" ligado
- ano 2026/27 encerrado em 30/06/2027, Diretoria toca no botão: 1 botão "Ano encerrado" desligado, 0 Cadastros de
  evento abertos
- ano 2026/27 encerrado em 30/06/2027 e reaberto em 02/07/2027: 1 botão "Nova reunião" ligado

## REQ-057 Cancelar Evento [pronto]

Fonte: docs/member-login/requirements.md, Tela Cadastro de evento, R57 (H7).

Quando a Diretoria cancelar o Evento, o sistema deve mudar todas as Presenças pendentes ou aprovadas dele para
"cancelada", sem contar Pontos, e tirar o Evento da lista de Eventos (REQ-053) e das Aprovações pendentes (REQ-054).
A Presença recusada continua recusada.

Cenários:
- reunião de 12/08 de 10 pontos, 20 aprovadas e 5 pendentes, cancelada: 25 canceladas, 200 pontos a menos no ranking
- Presença do Carlos em 12/08 recusada e a reunião é cancelada: 1 Presença recusada, 0 canceladas do Carlos

## REQ-074 Confirmar o cancelamento [pronto]

Fonte: docs/member-login/requirements.md, Tela Cadastro de evento, R74 (H7).

Quando a Diretoria tocar em "Cancelar evento", o sistema deve pedir confirmação com "O cancelamento não pode ser
desfeito. Cancelar o evento?". O sistema não deve oferecer reativar Evento cancelado; para corrigir, a Diretoria
cadastra o Evento de novo.

Cenários:
- Diretoria toca em "Cancelar evento" na reunião de 12/08 e confirma: 1 Evento cancelado
- Diretoria toca em "Cancelar evento" e não confirma: 0 Eventos cancelados
- reunião de 12/08 cancelada por engano: 0 opções de reativar, a Diretoria cadastra 1 Evento novo em 12/08

## REQ-075 Data travada com Presenças [pronto]

Fonte: docs/member-login/requirements.md, Tela Cadastro de evento, R75 (H2).

Se o Evento já tiver alguma Presença, pendente, aprovada ou recusada, então o sistema não deve deixar mudar a Data de
início nem a Data de fim, e o sistema deve mostrar "Este evento já tem presenças. Para mudar a data, cancele e
cadastre de novo.".

Cenários:
- reunião de 05/08 com 20 Presenças, mudar para 06/08: 0 alterações, aviso de evento com presenças
- reunião de 05/08 com 1 Presença recusada, mudar para 06/08: 0 alterações, aviso de evento com presenças
- reunião de 05/08 com 0 Presenças, mudar para 06/08: 1 Evento salvo em 06/08

## REQ-053 Evento cancelado na lista do Associado [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R53 (H7, H8).

Se a Diretoria cancelar o Evento, então o sistema deve tirá-lo da lista do Associado. Onde o Evento tiver Enquete, o
sistema deve mantê-lo na lista marcado como "Cancelado" até o fim do primeiro dia dele, no Horário do clube (ver
REQ-066).

Cenários:
- reunião de 12/08, sem Enquete, cancelada em 10/08: 0 Eventos de 12/08 na lista do João em 10/08
- jantar de 20/12 com Enquete, cancelado em 15/12: em 16/12, 1 Evento "Cancelado" na lista
- jantar de 20/12 com Enquete cancelado: em 20/12, 1 Evento "Cancelado"; em 21/12, 0 Eventos
- campanha de 20 a 22/12 com Enquete cancelada: em 20/12, 1 Evento "Cancelado"; em 21/12, 0 Eventos

## REQ-058 Evento com Enquete e Prazo da enquete [pronto]

Fonte: docs/member-login/requirements.md, Tela Cadastro de evento, R58 (H8).

O sistema deve deixar a Diretoria escolher, no cadastro, se o Evento tem Enquete; sem essa escolha, o Evento não tem
Enquete. Com Enquete, o sistema deve exigir a data e a hora do Prazo da enquete, no Horário do clube, sem limite de
data. Se o Prazo da enquete ficar em branco, então o sistema deve avisar "Informe a data e a hora do prazo da
enquete." e o sistema não deve salvar. Ao salvar o Evento com Enquete, o sistema deve abrir o Resultado da enquete.

Cenários:
- jantar de 20/12 com Enquete e prazo 19/12 às 18h00: 1 Evento com Enquete, abre o Resultado da enquete
- jantar de 20/12 com Enquete e prazo em branco: 0 Eventos salvos, aviso do prazo da enquete
- jantar de 20/12 com Enquete e prazo 21/12 às 10h00, depois do Evento: 1 Evento salvo
- reunião ordinária de 05/08 sem Enquete: 1 Evento salvo, 0 Enquetes

## REQ-059 Mudar a data do Evento com Enquete [pronto]

Fonte: docs/member-login/requirements.md, Tela Cadastro de evento, R59 (H8).

Se a Diretoria mudar a data de um Evento com Enquete, então o sistema deve pedir um Prazo da enquete novo, apagar as
Respostas da enquete e recomeçar a Enquete.

Cenários:
- jantar de 20/12 com 30 respostas muda para 27/12 com prazo novo 26/12 às 18h00: 0 respostas, "Responda até 26/12
  às 18h00"
- jantar de 20/12 muda para 27/12 sem informar prazo novo: 0 alterações salvas, 30 respostas mantidas
