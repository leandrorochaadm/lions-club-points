# Situação dos requisitos

Gerado pelo `gen_plans.py` e pelo `run_plans.py` a partir de `requirements-status.json`; não edite.

| Situação | Requisitos |
|---|---:|
| feito | 57 |
| em parte | 18 |
| planejado | 12 |
| esperando | 2 |
| sem plano | 0 |

## activities

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-073 | Horário do clube nos prazos | em parte | activities/01 ✅ | `approval_notices`: Aviso de pendências (`ApprovalReminder`, REQ-039) para o cenário "aviso às 9h00 de Rondônia, 10h00 em Brasília" |
| REQ-051 | Data de início e Data de fim | em parte | activities/02 ✅, activities/03 ✅, activities/04 ✅, activities/05 ✅ | `attendance`: Dia da presença (`Attendance.day`, REQ-021/REQ-024) para "1 Presença possível por dia" na campanha de 20/12 a 22/12 (os 3 dias do Evento ficam nos passos 02-05) |
| REQ-055 | Campos do Cadastro de evento | feito | activities/06 ✅ | — |
| REQ-056 | Aviso de Evento repetido | feito | activities/08 ✅ | — |
| REQ-060 | Atalho Nova reunião | em parte | activities/07 ✅ | `attendance`: Presença aprovada lançada pela Diretoria (`AttendanceStatus.approved`, REQ-042) para o cenário "Antônio, sem celular, lançado em 06/08 na reunião de 05/08: 1 Presença aprovada" |
| REQ-057 | Cancelar Evento | esperando | — | `attendance`: Situação da presença (`AttendanceStatus` com `pending`/`approved`/`rejected`/`canceled`, REQ-022/REQ-036) para mudar as Presenças do Evento cancelado para "cancelada" e manter a recusada, e as listas de Eventos do Associado (REQ-018) e de Aprovações pendentes de Presenças (REQ-034/REQ-054) de onde o Evento sai |
| REQ-074 | Confirmar o cancelamento | feito | activities/10 ✅ | — |
| REQ-075 | Data travada com Presenças | em parte | activities/09 ✅ | `attendance`: Presença recusada (`AttendanceStatus.rejected`, REQ-036) para o cenário "reunião de 05/08 com 1 Presença recusada, mudar para 06/08: 0 alterações" (a trava conta qualquer Presença e fica no passo 09) |
| REQ-053 | Evento cancelado na lista do Associado | esperando | — | `activity_poll`: Evento com Enquete na lista do Associado (REQ-052/REQ-066) para mantê-lo marcado "Cancelado" até o fim do primeiro dia |
| REQ-058 | Evento com Enquete e Prazo da enquete | em parte | activities/11 ✅, activities/12 ✅ | `activity_poll`: tela Resultado da enquete (REQ-067) para abri-la depois de salvar o Evento com Enquete (até lá, o formulário volta como hoje) |
| REQ-059 | Mudar a data do Evento com Enquete | em parte | activities/13 ✅ | `activity_poll`: Respostas da enquete (`PollResponse`, REQ-062) para apagá-las ao mudar a data ("30 respostas → 0", "30 respostas mantidas") e a tela da Enquete do Associado (REQ-052/REQ-063) para "Responda até 26/12 às 18h00" |

## activity_poll

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-052 | Evento com Enquete aparece antes do dia | feito | activity_poll/01 ✅, activity_poll/02 ✅ | — |
| REQ-061 | Abrir a Enquete | feito | activity_poll/03 ✅ | — |
| REQ-062 | Respostas Vou e Não vou | feito | activity_poll/04 ✅, activity_poll/05 ✅, activity_poll/06 ✅ | — |
| REQ-063 | Prazo da enquete | feito | activity_poll/07 ✅ | — |
| REQ-064 | Enquete de vários dias | feito | activity_poll/08 ✅ | — |
| REQ-065 | Vou não é Presença | feito | activity_poll/09 ✅ | — |
| REQ-066 | Enquete de Evento cancelado | feito | activity_poll/10 ✅, activity_poll/11 ✅ | — |
| REQ-067 | Total da Enquete | feito | activity_poll/12 ✅, activity_poll/13 ✅, activity_poll/14 ✅ | — |
| REQ-068 | Quem ainda não respondeu | feito | activity_poll/15 ✅, activity_poll/16 ✅ | — |
| REQ-069 | Diretoria marca a resposta | feito | activity_poll/17 ✅, activity_poll/18 ✅ | — |
| REQ-070 | Enviar o link da Enquete | feito | activity_poll/19 ✅ | — |

## approval_notices

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-038 | Número de Aprovações pendentes | feito | approval_notices/01 ✅ | — |
| REQ-039 | Aviso de pendências no celular da Diretoria | feito | approval_notices/03 ✅, approval_notices/04 ✅, approval_notices/05 ✅, approval_notices/06 ✅ | — |
| REQ-040 | Passo a passo no iPhone | feito | approval_notices/02 ✅ | — |

## attendance

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-018 | Eventos do Clube para o Associado | feito | attendance/01 ✅, attendance/02 ✅ | — |
| REQ-019 | Presença só a partir do dia do Evento | feito | attendance/05 ✅ | — |
| REQ-020 | Prazo para marcar a Presença | feito | attendance/06 ✅ | — |
| REQ-021 | Evento de vários dias | feito | attendance/07 ✅, attendance/08 ✅ | — |
| REQ-022 | Presença marcada fica pendente | feito | attendance/03 ✅, attendance/04 ✅ | — |
| REQ-023 | Desfazer Presença pendente | feito | attendance/09 ✅ | — |
| REQ-024 | Uma Presença por dia do Evento | feito | attendance/10 ✅ | — |
| REQ-025 | Presença recusada não volta | feito | attendance/11 ✅ | — |
| REQ-026 | Situação da Presença no Evento | feito | attendance/12 ✅ | — |
| REQ-027 | Minhas presenças | feito | attendance/13 ✅, attendance/14 ✅ | — |
| REQ-028 | Filtro por situação | feito | attendance/15 ✅ | — |
| REQ-029 | Dados de cada Presença | feito | attendance/16 ✅ | — |
| REQ-030 | Desfazer em Minhas presenças | feito | attendance/17 ✅ | — |
| REQ-031 | Ranking e extrato só com aprovadas | feito | attendance/18 ✅ | — |
| REQ-032 | Sem aviso no celular ao Associado | feito | attendance/23 ✅ | — |
| REQ-034 | Lista de Aprovações pendentes | feito | attendance/19 ✅, attendance/20 ✅ | — |
| REQ-035 | Aprovar várias Presenças | feito | attendance/21 ✅ | — |
| REQ-036 | Recusar Presença | feito | attendance/22 ✅ | — |
| REQ-054 | Evento cancelado sai das Aprovações pendentes | feito | attendance/24 ✅ | — |
| REQ-042 | Diretoria lança Presença aprovada | feito | attendance/25 ✅ | — |
| REQ-043 | Diretoria lança depois do Prazo para marcar | feito | attendance/26 ✅ | — |
| REQ-044 | Pendente na Lista de presença do evento | feito | attendance/27 ✅ | — |
| REQ-045 | Diretoria não duplica Presença | feito | attendance/28 ✅ | — |
| REQ-046 | Corrigir recusa por engano | feito | attendance/29 ✅ | — |

## club_lookup

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-005 | Cidade pelo CEP | em parte | club_lookup/01 ✅ | `member_access`: envio do Pedido de cadastro (`MembershipRequest`, REQ-010/REQ-013) para o cenário "pedido enviado depois de informar o CEP: 0 CEPs guardados" |
| REQ-006 | Estado e Cidade nas listas | em parte | club_lookup/02 ✅ | `member_access`: botão "Enviar cadastro" e o Pedido de cadastro, para o cenário "envia sem escolher a Cidade: 0 pedidos" |
| REQ-007 | CEP não encontrado | em parte | club_lookup/03 ✅ | `zip_code_api`: as 2 listas de Estado e Cidade do IBGE (REQ-103/REQ-104, rascunho) para escolher "Rondônia" e "Ji-Paraná" depois do aviso (o aviso fica no passo 03) |
| REQ-008 | Clubes da Cidade | em parte | club_lookup/04 ✅, club_lookup/05 ✅ | `member_access`: botão "Enviar cadastro" e o Pedido de cadastro, para o cenário "envia sem escolher o Clube: 0 pedidos" (o aviso fica no passo 05) |
| REQ-009 | Cidade sem Clube | feito | club_lookup/06 ✅ | — |

## gamification

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-076 | Cartão Você no ranking | planejado | gamification/01 | — |
| REQ-077 | Quanto falta para passar quem está acima | planejado | gamification/02 | — |
| REQ-078 | Aviso sobre quem está abaixo | planejado | gamification/03 | — |
| REQ-079 | Primeiro lugar e empate | planejado | gamification/04 | — |
| REQ-080 | Comemoração da Presença aprovada | planejado | gamification/09, gamification/10 | — |
| REQ-081 | Sequência de reuniões | planejado | gamification/07, gamification/08 | — |
| REQ-082 | Tipo de evento que conta na sequência | planejado | gamification/05, gamification/06 | — |
| REQ-083 | Associados esperando a aprovação | planejado | gamification/11 | — |
| REQ-084 | Comemoração da fila zerada | planejado | gamification/12 | — |
| REQ-085 | Resposta da Enquete na conferência | planejado | gamification/13 | — |
| REQ-086 | Associado vê a espera e fala com a Diretoria | planejado | gamification/15, gamification/16 | — |
| REQ-087 | WhatsApp da Diretoria para os Associados do Clube | planejado | gamification/14 | — |

## member_access

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-001 | Entrar com WhatsApp e senha | em parte | member_access/09 ✅, member_access/10 ✅ | `activity_poll`: tela da Enquete (`ActivityPoll`, REQ-061) para o cenário "chegou pelo link da Enquete do jantar de 20/12 e entra: abre a Enquete" |
| REQ-072 | Diretoria entra com WhatsApp | feito | member_access/24 ✅ | — |
| REQ-002 | Pedido de cadastro aguardando aprovação | feito | member_access/12 ✅ | — |
| REQ-003 | Pedido de cadastro recusado | feito | member_access/13 ✅ | — |
| REQ-004 | WhatsApp ou senha não conferem | feito | member_access/11 ✅ | — |
| REQ-010 | Dados do Pedido de cadastro | feito | member_access/01 ✅, member_access/02 ✅ | — |
| REQ-011 | Nome repetido no Clube | feito | member_access/03 ✅ | — |
| REQ-012 | Um Acesso por WhatsApp | feito | member_access/06 ✅ | — |
| REQ-013 | Pedido de cadastro aguarda a Diretoria | em parte | member_access/07 ✅ | `attendance`: Presença marcada pelo Associado (`Attendance`/`AttendanceStatus`, REQ-022) para o cenário "João entra e marca Presença" depois da aprovação |
| REQ-014 | Novo pedido depois da recusa | feito | member_access/08 ✅ | — |
| REQ-037 | Diretoria decide o Pedido de cadastro | feito | member_access/04 ✅, member_access/05 ✅ | — |
| REQ-015 | Criar o Acesso pelo Link de acesso | em parte | member_access/16 ✅, member_access/17 ✅ | `attendance`: tela Eventos para marcar presença (REQ-018) como destino depois de salvar o Acesso (até lá, a tela inicial do passo 10) |
| REQ-016 | Senha esquecida e troca de número | feito | member_access/21 ✅ | — |
| REQ-017 | Link de acesso que não vale mais | feito | member_access/20 ✅ | — |
| REQ-047 | Gerar Link de acesso | feito | member_access/14 ✅, member_access/15 ✅ | — |
| REQ-048 | Validade do Link de acesso | feito | member_access/18 ✅ | — |
| REQ-049 | Cancelar Link de acesso | feito | member_access/19 ✅ | — |
| REQ-050 | Ver quem usou o link e tirar o Acesso | em parte | member_access/22 ✅ | `attendance`: Situação da presença (`AttendanceStatus.pending`, REQ-022) e o autor da Presença marcada pelo Associado para desfazer as Presenças pendentes do Acesso tirado ("2 pendentes → 0, a aprovada de 05/08 continua") |
| REQ-033 | Apagar o próprio Acesso | em parte | member_access/23 ✅ | `attendance`: Situação da presença (`AttendanceStatus.pending`, REQ-022/REQ-023) para desfazer as Presenças pendentes ao apagar o Acesso ("1 Presença pendente → 0 pendentes") |
| REQ-041 | Quem vê o WhatsApp do Associado | feito | member_access/25 ✅ | — |
| REQ-071 | Links abrem no aplicativo instalado | em parte | member_access/26 ✅ | `activity_poll`: link da Enquete (REQ-070) e a tela da Enquete (REQ-061) para os três cenários do jantar de 20/12 |

## zip_code_api

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-101 | ViaCEP — CEP encontrado | em parte | zip_code_api/01 ✅ | `club_lookup`: tela Criar cadastro com o campo de CEP que mostra o aviso de CEP não encontrado quando o CEP não tem 8 dígitos (a consulta e a falha `ZipCodeNotFound` ficam no passo 01) |
| REQ-102 | ViaCEP — CEP não encontrado ou falha | em parte | zip_code_api/02 ✅ | `club_lookup`: tela Criar cadastro com o aviso de CEP não encontrado (REQ-007) e as 2 listas de Estado e Cidade para escolher (a falha `ZipCodeNotFound` fica no passo 02) |
