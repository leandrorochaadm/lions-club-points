# Enquete do evento

Origem: docs/member-login/requirements.md, v1.8, hash ece89726cb90

## REQ-052 Evento com Enquete aparece antes do dia [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R52 (H8).

Onde o Evento tiver Enquete, o sistema deve mostrá-lo na lista do Associado desde o cadastro, antes do dia dele, com a
faixa da Enquete (REQ-090). A Presença continua abrindo só no dia do Evento (REQ-019).

Cenários:
- jantar de 20/12 com Enquete e prazo 19/12 às 18h00 cadastrado em 01/12: em 02/12, 1 Evento com "Falta responder a
  enquete" e "Responda até 19/12 às 18h00"
- em 02/12, João tenta marcar Presença no jantar de 20/12: 0 Presenças
- reunião de 20/12 sem Enquete cadastrada em 01/12: em 02/12, 0 Eventos de 20/12 para marcar

## REQ-061 Abrir a Enquete [pronto]

Fonte: docs/member-login/requirements.md, Tela Responder enquete, R61 (H8).

O sistema deve abrir a Enquete pelo link que a Diretoria enviou ou pelo Evento na lista (REQ-052). Quando quem ainda
não entrou abrir o link, o sistema deve passar por Entrar e, depois de entrar, abrir direto a Enquete.

Cenários:
- João, sem ter entrado, abre o link do jantar de 20/12 e entra: abre a Enquete do jantar de 20/12
- João já entrou e abre o link: abre a Enquete do jantar de 20/12, 0 passagens por Entrar
- João não viu o link e abre o Evento na lista: abre a Enquete do jantar de 20/12

## REQ-062 Respostas Vou e Não vou [pronto]

Fonte: docs/member-login/requirements.md, Tela Responder enquete, R62 (H8).

O sistema deve oferecer só as respostas "Vou" e "Não vou". Com algum "Vou", o sistema deve exigir Pessoas que leva
junto, número inteiro, zero ou mais, sem limite. Se faltar a escolha, então o sistema deve avisar "Escolha se você
vai.". Se faltar o número com algum "Vou", então o sistema deve avisar "Informe quantas pessoas você leva. Se for
sozinho, deixe 0.".

Cenários:
- João responde "Vou" e leva 2: 3 pessoas na soma
- João responde "Vou" e leva 0: 1 pessoa na soma
- João responde "Vou" e leva 1: 2 pessoas na soma
- João responde "Vou" e leva 40: 41 pessoas na soma
- João responde "Vou" com o número em branco: 0 respostas salvas, aviso de quantas pessoas leva
- João responde "Não vou": 0 pessoas na soma, 0 números pedidos
- João envia sem escolher: 0 respostas salvas, aviso "Escolha se você vai."

## REQ-063 Prazo da enquete [pronto]

Fonte: docs/member-login/requirements.md, Tela Responder enquete, R63 (H8).

Enquanto não chegar a data e a hora do Prazo da enquete (REQ-058), no Horário do clube, o sistema deve deixar o
Associado responder e mudar a resposta, mostrando o prazo em destaque com data e hora. Quando chegar o prazo, o
sistema deve mostrar "Enquete encerrada." e o sistema não deve aceitar resposta do Associado. Ao enviar, o sistema
deve mostrar "Resposta enviada. Você pode mudar até" seguido da data e da hora do prazo.

Cenários:
- João responde "Vou, levo 2" na segunda e muda para "Não vou" na quinta, antes do prazo: 1 resposta, "Não vou"
- prazo 19/12 às 18h00, João responde às 17h58: 1 resposta aceita
- prazo 19/12 às 18h00, João responde às 17h59: 1 resposta aceita
- prazo 19/12 às 18h00, João responde às 18h00: 0 respostas aceitas, "Enquete encerrada."
- prazo 19/12 às 18h00, João responde às 18h01: 0 respostas aceitas, "Enquete encerrada."
- resposta enviada com prazo 19/12 às 18h00: "Resposta enviada. Você pode mudar até 19/12 às 18h00."

## REQ-064 Enquete de vários dias [pronto]

Fonte: docs/member-login/requirements.md, Tela Responder enquete, R64 (H8).

Onde o Evento durar mais de um dia, o sistema deve pedir "Vou" ou "Não vou" para cada dia, com um Prazo da enquete
só para todos os dias, e um só número de Pessoas que leva junto para o Evento inteiro.

Cenários:
- campanha de 20 a 22/12, João marca "Vou" no dia 21, "Não vou" nos dias 20 e 22, e leva 2: 1 resposta com 3 dias e
  2 pessoas junto
- prazo 18/12 às 20h00, João muda o dia 22 às 19h59 de 18/12: 1 resposta mudada
- prazo 18/12 às 20h00, João tenta mudar o dia 22 às 20h00 de 18/12: 0 mudanças, os 3 dias fechados

## REQ-065 Vou não é Presença [pronto]

Fonte: docs/member-login/requirements.md, Tela Responder enquete, R65 (H8).

O sistema não deve contar "Vou" como Presença. No dia do Evento, o Associado marca a Presença como em qualquer
Evento (REQ-022).

Cenários:
- João respondeu "Vou" e marca Presença em 20/12: 1 Presença pendente
- Pedro respondeu "Vou" e não foi nem marcou Presença: 0 Presenças, 0 pontos

## REQ-066 Enquete de Evento cancelado [pronto]

Fonte: docs/member-login/requirements.md, Tela Responder enquete, R66 (H8).

Se a Diretoria cancelar o Evento, então o sistema deve mostrar a Enquete como "Este evento foi cancelado." até o fim
do primeiro dia do Evento, sem aceitar resposta, e o sistema não deve mandar aviso no celular (ver REQ-032 e
REQ-053).

Cenários:
- João respondeu "Vou" no jantar de 20/12, cancelado em 15/12, e abre em 16/12: "Jantar de confraternização —
  Cancelado", 0 respostas aceitas
- jantar de 20/12 cancelado: 0 avisos no celular
- em 21/12: 0 Eventos do jantar na lista

## REQ-067 Total da Enquete [pronto]

Fonte: docs/member-login/requirements.md, Tela Resultado da enquete, R67 (H8).

O sistema deve mostrar à Diretoria o Total de pessoas do Evento inteiro (quem vai em algum dia, mais as Pessoas que
leva junto de cada um) e, em cada dia, a lista de quem vai e de quem não vai, em ordem alfabética, sem quantidade por
dia.

Cenários:
- jantar de 20/12, João vai e leva 2: Total de pessoas 3
- campanha de 20 a 22/12, João leva 2 e marca "Vou" nos dias 21 e 22: Total de pessoas 3; dias 21 e 22 "João Silva
  — vai", dia 20 "João Silva — não vai"
- jantar de 20/12, João vai e leva 2, Maria não vai: Total de pessoas 3

## REQ-068 Quem ainda não respondeu [pronto]

Fonte: docs/member-login/requirements.md, Tela Resultado da enquete, R68 (H8).

O sistema deve mostrar em "Sem resposta" todos os Associados do Clube que ainda não responderam, em ordem
alfabética, com os botões "Ligar" e "WhatsApp", que abrem a ligação ou a conversa no WhatsApp do Acesso. Onde o
Associado não tiver Acesso, o sistema deve mostrar só o nome, sem os botões. Quando todos responderem, o sistema deve
mostrar "Todos responderam.".

Cenários:
- em 19/12, Carlos sem resposta, com Acesso (69) 99999-0004: 1 nome com 2 botões
- Antônio sem celular e sem Acesso: 1 nome com 0 botões
- todos os 30 Associados responderam: 0 nomes, "Todos responderam."

## REQ-069 Diretoria marca a resposta [pronto]

Fonte: docs/member-login/requirements.md, Tela Resultado da enquete, R69 (H8).

O sistema deve deixar a Diretoria marcar a resposta de qualquer Associado do Clube, ao lado do nome: "Vou", com as
Pessoas que leva junto, ou "Não vou". A Diretoria também responde por si, e a resposta entra no Total de pessoas. O
sistema deve deixar a Diretoria marcar mesmo depois do Prazo da enquete.

Cenários:
- Diretoria marca "Vou" para o Antônio, sem acompanhante: 1 nome a menos em "Sem resposta", Total de pessoas +1
- Diretoria liga para o Carlos e marca "Não vou": 1 nome a menos em "Sem resposta", Total de pessoas +0
- presidente responde "Vou" e leva 1: Total de pessoas +2
- prazo 19/12 às 18h00, às 19h00 o Carlos liga e a Diretoria marca "Vou": 1 resposta aceita

## REQ-070 Enviar o link da Enquete [pronto]

Fonte: docs/member-login/requirements.md, Tela Resultado da enquete, R70 (H8).

O sistema deve deixar a Diretoria copiar ou compartilhar o link da Enquete.

Cenários:
- Diretoria toca em "Copiar link": 1 link da Enquete copiado
- Diretoria toca em "Enviar link" e escolhe o grupo do Clube: 1 link compartilhado

## REQ-090 Situação da Enquete no cartão do Evento [pronto]

Fonte: docs/member-login/requirements.md, Tela Eventos para marcar presença, R90 (H8).

Onde o Evento tiver Enquete, o sistema deve mostrar no cartão do Evento uma faixa larga (`PollStatusBanner`), que abre a
Enquete ao ser tocada (REQ-061), com a situação da Enquete para o Associado (`MemberPollStatus`), por ícone, cor e
frase. Enquanto o Associado não tiver respondido e o Prazo da enquete não tiver passado, o sistema deve mostrar "Falta
responder a enquete", em tom de alerta, com "Responda até" e o Prazo da enquete logo abaixo. Quando o Associado tiver
respondido, o sistema deve mostrar "Enquete respondida", em tom de sucesso, mesmo depois do Prazo da enquete. Se o
Prazo da enquete passou sem resposta do Associado, então o sistema deve mostrar "Enquete encerrada", em tom neutro.
Se o Evento foi cancelado, então o sistema deve mostrar a marca "Cancelado" no lugar da faixa (REQ-066).

Cenários:
- jantar de 20/12, prazo 19/12 às 18h00, sem resposta do João, às 17h59 de 19/12: 1 faixa "Falta responder a
  enquete", com "Responda até 19/12 às 18h00"
- mesmo jantar, sem resposta do João, às 18h00 de 19/12: 1 faixa "Enquete encerrada"
- mesmo jantar, sem resposta do João, às 18h01 de 19/12: 1 faixa "Enquete encerrada"
- João respondeu "Vou" em 10/12, às 18h01 de 19/12: 1 faixa "Enquete respondida"
- João toca na faixa do jantar de 20/12: abre 1 Enquete, a do jantar de 20/12
- reunião de 23/12 sem Enquete: 0 faixas de Enquete no cartão
