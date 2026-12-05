# Avisos de aprovações pendentes

Origem: docs/member-login/requirements.md, v1.4, hash e85f7c0f8570

## REQ-038 Número de Aprovações pendentes [pronto]

Fonte: docs/member-login/requirements.md, Tela Aprovações pendentes, R38 (H4, H1).
Implementado: sim (passo approval_notices/01, impressão 172fcaceb9bb)

O sistema deve mostrar à Diretoria, na tela inicial, o número de Aprovações pendentes, separando Presenças e Pedidos
de cadastro. Quando a Diretoria tocar no número, o sistema deve abrir Aprovações pendentes.

Cenários:
- 25 Presenças pendentes e 2 Pedidos de cadastro: "25 presenças e 2 cadastros para aprovar"
- 5 Presenças pendentes e 0 pedidos: "5 presenças para aprovar"
- Diretoria toca no número: abre Aprovações pendentes com 27 itens

## REQ-039 Aviso de pendências no celular da Diretoria [pronto]

Fonte: docs/member-login/requirements.md, Tela Aprovações pendentes, R39 (H4).
Implementado: sim (passo approval_notices/06, impressão 17a26782b2a3)

Quando houver Aprovações pendentes, o sistema deve mandar à Diretoria um aviso só no celular, agrupando Presenças e
Pedidos de cadastro, 1 hora depois do último pedido ou Presença marcada; um pedido novo antes disso adia o aviso para
1 hora depois dele. Enquanto ainda houver pendências, o sistema deve mandar o aviso de novo todos os dias às 9h00, no
Horário do clube (REQ-073). Sem pendências, o sistema não deve mandar aviso.

Cenários:
- última Presença marcada às 21h30, nada novo depois: 1 aviso às 22h30 "25 presenças para aprovar", não 25 avisos
- última Presença às 21h30, às 22h29 nenhum aviso ainda: 0 avisos
- na mesma noite, 2 Pedidos de cadastro e 25 Presenças, o último às 21h30: 1 aviso às 22h30 "25 presenças e 2
  cadastros para aprovar"
- Presença às 21h30 e outra às 22h00: 1 aviso às 23h00
- Diretoria aprova 20 de 25 na noite: aviso às 9h00 do dia seguinte "5 presenças para aprovar", repetido às 9h00 até
  sobrar 0
- Diretoria aprova as 25 antes da manhã seguinte: 0 avisos às 9h00
- Clube em Ji-Paraná: aviso diário às 9h00 de Rondônia, 10h00 em Brasília

## REQ-040 Passo a passo no iPhone [pronto]

Fonte: docs/member-login/requirements.md, Tela Aprovações pendentes, R40 (H4).
Implementado: sim (passo approval_notices/02, impressão b2b9eba3d722)

Quando alguém da Diretoria entrar pela primeira vez num iPhone, o sistema deve mostrar um passo a passo curto para
colocar o aplicativo na tela inicial. O número de Aprovações pendentes (REQ-038) deve funcionar sempre, com ou sem o
aplicativo na tela inicial: o sistema deve mostrá-lo nos dois casos.

Cenários:
- presidente entra pela primeira vez num iPhone: 1 passo a passo mostrado
- presidente entra pela segunda vez no mesmo iPhone: 0 passos a passo
- secretário entra pela primeira vez num Android: 0 passos a passo
- presidente no iPhone sem o aplicativo na tela inicial: 0 avisos no celular, número "25 presenças para aprovar" na
  tela inicial
