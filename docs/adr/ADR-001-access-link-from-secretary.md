# ADR-001: Acesso do associado já cadastrado por link da diretoria, sem código pelo WhatsApp

Status: aceito (03/12/2026)
Tipo: técnica e escopo

## Contexto

O associado que a diretoria já tinha cadastrado (só com o nome) precisa criar o próprio
acesso (WhatsApp + senha) ligado ao registro existente, com os pontos dele. O mesmo caminho
serve para senha esquecida e troca de número (H1, R12, R13, R19 do caderno; R15–R17 e
R47–R50 dos requisitos). O app é PWA, de 21 a 50 associados por clube, produto próprio sem
orçamento. Origem: sessão de 03/12/2026 de `docs/member-login/interview.md`.

## Alternativas consideradas

- Código de confirmação pelo WhatsApp (OTP): prova a posse do número, mas tem custo mensal
  por mensagem e exige montar a integração com o WhatsApp Business. Descartada pelo custo
  e pelo trabalho.
- Link da diretoria sem restrição: mais simples, mas um link vazado (enviado no grupo do
  clube por engano) daria acesso permanente ao registro de outra pessoa.

## Decisão

A diretoria (presidente ou secretário) gera um link de acesso por associado. O link é de uso único,
vence em 24 h, pode ser cancelado enquanto não foi usado e registra quando e com que
WhatsApp foi usado, para a diretoria poder tirar o acesso.

## Consequências

- \+ Sem custo mensal e sem dependência de serviço externo de mensagem.
- \+ O vínculo com o registro existente é feito por quem conhece o associado.
- \- Não prova que o WhatsApp informado é do associado: o controle é a auditoria da
  diretoria (R50), feita depois do uso.
- \- Senha esquecida e troca de número dependem da diretoria, porque não há
  autoatendimento (fora do escopo).

## Notas de implementação

- Tabela de links com token aleatório e só o hash guardado, `expires_at`, `used_at`,
  `revoked_at` e o WhatsApp usado; detalhar no questionário técnico.
