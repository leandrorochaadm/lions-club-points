# Situação dos requisitos

Gerado pelo `gen_plans.py` e pelo `run_plans.py` a partir de `requirements-status.json`; não edite.

| Situação | Requisitos |
|---|---:|
| feito | 1 |
| em parte | 7 |
| planejado | 20 |
| esperando | 0 |
| sem plano | 49 |

## activities

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-073 | Horário do clube nos prazos | sem plano | — | — |
| REQ-051 | Data de início e Data de fim | sem plano | — | — |
| REQ-055 | Campos do Cadastro de evento | sem plano | — | — |
| REQ-056 | Aviso de Evento repetido | sem plano | — | — |
| REQ-060 | Atalho Nova reunião | sem plano | — | — |
| REQ-057 | Cancelar Evento | sem plano | — | — |
| REQ-074 | Confirmar o cancelamento | sem plano | — | — |
| REQ-075 | Data travada com Presenças | sem plano | — | — |
| REQ-053 | Evento cancelado na lista do Associado | sem plano | — | — |
| REQ-058 | Evento com Enquete e Prazo da enquete | sem plano | — | — |
| REQ-059 | Mudar a data do Evento com Enquete | sem plano | — | — |

## activity_poll

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-052 | Evento com Enquete aparece antes do dia | sem plano | — | — |
| REQ-061 | Abrir a Enquete | sem plano | — | — |
| REQ-062 | Respostas Vou e Não vou | sem plano | — | — |
| REQ-063 | Prazo da enquete | sem plano | — | — |
| REQ-064 | Enquete de vários dias | sem plano | — | — |
| REQ-065 | Vou não é Presença | sem plano | — | — |
| REQ-066 | Enquete de Evento cancelado | sem plano | — | — |
| REQ-067 | Total da Enquete | sem plano | — | — |
| REQ-068 | Quem ainda não respondeu | sem plano | — | — |
| REQ-069 | Diretoria marca a resposta | sem plano | — | — |
| REQ-070 | Enviar o link da Enquete | sem plano | — | — |

## approval_notices

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-038 | Número de Aprovações pendentes | sem plano | — | — |
| REQ-039 | Aviso de pendências no celular da Diretoria | sem plano | — | — |
| REQ-040 | Passo a passo no iPhone | sem plano | — | — |

## attendance

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-018 | Eventos do Clube para o Associado | sem plano | — | — |
| REQ-019 | Presença só a partir do dia do Evento | sem plano | — | — |
| REQ-020 | Prazo para marcar a Presença | sem plano | — | — |
| REQ-021 | Evento de vários dias | sem plano | — | — |
| REQ-022 | Presença marcada fica pendente | sem plano | — | — |
| REQ-023 | Desfazer Presença pendente | sem plano | — | — |
| REQ-024 | Uma Presença por dia do Evento | sem plano | — | — |
| REQ-025 | Presença recusada não volta | sem plano | — | — |
| REQ-026 | Situação da Presença no Evento | sem plano | — | — |
| REQ-027 | Minhas presenças | sem plano | — | — |
| REQ-028 | Filtro por situação | sem plano | — | — |
| REQ-029 | Dados de cada Presença | sem plano | — | — |
| REQ-030 | Desfazer em Minhas presenças | sem plano | — | — |
| REQ-031 | Ranking e extrato só com aprovadas | sem plano | — | — |
| REQ-032 | Sem aviso no celular ao Associado | sem plano | — | — |
| REQ-034 | Lista de Aprovações pendentes | sem plano | — | — |
| REQ-035 | Aprovar várias Presenças | sem plano | — | — |
| REQ-036 | Recusar Presença | sem plano | — | — |
| REQ-054 | Evento cancelado sai das Aprovações pendentes | sem plano | — | — |
| REQ-042 | Diretoria lança Presença aprovada | sem plano | — | — |
| REQ-043 | Diretoria lança depois do Prazo para marcar | sem plano | — | — |
| REQ-044 | Pendente na Lista de presença do evento | sem plano | — | — |
| REQ-045 | Diretoria não duplica Presença | sem plano | — | — |
| REQ-046 | Corrigir recusa por engano | sem plano | — | — |

## club_lookup

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-005 | Cidade pelo CEP | em parte | club_lookup/01 ✅ | `member_access`: envio do Pedido de cadastro (`MembershipRequest`, REQ-010/REQ-013) para o cenário "pedido enviado depois de informar o CEP: 0 CEPs guardados" |
| REQ-006 | Estado e Cidade nas listas | em parte | club_lookup/02 ✅ | `member_access`: botão "Enviar cadastro" e o Pedido de cadastro, para o cenário "envia sem escolher a Cidade: 0 pedidos" |
| REQ-007 | CEP não encontrado | em parte | club_lookup/03 ✅ | `zip_code_api`: as 2 listas de Estado e Cidade do IBGE (REQ-103/REQ-104, rascunho) para escolher "Rondônia" e "Ji-Paraná" depois do aviso (o aviso fica no passo 03) |
| REQ-008 | Clubes da Cidade | em parte | club_lookup/04 ✅, club_lookup/05 ✅ | `member_access`: botão "Enviar cadastro" e o Pedido de cadastro, para o cenário "envia sem escolher o Clube: 0 pedidos" (o aviso fica no passo 05) |
| REQ-009 | Cidade sem Clube | feito | club_lookup/06 ✅ | — |

## member_access

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-001 | Entrar com WhatsApp e senha | planejado | member_access/09, member_access/10 | `activity_poll`: tela da Enquete (`ActivityPoll`, REQ-061) para o cenário "chegou pelo link da Enquete do jantar de 20/12 e entra: abre a Enquete" |
| REQ-072 | Diretoria entra com WhatsApp | planejado | member_access/24 | — |
| REQ-002 | Pedido de cadastro aguardando aprovação | planejado | member_access/12 | — |
| REQ-003 | Pedido de cadastro recusado | planejado | member_access/13 | — |
| REQ-004 | WhatsApp ou senha não conferem | planejado | member_access/11 | — |
| REQ-010 | Dados do Pedido de cadastro | em parte | member_access/01 ✅, member_access/02 | — |
| REQ-011 | Nome repetido no Clube | planejado | member_access/03 | — |
| REQ-012 | Um Acesso por WhatsApp | planejado | member_access/06 | — |
| REQ-013 | Pedido de cadastro aguarda a Diretoria | planejado | member_access/07 | `attendance`: Presença marcada pelo Associado (`Attendance`/`AttendanceStatus`, REQ-022) para o cenário "João entra e marca Presença" depois da aprovação |
| REQ-014 | Novo pedido depois da recusa | planejado | member_access/08 | — |
| REQ-037 | Diretoria decide o Pedido de cadastro | planejado | member_access/04, member_access/05 | — |
| REQ-015 | Criar o Acesso pelo Link de acesso | planejado | member_access/16, member_access/17 | `attendance`: tela Eventos para marcar presença (REQ-018) como destino depois de salvar o Acesso (até lá, a tela inicial do passo 10) |
| REQ-016 | Senha esquecida e troca de número | planejado | member_access/21 | — |
| REQ-017 | Link de acesso que não vale mais | planejado | member_access/20 | — |
| REQ-047 | Gerar Link de acesso | planejado | member_access/14, member_access/15 | — |
| REQ-048 | Validade do Link de acesso | planejado | member_access/18 | — |
| REQ-049 | Cancelar Link de acesso | planejado | member_access/19 | — |
| REQ-050 | Ver quem usou o link e tirar o Acesso | planejado | member_access/22 | `attendance`: Situação da presença (`AttendanceStatus.pending`, REQ-022) e o autor da Presença marcada pelo Associado para desfazer as Presenças pendentes do Acesso tirado ("2 pendentes → 0, a aprovada de 05/08 continua") |
| REQ-033 | Apagar o próprio Acesso | planejado | member_access/23 | `attendance`: Situação da presença (`AttendanceStatus.pending`, REQ-022/REQ-023) para desfazer as Presenças pendentes ao apagar o Acesso ("1 Presença pendente → 0 pendentes") |
| REQ-041 | Quem vê o WhatsApp do Associado | planejado | member_access/25 | — |
| REQ-071 | Links abrem no aplicativo instalado | planejado | member_access/26 | `activity_poll`: link da Enquete (REQ-070) e a tela da Enquete (REQ-061) para os três cenários do jantar de 20/12 |

## zip_code_api

| Requisito | Título | Situação | Passos | Esperando |
|---|---|---|---|---|
| REQ-101 | ViaCEP — CEP encontrado | em parte | zip_code_api/01 ✅ | `club_lookup`: tela Criar cadastro com o campo de CEP que mostra o aviso de CEP não encontrado quando o CEP não tem 8 dígitos (a consulta e a falha `ZipCodeNotFound` ficam no passo 01) |
| REQ-102 | ViaCEP — CEP não encontrado ou falha | em parte | zip_code_api/02 ✅ | `club_lookup`: tela Criar cadastro com o aviso de CEP não encontrado (REQ-007) e as 2 listas de Estado e Cidade para escolher (a falha `ZipCodeNotFound` fica no passo 02) |
