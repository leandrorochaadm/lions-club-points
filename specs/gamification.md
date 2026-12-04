# Gamificação

Origem: docs/member-login/requirements.md, v1.3, hash e6623565b2d8

## REQ-076 Cartão Você no ranking [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: Cartão Você, comemoração e sequência, R76.
Implementado: não

Quando o Associado logado abrir o Ranking do ano atual e estiver entre os que concorrem nele, o sistema deve mostrar no
topo o Cartão Você, com a posição dele, a Vizinhança no ranking (REQ-077 a REQ-079) e a Sequência de reuniões (REQ-081).
O Cartão Você mostra só pontos e posições, nunca o nome de outro Associado.

O sistema deve mostrar o Cartão Você, a Sequência de reuniões (REQ-081) e a Comemoração (REQ-080) só ao próprio
Associado logado: nem outro Associado nem a Diretoria veem as de outra pessoa.

O sistema não deve mostrar o Cartão Você ao Associado que não concorre no ano (Diretoria do ano), em ano passado, a
quem abriu o ranking pelo link do Clube sem entrar, nem quando o ranking não tem posições a exibir.

Cenários:
- João logado, 3º no ranking do ano atual: 1 Cartão Você com "3º lugar"
- João logado abre o ranking do ano passado: 0 Cartões Você
- presidente do ano logado abre o ranking: 0 Cartões Você
- pessoa sem login abre o ranking pelo link do Clube: 0 Cartões Você
- ano atual sem nenhuma participação lançada: 0 Cartões Você
- Maria logada abre o ranking, com João em 3º: 1 Cartão Você, com a posição da Maria, e 0 com a posição do João
- secretário logado abre o extrato do João: 0 Sequências de reuniões

## REQ-077 Quanto falta para passar quem está acima [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: Cartão Você, comemoração e sequência, R77.
Implementado: não

Enquanto houver no ranking uma posição melhor que a do Associado e ele não estiver empatado (REQ-079), o sistema deve
mostrar no Cartão Você "Faltam X pontos para você subir de posição", em que X é os Pontos de quem está logo acima menos
os Pontos dele, mais 1. O desempate por participações não entra na conta. Com X igual a 1, a frase fica no singular:
"Falta 1 ponto para você subir de posição".

Cenários:
- acima com 40 pontos, João com 32: "Faltam 9 pontos para você subir de posição"
- acima com 33 pontos, João com 32: "Faltam 2 pontos para você subir de posição"
- acima com 32 pontos e mais participações, João com 32 (posições diferentes): "Falta 1 ponto para você subir de
  posição"
- João em 1º sozinho: 0 frases de subir de posição (ver REQ-079)

## REQ-078 Aviso sobre quem está abaixo [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: Cartão Você, comemoração e sequência, R78.
Implementado: não

Enquanto houver no ranking uma posição pior que a do Associado e ele não estiver em 1º lugar sozinho (REQ-079), o
sistema deve mostrar no Cartão Você "Faltam X pontos para alguém te passar", em que X é os Pontos dele menos os Pontos
de quem está logo abaixo, mais 1. Com X igual a 1, a frase fica no singular: "Falta 1 ponto para alguém te passar".
Quem está na última posição não recebe esse aviso.

Cenários:
- João com 32 pontos, abaixo com 25: "Faltam 8 pontos para alguém te passar"
- João com 32 pontos, abaixo com 31: "Faltam 2 pontos para alguém te passar"
- João com 32 pontos e mais participações, abaixo com 32 (posições diferentes): "Falta 1 ponto para alguém te passar"
- João na última posição: 0 avisos

## REQ-079 Primeiro lugar e empate [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: Cartão Você, comemoração e sequência, R79.
Implementado: não

Enquanto o Associado estiver em 1º lugar sem ninguém na mesma posição, o sistema deve mostrar no Cartão Você só "Você tem
X pontos de vantagem", em que X é os Pontos dele menos os Pontos do 2º colocado. Com X igual a 1: "Você tem 1 ponto de
vantagem". Com X igual a 0 (passou pelo desempate): "Você está na frente pelo número de participações".

Enquanto outro Associado estiver na mesma posição que ele, o sistema deve mostrar "Você está empatado. 1 ponto e você
passa." no lugar da frase de subir de posição (REQ-077). O aviso sobre quem está abaixo (REQ-078) continua.

Cenários:
- João em 1º com 50 pontos, 2º com 42: "Você tem 8 pontos de vantagem", 0 avisos de quem está abaixo
- João em 1º com 43 pontos, 2º com 42: "Você tem 1 ponto de vantagem"
- João em 1º com 42 pontos e mais participações, 2º com 42: 0 pontos de vantagem, "Você está na frente pelo número de
  participações"
- João e Maria em 1º com 42 pontos, 3º com 30: "Você está empatado. 1 ponto e você passa." e "Faltam 13 pontos para
  alguém te passar"
- João e Maria em 3º com 20 pontos, 2º com 25, ninguém abaixo: "Você está empatado. 1 ponto e você passa.", 0 frases de
  subir de posição, 0 avisos
- todos os Associados com 0 pontos: "Você está empatado. 1 ponto e você passa.", 0 avisos

## REQ-080 Comemoração da Presença aprovada [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: Cartão Você, comemoração e sequência, R80.
Implementado: não

Quando o Associado abrir o aplicativo, ou voltar a ele, e houver Presenças aprovadas dele que ele ainda não viu naquele
aparelho, o sistema deve comemorar uma vez (`ApprovalCelebration`): confete leve, os Pontos somados subindo na tela ("+X pontos") e uma vibração curta. Várias
aprovações juntas viram uma comemoração só, com a soma. Conta também a Presença que a Diretoria lançou já aprovada
(REQ-042). Depois de comemorar, o sistema guarda no aparelho, separado por Associado, que aquelas Presenças foram vistas.

Quando o Associado entrar pela primeira vez naquele aparelho, o sistema deve marcar como vistas todas as Presenças
aprovadas dele, sem comemorar.

Enquanto o aparelho estiver com "reduzir movimento" ligado, o sistema deve mostrar "+X pontos" sem confete e sem
deslocamento na tela, com os Pontos subindo no lugar numa contagem curta; a vibração continua.

Se a Presença estiver recusada, cancelada ou pendente, então o sistema não deve comemorá-la.

Cenários:
- Presença de 10 pontos aprovada, João abre o aplicativo: 1 comemoração com "+10 pontos"
- duas Presenças aprovadas, de 10 e 5 pontos, João abre o aplicativo: 1 comemoração com "+15 pontos"
- João fecha e abre de novo o aplicativo no mesmo aparelho: 0 comemorações
- João abre o aplicativo em outro aparelho, onde já tinha entrado antes: 1 comemoração com "+10 pontos"
- primeira abertura no aparelho, com 3 Presenças aprovadas: 0 comemorações
- Maria entra pela primeira vez no aparelho do João, com 3 Presenças aprovadas: 0 comemorações
- app aberto em segundo plano, Diretoria aprova Presença de 10 pontos, João volta ao app: 1 comemoração com "+10 pontos"
- João sai e Maria entra no mesmo aparelho, com Presença do João de 10 pontos aprovada e não vista: 0 comemorações com
  "+10 pontos"
- Presença recusada: 0 comemorações
- "reduzir movimento" ligado, Presença de 10 pontos aprovada: "+10 pontos" com contagem curta, 0 confetes, 1 vibração

## REQ-081 Sequência de reuniões [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: Cartão Você, comemoração e sequência, R81.
Implementado: não

O sistema deve mostrar no Cartão Você (REQ-076) a Sequência de reuniões: quantos Eventos seguidos, do mais recente para
trás, com Tipo de evento marcado como Conta na sequência (REQ-082), o Associado tem Presença aprovada em pelo menos um
dia. A frase é "X reuniões seguidas" ("1 reunião seguida" no singular). Com 0, o sistema não mostra a frase.

Onde o Evento tiver vários dias, o sistema deve contá-lo quando ao menos um dia estiver aprovado, mesmo que outro dia
dele esteja recusado ou pendente.

Se o Evento estiver cancelado, se a Presença do Associado nele estiver pendente, ou se ele não tiver Presença do
Associado e o Prazo para marcar ainda não venceu, então o sistema deve pular o Evento, sem quebrar a sequência.

Se o Evento tiver Presença recusada, ou não tiver Presença do Associado com o Prazo para marcar vencido, então o sistema
deve parar a contagem nele.

O sistema deve manter a sequência na virada do ano, sem voltar a zero.

Cenários:
- reuniões de 05/08, 12/08 e 19/08 aprovadas: "3 reuniões seguidas"
- 05/08 aprovada, 12/08 cancelada, 19/08 aprovada: "2 reuniões seguidas"
- 05/08 e 12/08 aprovadas, 19/08 pendente: "2 reuniões seguidas"
- 05/08 e 12/08 aprovadas, 19/08 sem Presença e com o Prazo para marcar ainda aberto: "2 reuniões seguidas"
- 05/08 aprovada, 12/08 sem Presença e com o prazo vencido, 19/08 aprovada: "1 reunião seguida"
- 05/08 e 12/08 aprovadas, 19/08 recusada: 0 frases
- 05/08 e 12/08 aprovadas e Campanha de 15/08 sem Presença, Tipo sem a marca: "2 reuniões seguidas"
- reunião de 24/06 e de 01/07 aprovadas (virada do ano): "2 reuniões seguidas"
- 05/08 aprovada e reunião de 2 dias em 12/08 e 13/08, com 12/08 aprovado e 13/08 recusado: "2 reuniões seguidas"
- 05/08 aprovada e reunião de 2 dias em 12/08 e 13/08, com 12/08 pendente e 13/08 recusado: 0 frases

## REQ-082 Tipo de evento que conta na sequência [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: Cartão Você, comemoração e sequência, R82.
Implementado: não

O sistema deve deixar a Diretoria marcar ou desmarcar, em cada Tipo de evento, a opção Conta na sequência. O Tipo
"Reunião ordinária" com que todo Clube nasce deve vir marcado; os outros, desmarcados. Nos Clubes que já existem, o Tipo
chamado "Reunião ordinária" passa a ter a marca.

O sistema deve usar a marca atual do Tipo na Sequência de reuniões (REQ-081): desmarcar um Tipo tira da contagem também
os Eventos passados dele.

Cenários:
- Clube novo, com 3 Tipos: 1 Tipo com a marca ("Reunião ordinária")
- Clube que já existia com "Reunião ordinária": 1 Tipo com a marca
- Clube que renomeou o tipo para "Reunião semanal": 0 Tipos com a marca, até a Diretoria marcar
- Diretoria desmarca "Reunião ordinária" com 3 reuniões aprovadas: 0 frases de sequência
- "Reunião ordinária" arquivado, ainda com a marca, e 3 reuniões aprovadas: "3 reuniões seguidas"

## REQ-083 Associados esperando a aprovação [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: incentivo à Diretoria, R83.
Implementado: não

Enquanto houver Presenças pendentes, o sistema deve mostrar à Diretoria, na tela inicial, abaixo do número de
Aprovações pendentes (REQ-038), "X associados esperam para ver os pontos" e "A mais antiga espera há N dias". X conta
cada Associado com Presença pendente uma vez só. N é o número de dias corridos, no Horário do clube (REQ-073), do dia em
que a Presença pendente mais antiga foi marcada até hoje. Com X igual a 1: "1 associado espera para ver os pontos". Com
N igual a 1: "A mais antiga espera há 1 dia". Com N igual a 0: "A mais antiga é de hoje".

O sistema não deve contar Pedidos de cadastro nessa conta. Se não houver Presenças pendentes, então o sistema não deve
mostrar as frases.

Cenários:
- 25 Presenças pendentes de 8 Associados, a mais antiga marcada em 05/08, hoje 11/08: "8 associados esperam para ver os
  pontos" e "A mais antiga espera há 6 dias"
- João com 2 Presenças pendentes e mais ninguém, a mais antiga de ontem: "1 associado espera para ver os pontos" e "A
  mais antiga espera há 1 dia"
- 3 Presenças pendentes marcadas hoje: 0 dias, "A mais antiga é de hoje"
- 0 Presenças pendentes e 2 Pedidos de cadastro: 0 frases
- Presença marcada às 23h30 de 05/08 em Ji-Paraná (00h30 de 06/08 em Brasília), hoje 11/08: "A mais antiga espera há 6
  dias"

## REQ-084 Comemoração da fila zerada [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: incentivo à Diretoria, R84.
Implementado: não

Quando alguém da Diretoria aprovar ou recusar a última Aprovação pendente do Clube, contando Presenças e Pedidos de
cadastro, o sistema deve mostrar a essa pessoa "Tudo em dia!" com confete leve.

Enquanto o aparelho estiver com "reduzir movimento" ligado, o sistema deve mostrar "Tudo em dia!" parado, sem confete.

Se a lista já estiver vazia ao abrir, ou se as pendências acabarem sem aprovação nem recusa (Evento cancelado, REQ-054),
então o sistema não deve comemorar.

Cenários:
- 1 Presença pendente e 0 pedidos, a Diretoria aprova: 1 "Tudo em dia!"
- 25 Presenças pendentes, a Diretoria toca em "Aprovar todas": 1 "Tudo em dia!"
- 1 Presença pendente e 0 pedidos, a Diretoria recusa: 1 "Tudo em dia!"
- 0 Presenças pendentes e 1 Pedido de cadastro, a Diretoria aprova o pedido: 1 "Tudo em dia!"
- 1 Presença pendente e 1 Pedido de cadastro, a Diretoria aprova a Presença: 0 comemorações
- Diretoria abre Aprovações pendentes já vazia: 0 comemorações
- Diretoria cancela o Evento das últimas 5 Presenças pendentes: 0 comemorações
- presidente aprova a última pendência enquanto o secretário está com a lista aberta: 1 "Tudo em dia!" para o
  presidente, 0 para o secretário
- "reduzir movimento" ligado, a Diretoria aprova a última: "Tudo em dia!" parado, 0 confetes

## REQ-085 Resposta da Enquete na conferência [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: incentivo à Diretoria, R85.
Implementado: não

Onde o Evento tiver Enquete, o sistema deve mostrar à Diretoria, ao lado de cada Presença pendente em Aprovações
pendentes (REQ-034) e na Lista de presença do evento (REQ-044), o que o Associado respondeu para aquele dia: "Disse que
ia" para "Vou" e "Disse que não ia" para "Não vou". A resposta marcada pela Diretoria (REQ-069) também conta. Sem
resposta para aquele dia, ou em Evento sem Enquete, o sistema não deve mostrar nada.

O sistema deve tratar a marca só como informação: a Enquete continua sem contar Presença (REQ-065).

Cenários:
- João respondeu "Vou" para 20/12 e marcou Presença em 20/12: 1 marca "Disse que ia"
- Carlos respondeu "Não vou" para 20/12 e marcou Presença em 20/12: 1 marca "Disse que não ia"
- Pedro não respondeu e marcou Presença em 20/12: 0 marcas
- João respondeu "Vou" para 20/12 e "Não vou" para 21/12, marcou Presença em 21/12: 1 marca "Disse que não ia"
- Diretoria marcou "Vou" para o Antônio e ele marcou Presença: 1 marca "Disse que ia"
- reunião de 05/08 sem Enquete, Presença do João pendente: 0 marcas

## REQ-086 Associado vê a espera e fala com a Diretoria [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: incentivo à Diretoria, R86.
Implementado: não

Enquanto a Presença do Associado estiver pendente há 3 dias ou mais, o sistema deve mostrar a ele, ao lado da Presença,
em Minhas presenças (REQ-027) e no Evento (REQ-026), "Sua presença espera a aprovação há N dias" e o botão "Falar com a
Diretoria". N conta os dias corridos, no Horário do clube (REQ-073), do dia em que a Presença foi marcada até hoje.

Quando o Associado tocar em "Falar com a Diretoria", o sistema deve deixá-lo escolher entre as pessoas da Diretoria do
ano que têm WhatsApp e abrir a conversa com a mensagem pronta: "Oi, <nome da Diretoria>! Aqui é o <nome do Associado>.
Marquei presença em <Evento> de <dia> e ela ainda está esperando aprovação. Quando puder, dá uma olhadinha? Obrigado!".
Se só uma pessoa da Diretoria tiver WhatsApp, o sistema deve abrir a conversa com ela direto. Se ninguém da Diretoria
tiver WhatsApp, então o sistema deve mostrar só o texto, sem o botão.

Cenários:
- Presença do João pendente há 2 dias (marcada em 05/08, hoje 07/08): 0 avisos
- Presença do João pendente há 3 dias (marcada em 05/08, hoje 08/08): 1 aviso "Sua presença espera a aprovação há 3 dias", 1 botão
- Presença do João pendente há 4 dias (marcada em 05/08, hoje 09/08): "Sua presença espera a aprovação há 4 dias"
- Presença aprovada, marcada há 10 dias: 0 avisos
- João toca em "Falar com a Diretoria", presidente Carlos e secretária Ana com WhatsApp: 2 opções; escolhe Carlos e a
  conversa abre com "Oi, Carlos! Aqui é o João Silva. Marquei presença em Reunião ordinária de 05/08 e ela ainda está
  esperando aprovação. Quando puder, dá uma olhadinha? Obrigado!"
- só o presidente Carlos com WhatsApp: 0 opções, conversa com Carlos aberta direto
- ninguém da Diretoria com WhatsApp: 1 aviso, 0 botões

## REQ-087 WhatsApp da Diretoria para os Associados do Clube [pronto]

Fonte: docs/member-login/requirements.md, Tela Gamificação: incentivo à Diretoria, R87.
Implementado: não

O sistema deve mostrar o WhatsApp de quem é da Diretoria do ano aos Associados logados do mesmo Clube, só para o botão
"Falar com a Diretoria" (REQ-086). O sistema não deve mostrar o WhatsApp da Diretoria a Associado de outro Clube, a
quem abriu o ranking pelo link do Clube sem entrar, nem o WhatsApp de quem já saiu da Diretoria.

Cenários:
- João, do mesmo Clube, toca em "Falar com a Diretoria": 2 WhatsApp disponíveis, do presidente e da secretária
- Associado de outro Clube: 0 WhatsApp da Diretoria do Clube do João
- pessoa sem login no ranking pelo link do Clube: 0 WhatsApp
- ex-presidente do ano passado: 0 WhatsApp dele para os Associados
