# Acesso do associado

Origem: docs/member-login/requirements.md, v1.6, hash 1c52424fc297

## REQ-001 Entrar com WhatsApp e senha [pronto]

Fonte: docs/member-login/requirements.md, Tela Entrar, R01 (H1).

Quando a pessoa informar o WhatsApp e a senha de um Acesso com Pedido de cadastro aprovado, o sistema deve abrir, para o
Associado, a aba Presença da barra do Associado (REQ-088), na parte Marcar, com os Eventos para marcar presença, e, para
a Diretoria, a tela inicial de hoje. Se a pessoa chegou por um link da Enquete, então o sistema deve abrir a Enquete
(ver REQ-061).

Cenários:
- João, Associado aprovado, WhatsApp (69) 99999-0001 e senha certa: entra nos Eventos para marcar presença, com 1 aba
  marcada na barra, a de Presença
- presidente, WhatsApp (69) 99999-0002 e senha certa: entra na tela inicial de hoje, com 1 atalho Nova reunião e 0
  barras do Associado
- João, aprovado, chegou pelo link da Enquete do jantar de 20/12 e entra: abre a Enquete do jantar de 20/12

## REQ-072 Diretoria entra com WhatsApp [pronto]

Fonte: docs/member-login/requirements.md, Tela Entrar, R72 (H1).

O sistema deve fazer a Diretoria entrar com WhatsApp e senha, como o Associado. Quando alguém da Diretoria que entra
hoje com nome de usuário salvar o WhatsApp e a senha pelo Link de acesso (REQ-015), gerado por outro membro da
Diretoria ou pelo administrador da plataforma, o sistema deve deixar de aceitar o nome de usuário dele.

Cenários:
- secretário entra hoje como "secretario.jp", recebe o link do presidente e salva (69) 99999-0003 com senha nova:
  passa a entrar com (69) 99999-0003, 1 forma de entrar
- depois disso, o secretário tenta entrar com "secretario.jp": recusado, 0 entradas, aviso "WhatsApp ou senha não
  conferem"
- secretário ainda sem WhatsApp salvo entra com "secretario.jp": entra, 1 entrada aceita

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

Fonte: docs/member-login/requirements.md, Tela Entrar, R04 (H1).

Se o WhatsApp ou a senha não conferirem, então o sistema deve avisar "WhatsApp ou senha não conferem. Esqueceu a
senha? Fale com a diretoria." (ver REQ-016).

Se o WhatsApp não for informado com DDD, então o sistema deve avisar "Informe o seu WhatsApp com DDD.", e se a senha
estiver vazia, o sistema deve avisar "Informe a sua senha.".

Cenários:
- João, WhatsApp (69) 99999-0001 e senha errada: 0 entradas, aviso "WhatsApp ou senha não conferem"
- WhatsApp 99999-0001, sem DDD: 0 entradas, aviso de WhatsApp com DDD
- WhatsApp (69) 99999-0001 e senha vazia: 0 entradas, aviso "Informe a sua senha."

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

Fonte: docs/member-login/requirements.md, Tela Criar senha pelo link, R16 (H1).

Quando o Associado que já tem Acesso usar um novo Link de acesso, o sistema deve trocar o WhatsApp e a senha pelos
informados.

Cenários:
- João esqueceu a senha e usa novo link com o mesmo (69) 99999-0001 e senha nova: entra com a senha nova, a antiga
  vale 0 vezes
- João troca para o número (69) 98888-0001 pelo link: entra com (69) 98888-0001, e (69) 99999-0001 entra 0 vezes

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

Fonte: docs/member-login/requirements.md, Tela Link de acesso, R47 (H1).

Quando a Diretoria pedir o Link de acesso de um Associado do Clube dela, o sistema deve gerar um link ativo e
oferecer copiar ou enviar.

Cenários:
- João Silva liga dizendo que o nome dele já existe e a Diretoria gera o link dele: 1 link ativo do João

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
- presidente entra: 0 barras do Associado, com o menu da Diretoria de hoje

## REQ-089 Perfil do associado [pronto]

Fonte: docs/member-login/requirements.md, Barra do associado, R89 (H1).

Quando o Associado tocar em Perfil (`MemberProfilePage`), o sistema deve mostrar Meu acesso, o botão de sair e a versão do aplicativo: número
da versão, número da compilação e o código da última alteração publicada.

Cenários:
- João, aplicativo na versão 1.2.0, compilação 45, última alteração 81232bc, toca em Perfil: vê "Versão 1.2.0 (45) ·
  81232bc", 1 item Meu acesso e 1 botão Sair
- João toca em Sair no Perfil: volta para Entrar, com 0 abas na barra
