# Contrato: CEP (ViaCEP) e localidades (IBGE)

Origem: docs/member-login/requirements.md, v1.4, hash e85f7c0f8570

## REQ-101 ViaCEP — CEP encontrado [pronto]

Fonte: docs/adr/ADR-002-zip-code-and-city-lists.md (ViaCEP e IBGE) e documentação em https://viacep.com.br, lida em 03/12/2026.
Implementado: não

Quando a pessoa informar um CEP com 8 dígitos, o sistema deve consultar `GET https://viacep.com.br/ws/<cep>/json/`,
com o CEP só com os dígitos. Na resposta, o sistema deve usar `uf` como sigla do Estado, `localidade` como nome da
Cidade e `ibge` (texto com o código IBGE do município) para achar a Cidade e os Clubes, nunca o nome.

O sistema não deve consultar o ViaCEP com CEP fora do formato de 8 dígitos: nesse caso, o sistema deve tratar como
CEP não encontrado (REQ-007), sem chamada.

Cenários:
- CEP 01001-000, resposta com uf "SP", localidade "São Paulo" e ibge "3550308": Cidade com código IBGE 3550308
- CEP 0100100 com 7 dígitos: 0 chamadas ao ViaCEP, aviso de CEP não encontrado
- CEP 01001-0000 com 9 dígitos: 0 chamadas ao ViaCEP, aviso de CEP não encontrado

## REQ-102 ViaCEP — CEP não encontrado ou falha [pronto]

Fonte: docs/adr/ADR-002-zip-code-and-city-lists.md (Consequências) e documentação em https://viacep.com.br, lida em 03/12/2026.
Implementado: não

Se a resposta do ViaCEP trouxer `"erro": true`, vier com código 400 ou não voltar, então o sistema deve tratar como
CEP não encontrado (REQ-007) e deixar a pessoa escolher nas listas.

Cenários:
- CEP 99999-999 com resposta {"erro": true}: aviso de CEP não encontrado, 2 listas para escolher
- resposta com código 400: aviso de CEP não encontrado, 2 listas para escolher
- ViaCEP fora do ar: aviso de CEP não encontrado, 2 listas para escolher

## REQ-103 IBGE — lista de Estados [rascunho]

Fonte: docs/adr/ADR-002-zip-code-and-city-lists.md (Decisão).
Implementado: não

O sistema deve listar os Estados pela API de localidades do IBGE, `/api/v1/localidades/estados`.
[PENDENTE: confirmar na documentação do IBGE (https://servicodados.ibge.gov.br/api/docs/localidades, que recusou a
leitura automática em 03/12/2026) a URL base, os campos da resposta (id, sigla, nome) e o parâmetro de ordem por
nome.]

Se a API do IBGE falhar, então o sistema deve avisar a pessoa e deixar tentar de novo.
[PENDENTE: qual texto mostrar quando a lista de estados ou de cidades não carrega? A tela só prevê o aviso do envio.]

Cenários:
- lista carregada: 27 Estados, em ordem de nome
- IBGE fora do ar: 0 Estados, aviso [PENDENTE: texto]

## REQ-104 IBGE — Cidades do Estado [rascunho]

Fonte: docs/adr/ADR-002-zip-code-and-city-lists.md (Decisão).
Implementado: não

Quando a pessoa escolher o Estado, o sistema deve listar as Cidades pela API de localidades do IBGE,
`/api/v1/localidades/estados/<UF>/municipios`, guardando o código IBGE de cada uma.
[PENDENTE: confirmar na documentação do IBGE se `<UF>` aceita a sigla ou só o id, os campos da resposta (id, nome) e
o parâmetro de ordem por nome.]

Cenários:
- Estado "RO" escolhido: 52 Cidades, "Ji-Paraná" com código IBGE 1100122
