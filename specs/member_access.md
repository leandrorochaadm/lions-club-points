# Acesso do associado

Origem: docs/member-login/requirements.md, v1.8, hash ece89726cb90

## REQ-001 Entrar com WhatsApp e senha [pronto]

Fonte: docs/member-login/requirements.md, Tela Entrar, R01 (H1).

Quando a pessoa informar o WhatsApp e a senha de um Acesso com Pedido de cadastro aprovado, o sistema deve abrir, para o
Associado, a aba Presença da barra do Associado (REQ-088), na parte Marcar, com os Eventos para marcar presença, e, para
a Diretoria, Aprovações pendentes, com a aba Aprovações marcada na barra da Diretoria (REQ-105). Se a pessoa chegou por um link da Enquete, então o sistema deve abrir a Enquete
(ver REQ-061).

Cenários:
- João, Associado aprovado, WhatsApp (69) 99999-0001 e senha certa: entra nos Eventos para marcar presença, com 1 aba
  marcada na barra, a de Presença
- presidente, WhatsApp (69) 99999-0002 e senha certa: entra em Aprovações pendentes, com 1 aba marcada na barra, a de
  Aprovações, e 0 barras do Associado
- João, aprovado, chegou pelo link da Enquete do jantar de 20/12 e entra: abre a Enquete do jantar de 20/12

## REQ-072 Diretoria entra com WhatsApp [pronto]

Fonte: docs/member-login/requirements.md, Tela Entrar, R72 (H1); Parte 7, pendência 24 (Esclarecimento 2026-12-11, P7).

O sistema deve fazer a Diretoria entrar com WhatsApp e senha, como o Associado. Quando alguém da Diretoria que entra
hoje com nome de usuário salvar o WhatsApp e a senha pelo Link de acesso (REQ-015), gerado por outro membro da
Diretoria ou pelo administrador da plataforma, o sistema deve deixar de aceitar o nome de usuário dele.

Quando alguém da Diretoria salvar o WhatsApp e a senha pelo Link de acesso, o sistema deve abrir Aprovações pendentes,
como na entrada (REQ-001).

Cenários:
- secretário entra hoje como "secretario.jp", recebe o link do presidente e salva (69) 99999-0003 com senha nova:
  passa a entrar com (69) 99999-0003, 1 forma de entrar
- depois disso, o secretário tenta entrar com "secretario.jp": recusado, 0 entradas, aviso "WhatsApp ou senha não
  conferem"
- secretário ainda sem WhatsApp salvo entra com "secretario.jp": entra, 1 entrada aceita
- secretário salva (69) 99999-0003 pelo link do presidente: abre Aprovações pendentes, 0 barras do Associado

## REQ-002 Pedido de cadastro aguardando aprovação [pronto]

Fonte: docs/member-login/requirements.md, Tela Entrar, R02 (H1).

Se o Pedido de cadastro ainda aguarda aprovação, então o sistema deve avisar "Seu cadastro ainda está aguardando a
aprovação da diretoria." e o sistema não deve deixar entrar.

Cenários:
- João terminou o cadastro em 03/12 à noite e tenta entrar em 04/12 antes da aprovação: continua em Entrar, 0
  entradas, aviso de cadastro aguardando

## REQ-003 Pedido de cadastro recusado [pronto]

Fonte: docs/member-login/requirements.md, Tela Entrar, R03 (H1).

Se o Pedido de cadastro foi recusado, então o sistema deve avisar "Seu cadastro foi recusado. Fale com a diretoria do
seu clube." e o sistema não deve deixar entrar.

Cenários:
- Carlos, recusado, entra com o WhatsApp (69) 99999-0004 e a senha certa: continua em Entrar, 0 entradas, aviso de
  cadastro recusado

## REQ-004 WhatsApp ou senha não conferem [pronto]

Fonte: docs/member-login/requirements.md, Tela Entrar, R04 (H1); Parte 7, pendência 22 (Esclarecimento 2026-12-11, P5).

Se o WhatsApp ou a senha não conferirem, então o sistema deve avisar "WhatsApp ou senha não conferem. Esqueceu a
senha? Fale com a diretoria." (ver REQ-016).

Se o WhatsApp não tiver exatamente 11 dígitos, contando o DDD, então o sistema deve avisar "Informe o seu WhatsApp
com DDD.", e se a senha estiver vazia, o sistema deve avisar "Informe a sua senha.". O sistema deve aplicar a mesma
regra de 11 dígitos no Pedido de cadastro (REQ-010) e no Link de acesso (REQ-015).

Cenários:
- João, WhatsApp (69) 99999-0001 e senha errada: 0 entradas, aviso "WhatsApp ou senha não conferem"
- WhatsApp 99999-0001, sem DDD: 0 entradas, aviso de WhatsApp com DDD
- WhatsApp (69) 3421-0001, com 10 dígitos: 0 entradas, 1 aviso de WhatsApp com DDD
- WhatsApp (69) 99999-0001, com 11 dígitos, e senha certa: 1 entrada aceita
- WhatsApp (69) 99999-00012, com 12 dígitos: 0 entradas, 1 aviso de WhatsApp com DDD
- "João Silva" pede cadastro com (69) 3421-0001, com 10 dígitos: 0 pedidos, 1 aviso de WhatsApp com DDD
- WhatsApp (69) 99999-0001 e senha vazia: 0 entradas, aviso "Informe a sua senha."

## REQ-092 Trava depois de 5 senhas erradas [pronto]

Fonte: docs/member-login/requirements.md, Tela Entrar, R92 (H1); Parte 7, pendência 21 (Esclarecimento 2026-12-11, P4).

Se a senha de um mesmo WhatsApp for errada 5 vezes seguidas, então o sistema deve travar esse WhatsApp por 15 minutos,
contados do 5º erro, sem deixar entrar mesmo com a senha certa, e avisar "Muitas tentativas erradas. Tente de novo em N
minutos ou fale com a diretoria.", com N igual aos minutos que faltam.

Quando a pessoa entrar com a senha certa, o sistema deve zerar a contagem de erros desse WhatsApp.

Cenários:
- João erra a senha 4 vezes seguidas e acerta na 5ª: 1 entrada aceita
- João erra a senha 5 vezes seguidas, a 5ª às 10h00: 0 entradas, 1 aviso "Tente de novo em 15 minutos"
- João erra a senha 6 vezes seguidas, a 6ª às 10h01, ainda travado: 0 entradas, 1 aviso "Tente de novo em 14 minutos"
- travado desde 10h00, João usa a senha certa às 10h14, 14 minutos depois: 0 entradas, 1 aviso "Tente de novo em 1
  minuto"
- travado desde 10h00, João usa a senha certa às 10h15, 15 minutos depois: 1 entrada aceita
- travado desde 10h00, João usa a senha certa às 10h16, 16 minutos depois: 1 entrada aceita
- João erra 3 vezes, entra com a senha certa e depois erra mais 3: 0 travas, 3 erros na contagem

## REQ-093 Continuar conectado [pronto]

Fonte: docs/member-login/requirements.md, Tela Entrar, R93 (H1); Parte 7, pendência 20 (Esclarecimento 2026-12-11, P3).

Enquanto a pessoa não tocar em "Sair", não salvar um novo Link de acesso (REQ-016), não apagar o Acesso (REQ-033) e a
Diretoria não tirar o Acesso (REQ-050), o sistema deve manter a entrada aberta naquele aparelho, sem pedir o WhatsApp e
a senha de novo. O sistema não deve encerrar a entrada por tempo sem uso.

Cenários:
- João entra em 01/08 e abre o aplicativo de novo 60 dias depois: abre a aba Presença, 0 pedidos de senha
- presidente entra e abre o aplicativo no dia seguinte: abre Aprovações pendentes, 0 pedidos de senha
- João toca em "Sair" e abre o aplicativo de novo: abre Entrar, 1 pedido de WhatsApp e senha

## REQ-010 Dados do Pedido de cadastro [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R10 (H1).

O sistema deve pedir nome e sobrenome, WhatsApp com DDD, senha e a senha de novo. A senha precisa ter pelo menos 8
caracteres, de qualquer tipo, sem outra exigência. Se a senha tiver menos de 8 caracteres, então o sistema deve
avisar "A senha precisa ter pelo menos 8 caracteres.". Se a senha de novo for diferente, então o sistema deve avisar
"As senhas não são iguais.".

O sistema deve aplicar as mesmas regras de senha na senha criada pelo Link de acesso (REQ-015).

Cenários:
- "João Silva", (69) 99999-0001, senha "abcdefg" com 7 caracteres: 0 pedidos, aviso da senha curta
- "João Silva", (69) 99999-0001, senha "abcdefgh" com 8 caracteres, repetida igual: 1 pedido enviado
- "João Silva", (69) 99999-0001, senha "abcdefghi" com 9 caracteres, repetida igual: 1 pedido enviado
- senha "12345678" com 8 caracteres, só números: 1 pedido enviado
- senha "abcdefgh" e senha de novo "abcdefgx": 0 pedidos, aviso "As senhas não são iguais."
- nome "João" sem sobrenome: 0 pedidos, 1 aviso pedindo nome e sobrenome

## REQ-011 Nome repetido no Clube [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R11 (H1).

Se já existir no Clube escolhido um Associado ou um Pedido de cadastro com o mesmo Nome comparável, então o sistema
deve avisar "Já existe um associado com este nome no clube. Use outro sobrenome ou fale com a diretoria: talvez ela
já tenha feito o seu cadastro." e o sistema não deve enviar o Pedido de cadastro.

O sistema deve comparar o nome sem diferença de maiúsculas, acentos e espaços a mais. Contam os Associados ativos, os
que saíram do Clube e os Pedidos de cadastro aguardando aprovação; o Pedido de cadastro recusado não conta.

Cenários:
- "Maria Souza" ativa no Clube, nova pessoa pede "Maria Souza": 0 pedidos, 1 aviso de nome repetido
- "Maria Souza" ativa no Clube, nova pessoa pede "Maria Souza Lima": 1 pedido enviado
- "João Silva" com 120 pontos, cadastrado pela Diretoria, alguém pede "João Silva": 0 pedidos, 1 aviso
- "João Silva" no Clube, alguém pede "joao  silva": 0 pedidos, 1 aviso
- "Paulo Lima" saiu do Clube, alguém pede "Paulo Lima": 0 pedidos, 1 aviso
- Pedido de "Ana Costa" aguardando, outra pessoa pede "Ana Costa" no mesmo Clube: 0 pedidos, 1 aviso
- Pedido de "Ana Costa" recusado, outra pessoa pede "Ana Costa": 1 pedido enviado
- "Maria Souza" no Clube A, pessoa pede "Maria Souza" no Clube B: 1 pedido enviado

## REQ-012 Um Acesso por WhatsApp [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R12 (H1).

Se o WhatsApp informado já estiver em outro Acesso ou em outro Pedido de cadastro aguardando aprovação, então o
sistema deve avisar "Este WhatsApp já está em uso. Use outro número ou fale com a diretoria." e o sistema não deve
salvar. O WhatsApp de um Pedido de cadastro recusado fica livre. A regra vale no Pedido de cadastro e no Link de
acesso (REQ-015); o próprio Acesso do Associado não conta como outro.

Cenários:
- Maria pede cadastro com (69) 99999-0001, que é do Acesso do João: 0 pedidos, 1 aviso de número em uso
- Maria pede cadastro com (69) 99999-0005, do filho, que não está em uso: 1 pedido enviado
- Carlos recusado no Clube A pede cadastro no Clube B com (69) 99999-0004: 1 pedido enviado
- Pedido do Carlos aguardando no Clube A, novo pedido no Clube B com (69) 99999-0004: 0 pedidos, 1 aviso
- João esqueceu a senha e usa o Link de acesso com o próprio (69) 99999-0001: 1 Acesso salvo

## REQ-013 Pedido de cadastro aguarda a Diretoria [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R13 (H1).

Quando a pessoa enviar o Pedido de cadastro, o sistema deve deixá-lo aguardando a aprovação da Diretoria do Clube
escolhido, mostrar "Cadastro enviado. Agora é só esperar a diretoria do seu clube aprovar." e voltar para Entrar.
Quando a Diretoria aprovar o pedido, o sistema deve criar o Associado no Clube e deixar a pessoa entrar.

Cenários:
- João envia o pedido no Lions Clube de Ji-Paraná: 1 pedido aguardando, 0 entradas permitidas
- Diretoria aprova o pedido do João: 1 Associado novo no Clube, João entra e marca Presença

## REQ-014 Novo pedido depois da recusa [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R14 (H1).

Quando a pessoa com Pedido de cadastro recusado fizer outro pedido, o sistema deve aceitá-lo, no mesmo Clube ou em
outro.

Cenários:
- Carlos, recusado no clube errado, pede no clube certo: 1 pedido aguardando
- Carlos, recusado no Lions Clube de Ji-Paraná, pede de novo nesse Clube três meses depois: 1 pedido aguardando,
  aprovado pela Diretoria e 1 Associado novo

## REQ-037 Diretoria decide o Pedido de cadastro [pronto]

Fonte: docs/member-login/requirements.md, Tela Aprovações pendentes, R37 (H1).

O sistema deve mostrar à Diretoria, em cada Pedido de cadastro do Clube dela, o nome, o Clube e o WhatsApp
informado, e deixar aprovar ou recusar.

Cenários:
- pedido de "Carlos Pereira", (69) 99999-0004: Diretoria vê 1 pedido com nome, Clube e WhatsApp
- Carlos escolheu o clube errado e a Diretoria recusa: pedido recusado, 0 Associados criados
- Diretoria aprova o pedido de "João Silva": 1 Associado criado

## REQ-015 Criar o Acesso pelo Link de acesso [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar senha pelo link, R15 (H1).

Quando o Associado abrir um Link de acesso ativo, o sistema deve pedir o WhatsApp, a senha e a senha de novo, com as
regras de REQ-010 e REQ-012. Ao salvar, o sistema deve ligar o Acesso ao Associado que já existia, com os Pontos
dele, sem nova aprovação, marcar o link como usado e abrir Eventos para marcar presença.

Cenários:
- link do João Silva, com 120 pontos, salvo com (69) 99999-0001 e senha de 8 caracteres: João entra e vê 120 pontos
- link do João Silva salvo: 0 pedidos de cadastro para aprovar

## REQ-016 Senha esquecida e troca de número [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar senha pelo link, R16 (H1); Parte 7, pendência 19 (Esclarecimento 2026-12-11, P2).

Quando o Associado que já tem Acesso usar um novo Link de acesso, o sistema deve trocar o WhatsApp e a senha pelos
informados e encerrar as entradas abertas com o Acesso em outros aparelhos; só o aparelho em que ele salvou continua
conectado.

Cenários:
- João esqueceu a senha e usa novo link com o mesmo (69) 99999-0001 e senha nova: entra com a senha nova, a antiga
  vale 0 vezes
- João troca para o número (69) 98888-0001 pelo link: entra com (69) 98888-0001, e (69) 99999-0001 entra 0 vezes
- João, conectado no celular velho, salva o link no celular novo: o celular velho volta para Entrar, 1 aparelho
  conectado, o novo

## REQ-017 Link de acesso que não vale mais [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar senha pelo link, R17 (H1).

Se o Link de acesso já foi usado, venceu ou foi cancelado, então o sistema deve avisar "Este link não vale mais.
Peça um novo à diretoria." e o sistema não deve pedir WhatsApp nem senha.

Cenários:
- link gerado às 10h00 de 03/12, usado às 15h00 e aberto de novo às 16h00: 0 Acessos salvos, aviso de link que não
  vale mais
- link gerado às 10h00 de 03/12 e aberto às 11h00 de 04/12: 0 Acessos salvos, aviso de link que não vale mais
- link cancelado pela Diretoria e aberto 5 minutos depois: 0 Acessos salvos, aviso de link que não vale mais

## REQ-047 Gerar Link de acesso [pronto]

Fonte: docs/member-login/requirements.md, Tela Link de acesso, R47 (H1); Parte 7, pendência 18 (Esclarecimento 2026-12-11, P1).

Quando a Diretoria pedir o Link de acesso de um Associado do Clube dela, o sistema deve gerar um link ativo e
oferecer copiar ou enviar.

Se o Associado já tiver um Link de acesso ativo, então o sistema deve cancelar esse link ao gerar o novo.

Cenários:
- João Silva liga dizendo que o nome dele já existe e a Diretoria gera o link dele: 1 link ativo do João
- link do João gerado às 10h00 ainda ativo e a Diretoria gera outro às 11h00: 1 link ativo, o das 11h00, e 1
  cancelado
- João abre o link das 10h00 às 11h05: 0 Acessos salvos, aviso de link que não vale mais

## REQ-048 Validade do Link de acesso [pronto]

Fonte: docs/member-login/requirements.md, Tela Link de acesso, R48 (H1).

O sistema deve aceitar o Link de acesso uma vez só e durante 24 horas contadas de quando foi gerado: no minuto em que
completa 24 horas, o link já venceu.

Cenários:
- gerado às 10h00 de 03/12 e aberto às 9h58 de 04/12: 1 Acesso salvo
- gerado às 10h00 de 03/12 e aberto às 9h59 de 04/12: 1 Acesso salvo
- gerado às 10h00 de 03/12 e aberto às 10h00 de 04/12: 0 Acessos salvos, link vencido
- gerado às 10h00 de 03/12 e aberto às 10h01 de 04/12: 0 Acessos salvos, link vencido
- usado às 15h00 de 03/12 e aberto de novo às 15h10 de 03/12: 0 Acessos salvos, link usado

## REQ-049 Cancelar Link de acesso [pronto]

Fonte: docs/member-login/requirements.md, Tela Link de acesso, R49 (H1).

Enquanto o Link de acesso estiver ativo, o sistema deve deixar a Diretoria cancelá-lo.

Cenários:
- link do João enviado por engano no grupo, ativo, e a Diretoria cancela: link cancelado, 0 Acessos possíveis por ele
- Diretoria gera outro link só para o João depois de cancelar: 1 link ativo do João
- link do João já usado: 0 botões "Cancelar link"

## REQ-050 Ver quem usou o link e tirar o Acesso [pronto]

Fonte: docs/member-login/requirements.md, Tela Link de acesso, R50 (H1).

O sistema deve mostrar à Diretoria, em cada Link de acesso usado, o dia e o WhatsApp informado. Quando a Diretoria
tirar o Acesso criado pelo link, o sistema deve apagar o WhatsApp e a senha, encerrar a entrada de quem usou esse
Acesso e desfazer as Presenças pendentes marcadas com ele; as aprovadas continuam.

Cenários:
- link do João usado às 9h00 de 03/12 com (69) 97777-0009: Diretoria vê 03/12 e (69) 97777-0009
- Diretoria tira esse Acesso, que tinha marcado 2 Presenças pendentes e tinha a de 05/08 aprovada: 0 pendentes, 1
  aprovada, 0 entradas com (69) 97777-0009
- Diretoria manda link novo ao João depois de tirar o Acesso: 1 link ativo do João

## REQ-033 Apagar o próprio Acesso [pronto]

Fonte: docs/member-login/requirements.md, Tela Meu acesso, R33 (H1).

Quando o Associado tocar em "Apagar meu acesso" e confirmar, o sistema deve apagar o WhatsApp e a senha dele,
desfazer as Presenças pendentes dele e voltar para Entrar. O nome e as Presenças aprovadas continuam no ranking.

Quando o Associado tocar em "Sair", o sistema deve encerrar a entrada e voltar para Entrar, sem apagar o Acesso.

Cenários:
- João com 120 pontos e 1 Presença pendente apaga o Acesso e confirma: 120 pontos no ranking, 0 pendentes, 0 entradas
  com (69) 99999-0001
- João toca em "Apagar meu acesso" e não confirma: Acesso mantido, 1 forma de entrar
- meses depois, João pede link à Diretoria e cria o Acesso de novo: 1 Acesso, 120 pontos
- João toca em "Sair": volta para Entrar e entra de novo com (69) 99999-0001, 1 entrada aceita

## REQ-041 Quem vê o WhatsApp do Associado [pronto]

Fonte: docs/member-login/requirements.md, Tela Aprovações pendentes, R41 (H1).

O sistema deve mostrar o WhatsApp do Associado só a ele mesmo e à Diretoria do Clube dele. A exceção é quem está na
Diretoria do ano, cujo WhatsApp os Associados do mesmo Clube veem para falar com ela (REQ-087). O sistema não deve
mostrar o WhatsApp no ranking nem no extrato abertos pelo link do Clube.

Cenários:
- Maria, Associada do mesmo Clube, abre o ranking e o extrato do João: 0 WhatsApp visíveis
- Diretoria do Clube do João abre o cadastro dele: 1 WhatsApp visível, (69) 99999-0001
- Diretoria de outro Clube procura o João: 0 WhatsApp visíveis

## REQ-071 Links abrem no aplicativo instalado [pronto]

Fonte: docs/member-login/requirements.md, Links que a diretoria envia, R71 (H1, H8).

Onde o aplicativo estiver na tela inicial de um Android, o sistema deve abrir o link da Enquete e o Link de acesso
direto no aplicativo. Sem o aplicativo na tela inicial, e sempre no iPhone, o sistema deve abrir os links no
navegador, na mesma tela.

Cenários:
- João, Android com o aplicativo na tela inicial, toca no link do jantar de 20/12: abre a Enquete do jantar de 20/12
  no aplicativo
- Pedro, sem o aplicativo na tela inicial, toca no mesmo link: abre a Enquete do jantar de 20/12 no navegador
- Ana, iPhone com o aplicativo na tela inicial, toca no link: abre a Enquete do jantar de 20/12 no navegador

## REQ-088 Barra do associado [pronto]

Fonte: docs/member-login/requirements.md, Barra do associado, R88 (H1, H2, H3).

Enquanto o Associado estiver em qualquer tela dele, o sistema deve mostrar uma barra embaixo (`MemberShell`) com 4 abas,
nesta ordem: Ranking, Presença, Extrato e Perfil. A aba Ranking deve mostrar o ranking do Clube do ano atual; a aba
Presença deve ter duas partes, Marcar (`AttendanceTab.mark`, Eventos para marcar presença) e Minhas
(`AttendanceTab.mine`, Minhas presenças), e abrir em Marcar; a aba Extrato deve
mostrar o extrato do Associado no ano atual. A barra deve continuar nas telas abertas a partir das abas, como
Responder enquete e Meu acesso.

Cenários:
- João está em Presença e toca em Ranking: vê o ranking do Clube do ano atual, com 1 Cartão Você
- João, em Presença, toca em Minhas: vê as Presenças dele, com 1 aba marcada na barra, a de Presença
- João, com 120 Pontos no ano, toca em Extrato: vê o extrato dele com 120 Pontos
- João abre Responder enquete do jantar de 20/12: a barra continua embaixo, com 4 abas
- presidente entra: 0 barras do Associado, com a barra da Diretoria (REQ-105)

## REQ-089 Perfil do associado [pronto]

Fonte: docs/member-login/requirements.md, Barra do associado, R89 (H1).

Quando o Associado tocar em Perfil (`MemberProfilePage`), o sistema deve mostrar Meu acesso, o botão de sair e a versão do aplicativo: número
da versão, número da compilação e o código da última alteração publicada.

Cenários:
- João, aplicativo na versão 1.2.0, compilação 45, última alteração 81232bc, toca em Perfil: vê "Versão 1.2.0 (45) ·
  81232bc", 1 item Meu acesso e 1 botão Sair
- João toca em Sair no Perfil: volta para Entrar, com 0 abas na barra

## REQ-105 Barra da Diretoria [pronto]

Fonte: docs/member-login/requirements.md, Barra da diretoria, R105 (H1, H4, H7); Parte 7, pendências 23 e 25 (Esclarecimento 2026-12-11, P6 e P8).

Enquanto a Diretoria estiver em qualquer tela do Clube, o sistema deve mostrar uma barra embaixo (`BoardShell`) com 5
abas (`BoardTab`), nesta ordem: Aprovações, Eventos, Associados, Ranking e Perfil. A barra deve continuar nas telas
abertas a partir das abas, com a aba de origem marcada. O sistema não deve mostrar menu lateral.

Quando a Diretoria tocar em voltar do aparelho numa aba que não é o Ranking, o sistema deve abrir o Ranking.

Enquanto houver Aprovações pendentes, o sistema deve mostrar na aba Aprovações um selo com o total, somando Presenças
e Pedidos de cadastro. Se não houver Aprovações pendentes, então o sistema não deve mostrar o selo.

Cenários:
- presidente em Aprovações toca em Ranking: vê o ranking do Clube do ano atual, com 1 aba marcada, a de Ranking
- presidente abre o extrato do João pela aba Associados: 5 abas na barra, a de Associados marcada
- presidente abre Editar evento pela aba Eventos: 5 abas na barra, a de Eventos marcada
- presidente em Eventos toca em voltar do aparelho: abre o Ranking, 1 aba marcada, a de Ranking
- presidente em qualquer tela do Clube: 0 menus laterais
- 25 Presenças pendentes e 2 Pedidos de cadastro: 1 selo "27" na aba Aprovações
- 1 Presença pendente e 0 Pedidos de cadastro: 1 selo "1" na aba Aprovações
- 0 Presenças pendentes e 0 Pedidos de cadastro: 0 selos na aba Aprovações
- João, Associado, entra: 0 barras da Diretoria

## REQ-106 Perfil da Diretoria [pronto]

Fonte: docs/member-login/requirements.md, Barra da diretoria, R106 (H1).

Quando a Diretoria tocar em Perfil (`BoardProfilePage`), o sistema deve mostrar Tipos de evento, Quem tem acesso,
Encerrar o ano, o botão Sair e a versão do aplicativo, no mesmo formato do Perfil do Associado (REQ-089).

Quando a Diretoria tocar em um desses itens, o sistema deve abrir a tela dele, com a aba Perfil marcada, e a seta de
voltar deve trazê-la de volta ao Perfil.

Cenários:
- presidente, aplicativo na versão 1.2.0, compilação 45, última alteração 81232bc, toca em Perfil: 3 itens (Tipos de
  evento, Quem tem acesso, Encerrar o ano), 1 botão Sair e "Versão 1.2.0 (45) · 81232bc"
- presidente toca em Tipos de evento: abre Tipos de evento, 1 aba marcada, a de Perfil; a seta volta ao Perfil
- presidente toca em Sair: volta para Entrar, com 0 barras
