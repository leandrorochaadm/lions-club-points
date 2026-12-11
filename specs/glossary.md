# Glossário

Fonte dos termos: `docs/member-login/requirements.md`, v1.2, Parte 6. Nomes que já existem no código foram mantidos;
os outros são novos e seguem o padrão do projeto.

| Termo | No código | Definição |
|---|---|---|
| Associado | `Member` | Membro de um Clube, em um Clube só. Pode ter sido cadastrado pela Diretoria (só com o nome) ou ter feito o próprio Pedido de cadastro. |
| Nome e sobrenome | `Member.fullName` | Nome do Associado, único no Clube. Ver REQ-011. |
| Nome comparável | `Member.comparableName` | Nome sem diferença de maiúsculas, acentos e espaços a mais, usado para achar nome repetido. Ver REQ-011. |
| Clube | `Club` | O Lions Clube de uma cidade, com os Associados, a Diretoria, os Eventos e o ranking dele. |
| Cidade do clube | `Club.cityIbgeCode` | Código IBGE do município do Clube, usado para achar os Clubes da cidade. Ver REQ-008. |
| Horário do clube | `Club.timeZone` | Fuso horário da cidade do Clube, usado em todos os prazos. Ver REQ-073. |
| Diretoria | `ClubRole` | O presidente (`president`) e o secretário (`secretary`) do Clube. |
| Acesso | `MemberAccess` | WhatsApp e senha com que a pessoa entra no aplicativo. |
| WhatsApp | `MemberAccess.whatsApp` | Número com DDD; um Acesso por número. Ver REQ-012. |
| Política de senha | `PasswordPolicy` | Regras da senha do Acesso. Ver REQ-010. |
| Pedido de cadastro | `MembershipRequest` | Cadastro feito pela própria pessoa, que espera a decisão da Diretoria. |
| Situação do pedido | `MembershipRequestStatus` | `pending` (aguardando aprovação), `approved` (aprovado) ou `rejected` (recusado). |
| Link de acesso | `AccessLink` | Link que a Diretoria gera para o Associado criar ou refazer o Acesso. Ver REQ-047 e REQ-048. |
| Situação do link | `AccessLinkStatus` | `active` (ativo), `used` (usado), `expired` (vencido) ou `revoked` (cancelado). |
| Evento | `Activity` | Reunião, campanha ou atividade que a Diretoria cadastra; pode durar mais de um dia. |
| Tipo de evento | `ActivityType` | Reunião ordinária, campanha e os outros tipos do Clube. Define os Pontos. |
| Pontos | `Activity.points` | Valor do Evento, vindo do Tipo de evento. Cada Presença aprovada soma esses pontos. |
| Data de início | `Activity.startDate` | Primeiro dia do Evento, sem horário. Ver REQ-051. |
| Data de fim | `Activity.endDate` | Último dia do Evento, igual ou depois da Data de início. Ver REQ-051. |
| Dias do evento | `Activity.days` | Cada data da Data de início até a Data de fim. |
| Evento cancelado | `Activity.isCanceled` | Evento que a Diretoria cancelou; o cancelamento não volta. Ver REQ-057 e REQ-074. |
| Nova reunião | `RankingKeys.newMeetingButton` | Botão da Diretoria no Ranking que abre o Cadastro de evento com a data de hoje. Ver REQ-060. |
| Presença | `Attendance` | Registro de que o Associado esteve em um dia do Evento. |
| Dia da presença | `Attendance.day` | O dia do Evento a que a Presença se refere; no máximo uma Presença por Associado por dia. |
| Situação da presença | `AttendanceStatus` | `pending` (pendente), `approved` (aprovada), `rejected` (recusada) ou `canceled` (cancelada). Só a aprovada conta Pontos. |
| Prazo para marcar | `Activity.selfCheckInDeadline` | Último dia em que o Associado marca a própria Presença. Ver REQ-020. |
| Aprovações pendentes | `PendingApprovals` | Presenças pendentes e Pedidos de cadastro aguardando a Diretoria. Ver REQ-034. |
| Aviso de pendências | `ApprovalReminder` | Aviso no celular da Diretoria sobre as Aprovações pendentes. Ver REQ-039. |
| Enquete | `ActivityPoll` | Pergunta ligada ao Evento para saber antes quem vai e com quantas pessoas. Não conta Presença. |
| Prazo da enquete | `ActivityPoll.deadline` | Data e hora, no Horário do clube, até quando o Associado responde. Ver REQ-058 e REQ-063. |
| Resposta da enquete | `PollResponse` | Escolha de cada dia e Pessoas que leva junto, de um Associado. |
| Escolha do dia | `PollChoice` | `going` ("Vou") ou `notGoing` ("Não vou"). |
| Pessoas que leva junto | `PollResponse.guestCount` | Quantas pessoas o Associado leva além dele; inteiro, zero ou mais. Ver REQ-062. |
| Total de pessoas | `PollResult.totalPeople` | Soma de quem vai e de quem cada um leva, no Evento inteiro. Ver REQ-067. |
| CEP | `ZipCode` | Código postal usado só para achar a cidade; não fica guardado. Ver REQ-005. |
| Estado | `BrazilState` | Unidade da federação, com sigla e nome. Ver REQ-103. |
| Cidade | `City` | Município, identificado pelo código IBGE (`City.ibgeCode`). Ver REQ-104. |
| Vizinhança no ranking | `RankingNeighborhood` | Distância em Pontos do Associado logado para quem está logo acima e logo abaixo, sem nomes, mostrada no Cartão Você (`RankingYouCard`). Ver REQ-076 a REQ-079. |
| Sequência de reuniões | `MeetingStreak` | Eventos seguidos, de Tipo que conta na sequência, com Presença aprovada do Associado. Ver REQ-081. |
| Conta na sequência | `ActivityType.countsForStreak` | Marca do Tipo de evento que faz os Eventos dele entrarem na Sequência de reuniões. Ver REQ-082. |
