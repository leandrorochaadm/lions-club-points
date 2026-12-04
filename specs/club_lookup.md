# Escolha do clube no cadastro

Origem: docs/member-login/requirements.md, v1.4, hash e85f7c0f8570

## REQ-005 Cidade pelo CEP [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R05 (H1).
Implementado: não

Quando a pessoa informar um CEP encontrado, o sistema deve preencher o Estado e a Cidade desse CEP (REQ-101). O
sistema deve usar o CEP só para achar a Cidade, sem guardá-lo, e qualquer CEP da Cidade leva à mesma lista de
Clubes. Enquanto procura o CEP, o sistema deve mostrar no campo da Cidade que está carregando.

Cenários:
- João informa um CEP de Ji-Paraná: Estado "Rondônia" e Cidade "Ji-Paraná", código IBGE 1100122
- João informa o CEP da casa dele e Pedro o CEP do clube, ambos de Ji-Paraná: os 2 veem a mesma lista de Clubes
- Pedido de cadastro enviado depois de informar o CEP: 0 CEPs guardados

## REQ-006 Estado e Cidade nas listas [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R06 (H1).
Implementado: não

O sistema deve deixar a pessoa escolher o Estado e a Cidade em listas (REQ-103 e REQ-104), sem informar o CEP. Se a
pessoa tentar enviar sem Estado e Cidade, então o sistema deve avisar "Escolha o estado e a cidade.".

Cenários:
- João não sabe o CEP e escolhe "Rondônia" e depois "Ji-Paraná": Cidade escolhida, código IBGE 1100122
- João envia sem escolher a Cidade: 0 pedidos, aviso "Escolha o estado e a cidade."

## REQ-007 CEP não encontrado [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R07 (H1).
Implementado: não

Se o CEP não for encontrado (REQ-102), então o sistema deve avisar "CEP não encontrado. Escolha o estado e a
cidade." e deixar a pessoa escolher o Estado e a Cidade nas listas.

Cenários:
- João digita o CEP com um número trocado, que não existe: aviso de CEP não encontrado, 2 listas para escolher
- depois do aviso, João escolhe "Rondônia" e "Ji-Paraná": Cidade escolhida, código IBGE 1100122

## REQ-008 Clubes da Cidade [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R08 (H1).
Implementado: não

Quando o Estado e a Cidade estiverem escolhidos, o sistema deve mostrar todos os Clubes cuja Cidade do clube tem o
mesmo código IBGE, em ordem alfabética, e deixar escolher um só. Se a pessoa enviar sem Clube, então o sistema deve
avisar "Escolha o seu clube.".

Cenários:
- Ji-Paraná com os clubes "Lions Clube Ji-Paraná Centro" e "Lions Clube de Ji-Paraná": 2 clubes, "Lions Clube de
  Ji-Paraná" em 1º
- João escolhe o Lions Clube de Ji-Paraná: 1 Clube escolhido
- João envia sem escolher o Clube: 0 pedidos, aviso "Escolha o seu clube."

## REQ-009 Cidade sem Clube [pronto]

Fonte: docs/member-login/requirements.md, Tela Criar cadastro, R09 (H1).
Implementado: sim (passo club_lookup/06, impressão 63ee3823b1b2)

Se a Cidade escolhida não tiver nenhum Clube no aplicativo, então o sistema deve avisar "Ainda não há clube desta
cidade no aplicativo.".

Cenários:
- Ana escolhe "Rondônia" e "Presidente Médici", sem Clube no aplicativo: 0 clubes, aviso de cidade sem clube
