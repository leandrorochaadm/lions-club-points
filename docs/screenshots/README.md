# Prints do README

As seis imagens desta pasta aparecem na seção "🖥️ Telas" do `README.md` da raiz.

## Como regerar

Os prints saem da **conta de demonstração** (botão "Entrar na demonstração" na tela de
entrada), nunca de um clube real: o clube é fictício e o servidor o recria toda noite com
**massa fixa**, então a mesma tela produz sempre a mesma imagem, sem risco de publicar o
nome de um associado de verdade.

Largura de referência **360 px**, como o app é usado no celular. No Chrome:
DevTools (`F12`) → alternar dispositivo (`Ctrl+Shift+M`) → largura 360.

## Os arquivos

| Arquivo | Tela | Onde chegar |
|---|---|---|
| `ranking.png` | Ranking do ano | tela inicial |
| `nova-participacao.png` | Formulário de participação | ranking → "+ Nova participação" |
| `extrato.png` | Extrato de um associado | ranking → tocar num nome |
| `tabela-pontos.png` | Tabela de pontos do clube | ranking → "Tabela de pontos" |
| `participacao-detalhe.png` | Detalhe da participação | menu → Participações → tocar numa |
| `menu.png` | Menu do sistema | ícone no canto superior direito |

O nome do arquivo é o que vai para o `alt=` da imagem — trocar o conteúdo de um
print sem trocar o nome é o caminho para uma legenda que mente. Ao acrescentar uma
tela, use nome descritivo e acrescente a linha aqui.
