# ADR-002: ViaCEP para o CEP e IBGE para as listas de estados e cidades

Status: aceito (03/12/2026)
Tipo: técnica

## Contexto

No cadastro, o associado informa o CEP para o aplicativo achar o estado e a cidade, ou
escolhe os dois em listas (R05 a R07 de `docs/member-login/requirements.md`). O CEP só
indica a cidade e não fica guardado. O aplicativo é PWA, produto próprio sem orçamento.

## Alternativas consideradas

- BrasilAPI para o CEP e para as cidades: um serviço só, gratuito e sem chave, mas mantido
  pela comunidade, sem garantia de quem mantém.
- Tabela própria de estados e cidades no banco: não depende de serviço de fora, mas
  precisa ser carregada e atualizada à mão.

## Decisão

- CEP → cidade: ViaCEP (`https://viacep.com.br/ws/<cep>/json/`), gratuito e sem chave.
  Documentação: https://viacep.com.br
- Listas de estados e cidades: API de localidades do IBGE
  (`/api/v1/localidades/estados` e `/api/v1/localidades/estados/<UF>/municipios`).
  Documentação: https://servicodados.ibge.gov.br/api/docs/localidades

## Consequências

- \+ Sem custo e sem chave para guardar.
- \+ As listas do IBGE seguem o cadastro oficial de municípios.
- \- O cadastro depende de dois serviços de fora. Se o ViaCEP falhar, a pessoa escolhe nas
  listas (R07); se o IBGE falhar, não há como escolher a cidade.
- \- O nome da cidade do ViaCEP precisa bater com o do IBGE para achar os clubes: comparar
  pelo código IBGE do município (campo `ibge` do ViaCEP), não pelo nome.
