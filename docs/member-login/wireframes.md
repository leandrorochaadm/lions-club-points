# Wireframes (rascunho) — Lions Pontos: login do associado

Versão: 1.0 | Data: 03/12/2026

Uso interno. Base para o PWA preto e branco que vai para aprovação (Parte 4 de
`docs/member-login/requirements.md`). Os `R` citados nas notas são as regras desse documento.

São 7 telas, e não as 5 do padrão: a enquete (H8) trouxe duas telas novas, e as duas
entraram sem tirar nenhuma das anteriores (decisão de 03/12/2026).

---

## Convenções de notação

Uma notação só, do começo ao fim. Cada símbolo tem tradução direta no PWA.

| Notação | Significa | Vira no PWA |
|---|---|---|
| `[ Texto ]` | Botão | `<button>` |
| `[ Texto ]→3` | Botão que navega para a tela 3 | `<button>` com navegação |
| `[ Texto ]→Nome` | Botão que navega para uma tela não desenhada (ver o mapa de navegação) | `<button>` com navegação |
| `(•) Opção` / `( ) Opção` | Rádio marcado / desmarcado | `input[type=radio]` |
| `[x] Opção` / `[ ] Opção` | Checkbox marcado / desmarcado | `input[type=checkbox]` |
| `___________` | Campo de texto | `input[type=text]` |
| `Label: ___________` | Campo com rótulo | `label` + `input` |
| `▼ Selecione` | Lista suspensa | `select` |
| `< Voltar` | Voltar para a tela anterior | botão de voltar |
| `▓▓▓▓▓` | Área de imagem | retângulo cinza com o texto "imagem" |
| `═════` | Divisória | `<hr>` |
| `• item` | Item de lista | `<li>` |
| `#N` | Âncora/ID da tela | rota do PWA |
| `≡` | Menu | botão de menu |

**Regras:**
- Larguras fixas em 40 colunas — é a proporção de tela de celular.
- Sem cor, sem sombra, sem ícone decorativo. Só estrutura.
- Todo elemento que navega leva `→N` apontando para o número da tela destino, ou `→Nome`
  quando a tela destino não é desenhada.
- Se um elemento tem regra de negócio, marque com `*` e explique abaixo do quadro.
- Pontos que "não contam" (pendente, recusada e cancelada) aparecem entre parênteses: no
  PWA, em cinza (R29).

---

## Mapa de navegação

```
Entrar ──→ 1 Criar cadastro ──→ Entrar (aguardando aprovação)
Entrar ──→ 2 Eventos para marcar presença ──→ 3 Minhas presenças
                                          ├─→ 6 Responder enquete
                                          └─→ Meu acesso
Link de acesso recebido ──→ Criar senha pelo link ──→ 2
Link da enquete recebido ──→ (Entrar, se ainda não entrou) ──→ 6
Tela inicial (diretoria) ──→ 4 Aprovações pendentes
                         ├─→ Nova reunião (fica na tela inicial)
                         └─→ Cadastro de evento ──→ 7 Resultado da enquete
Cadastro do associado (diretoria) ──→ 5 Link de acesso
```

No Android, com o aplicativo na tela inicial, o link de acesso e o link da enquete abrem
direto no aplicativo; sem ele, e no iPhone, abrem no navegador (R71).

Entrar, Criar senha pelo link, Meu acesso, Nova reunião e Cadastro de evento não são
desenhadas: são formulários curtos, já descritos campo a campo na Parte 3 dos requisitos.

---

## Tela 1 — Criar cadastro  `#1`

```
┌──────────────────────────────────────┐
│ < Voltar→Entrar   Criar cadastro     │
├──────────────────────────────────────┤
│                                      │
│ CEP (se souber)                      │
│ _____________  *1                    │
│                                      │
│ Estado            Cidade             │
│ ▼ Rondônia        ▼ Ji-Paraná        │
│                                      │
│ Seu clube *2                         │
│ ( ) Lions Clube Ji-Paraná Centro     │
│ (•) Lions Clube de Ji-Paraná         │
│                                      │
│ Nome e sobrenome *3                  │
│ ______________________________       │
│                                      │
│ WhatsApp com DDD *4                  │
│ (__) _____-____                      │
│                                      │
│ Senha *5                             │
│ ______________________________       │
│                                      │
│ Senha de novo                        │
│ ______________________________       │
│                                      │
│ [      Enviar cadastro      ]→Entrar │
└──────────────────────────────────────┘
```

**Notas:**
- `*1` CEP opcional; preenche Estado e Cidade (R05). Não encontrado: "CEP não encontrado.
  Escolha o estado e a cidade." e as listas ficam livres (R07).
- `*2` Clubes da cidade em ordem alfabética, um só (R08). Cidade sem clube: "Ainda não há
  clube desta cidade no aplicativo." no lugar da lista (R09).
- `*3` Nome repetido no clube: "Já existe um associado com este nome no clube. Use outro
  sobrenome ou fale com a diretoria: talvez ela já tenha feito o seu cadastro." (R11).
- `*4` WhatsApp em uso: "Este WhatsApp já está em uso. Use outro número ou fale com a
  diretoria." (R12).
- `*5` Pelo menos 8 caracteres, de qualquer tipo; senão "A senha precisa ter pelo menos 8
  caracteres." Senha de novo diferente: "As senhas não são iguais."

**Estados:**
- Carregando CEP: o campo Cidade mostra "Buscando...".
- Enviando: botão vira "Enviando..." e não aceita outro toque.
- Sem internet: "Sem internet. Confira a conexão e tente de novo."
- Erro ao enviar: "Não foi possível enviar o cadastro. Tente de novo."
- Sucesso: "Cadastro enviado. Agora é só esperar a diretoria do seu clube aprovar." →
  Entrar (R13).

---

## Tela 2 — Eventos para marcar presença  `#2`

```
┌──────────────────────────────────────┐
│ ≡→menu   Eventos                     │
├──────────────────────────────────────┤
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ Jantar de confraternização *5    │ │
│ │ 27/12 · Responda até 26/12       │ │
│ │ Você respondeu: Vou, leva 2      │ │
│ │ [ Responder ]→6                  │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Bingo beneficente *6             │ │
│ │ 23/12 · Cancelado                │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Reunião de 15 de dezembro        │ │
│ │ 15/12 · 10 pontos                │ │
│ │ Pendente        [ Desfazer ] *2  │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Reunião de 18 de dezembro        │ │
│ │ 18/12 · 10 pontos                │ │
│ │ [ Marcar presença ] *1           │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Campanha do agasalho · 10 pontos │ │
│ │ 20/12  Aprovada                  │ │
│ │ 21/12  [ Marcar presença ] *3    │ │
│ │ 22/12  abre em 22/12             │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Campanha de 9 de dezembro        │ │
│ │ 09/12 · 10 pontos                │ │
│ │ Recusada *4                      │ │
│ │ Sua presença foi recusada.       │ │
│ │ Fale com a diretoria.            │ │
│ └──────────────────────────────────┘ │
├──────────────────────────────────────┤
│ Menu ≡: Eventos · Minhas             │
│         presenças→3 · Meu acesso     │
└──────────────────────────────────────┘
```

**Notas:**
- Desenho feito com "hoje" em 21/12.
- Mostra os eventos do clube do associado, do dia do evento até 30 dias depois do último
  dia (R18 a R20). Evento futuro não aparece com botão de presença (R19).
- `*1` Marcar deixa a presença pendente, sem contar pontos (R22). Já existe presença
  daquele dia (dele ou lançada pela diretoria): sem botão, só a situação (R24).
- `*2` "Desfazer" só na pendente (R23).
- `*3` Evento de vários dias: uma linha por dia; cada dia abre na própria data (R21).
- `*4` Recusada: sem botão para marcar de novo (R25).
- `*5` Evento com enquete: aparece desde o cadastro, com o prazo em destaque e a resposta
  atual, se houver (R52, R63). No dia do evento, o cartão passa a mostrar "Marcar
  presença", como os outros (R65).
- `*6` Evento com enquete cancelado: fica até a data dele, só com "Cancelado", sem botão
  (R53, R66). Evento sem enquete cancelado sai da lista (R53).

**Estados:**
- Carregando: a lista mostra "Carregando...".
- Vazio: "Nenhum evento aberto para marcar presença agora."
- Sem internet: "Sem internet. Confira a conexão e tente de novo."
- Erro: "Não foi possível carregar os eventos. Tente de novo." + `[ Tentar de novo ]`.
- Sucesso ao marcar: o cartão passa a mostrar "Pendente".

---

## Tela 3 — Minhas presenças  `#3`

```
┌──────────────────────────────────────┐
│ < Voltar→2   Minhas presenças        │
├──────────────────────────────────────┤
│                                      │
│ (•) Todas      ( ) Pendentes         │
│ ( ) Aprovadas  ( ) Recusadas         │
│ ( ) Canceladas                       │
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ Reunião de 12 de agosto          │ │
│ │ 12/08 · Pendente · (10 pontos) *1│ │
│ │                    [ Desfazer ]  │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Campanha de 9 de agosto          │ │
│ │ 09/08 · Recusada · (10 pontos) *1│ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Reunião de 7 de agosto           │ │
│ │ 07/08 · Cancelada ·(10 pontos) *4│ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Reunião de 5 de agosto           │ │
│ │ 05/08 · Aprovada · 10 pontos     │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Reunião de 1º de agosto *2       │ │
│ │ 01/08 · Aprovada · 10 pontos     │ │
│ └──────────────────────────────────┘ │
│                                      │
│          [ Ver mais ] *3             │
└──────────────────────────────────────┘
```

**Notas:**
- Todas as presenças, de todos os anos, da mais recente para a mais antiga (R27).
- `*1` Pendente e recusada: pontos em cinza (R29). "Desfazer" só na pendente (R30).
- `*2` Presença lançada pela diretoria aparece como "Aprovada" (R27).
- `*3` 20 por vez; "Ver mais" traz as próximas 20 e some quando acabam (R27).
- `*4` Presença de evento cancelado: "Cancelada", pontos em cinza (R29, R57). Só o
  associado vê (R31).

**Estados:**
- Carregando: a lista mostra "Carregando...".
- Vazio: "Você ainda não tem presenças."
- Filtro sem resultado: "Nenhuma presença nesta situação."
- Sem internet: "Sem internet. Confira a conexão e tente de novo."
- Erro: "Não foi possível carregar as suas presenças. Tente de novo." + `[ Tentar de novo ]`.

---

## Tela 4 — Aprovações pendentes  `#4`

```
┌──────────────────────────────────────┐
│ < Voltar   Aprovações pendentes      │
├──────────────────────────────────────┤
│                                      │
│ 33 presenças e 1 cadastro            │
│ para aprovar *1                      │
│══════════════════════════════════════│
│ PRESENÇAS *2                         │
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ Reunião de 5 de agosto (25)      │ │
│ │         [ Aprovar todas ] *3     │ │
│ │ • Ana Lima  [Aprovar] [Recusar]  │ │
│ │ • João Silva [Aprovar] [Recusar] │ │
│ │ • ... (mais 23)                  │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Campanha de 9 de agosto (8)      │ │
│ │         [ Aprovar todas ]        │ │
│ │ • Pedro Alves [Aprovar] [Recusar]│ │
│ │ • ... (mais 7)                   │ │
│ └──────────────────────────────────┘ │
│══════════════════════════════════════│
│ CADASTROS *4                         │
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ Carlos Pereira                   │ │
│ │ Lions Clube de Ji-Paraná         │ │
│ │ WhatsApp: (69) 99999-0000        │ │
│ │        [Aprovar] [Recusar]       │ │
│ └──────────────────────────────────┘ │
└──────────────────────────────────────┘
```

**Notas:**
- `*1` O mesmo número aparece na tela inicial e leva a esta tela (R38).
- `*2` Grupos por evento, do evento mais antigo para o mais recente (R34). Evento
  cancelado não aparece (R54).
- `*3` Aprova todas as pendentes daquele evento de uma vez (R35). Recusar uma presença tira
  os pontos e o associado vê "Recusada" (R36).
- `*4` Cadastros do mais antigo para o mais recente, com nome, clube e WhatsApp (R37).
  Aprovar libera a entrada (R13); recusar, ver R03 e R14.

**Estados:**
- Carregando: a lista mostra "Carregando...".
- Vazio: "Nenhuma aprovação pendente."
- Sem internet: "Sem internet. Confira a conexão e tente de novo."
- Erro: "Não foi possível carregar as aprovações. Tente de novo." + `[ Tentar de novo ]`.
- Sucesso ao aprovar ou recusar: o item sai da lista e o número diminui.

---

## Tela 5 — Link de acesso  `#5`

```
┌──────────────────────────────────────┐
│ < Voltar   Link de acesso            │
├──────────────────────────────────────┤
│                                      │
│ João Silva                           │
│ Lions Clube de Ji-Paraná             │
│                                      │
│ [   Gerar link de acesso   ] *1      │
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ Link gerado às 10h de 03/12      │ │
│ │ Vale até 10h de 04/12 *2         │ │
│ │ [ Copiar ]  [ Enviar ]           │ │
│ │ [ Cancelar link ] *3             │ │
│ └──────────────────────────────────┘ │
│══════════════════════════════════════│
│ LINKS ANTERIORES *4                  │
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ Usado às 9h de 02/12             │ │
│ │ WhatsApp: (69) 98888-1111        │ │
│ │              [ Tirar acesso ]    │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Gerado às 8h de 01/12            │ │
│ │ Cancelado                        │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Gerado às 14h de 20/11           │ │
│ │ Venceu sem uso                   │ │
│ └──────────────────────────────────┘ │
└──────────────────────────────────────┘
```

**Notas:**
- Aberta a partir do cadastro do associado, só pela diretoria.
- `*1` Gera o link e oferece copiar ou enviar (R47). No Android, com o aplicativo na tela
  inicial, o link abre direto nele (R71).
- `*2` Vale uma vez e por 24 horas (R48).
- `*3` Só aparece enquanto o link não foi usado (R49).
- `*4` Mostra quando e com que WhatsApp cada link foi usado; "Tirar acesso" apaga o
  WhatsApp e a senha e tira quem entrou (R50).

**Estados:**
- Gerando: botão vira "Gerando..." e não aceita outro toque.
- Sem links anteriores: a seção "Links anteriores" não aparece.
- Sem internet: "Sem internet. Confira a conexão e tente de novo."
- Erro: "Não foi possível gerar o link. Tente de novo."

---

## Tela 6 — Responder enquete  `#6`

```
┌──────────────────────────────────────┐
│ < Voltar→2   Enquete                 │
├──────────────────────────────────────┤
│                                      │
│ Campanha do agasalho                 │
│ 20 a 22/12                           │
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ RESPONDA ATÉ 1 DIA ANTES DE      │ │
│ │ CADA DIA *1                      │ │
│ └──────────────────────────────────┘ │
│                                      │
│ 20/12 · encerrada em 19/12 *2        │
│   Você respondeu: Não vou            │
│                                      │
│ 21/12 · responda até 20/12           │
│   (•) Vou     ( ) Não vou            │
│                                      │
│ 22/12 · responda até 21/12           │
│   ( ) Vou     (•) Não vou            │
│                                      │
│ Quantas pessoas você leva junto? *3  │
│ [ 2 ]                                │
│                                      │
│ Responder "Vou" não marca a sua      │
│ presença. *4                         │
│                                      │
│ [      Enviar resposta      ]→2      │
└──────────────────────────────────────┘
```

**Notas:**
- Aberta pelo link da enquete ou pelo cartão do evento na Tela 2 (R61). Quem ainda não
  entrou passa por Entrar e volta direto para cá (R61).
- `*1` Prazo em destaque (R63). No evento de um dia: "RESPONDA ATÉ 19/12".
- `*2` Evento de vários dias: uma resposta por dia, cada dia com o próprio prazo (R64).
  Dia com o prazo vencido mostra só a resposta dada, sem opção.
- `*3` Um número só para o evento inteiro; aparece quando há algum "Vou" (R62, R64).
  Número inteiro, 0 ou mais, sem limite.
- `*4` "Vou" não conta presença; no dia, o associado marca a presença na Tela 2 (R65).

**Estados:**
- Carregando: a tela mostra "Carregando...".
- Prazo vencido em todos os dias: "Enquete encerrada.", sem botão de enviar (R63).
- Evento cancelado: "Este evento foi cancelado.", sem opções (R66).
- Enviando: botão vira "Enviando..." e não aceita outro toque.
- Sem internet: "Sem internet. Confira a conexão e tente de novo."
- Erro: "Não foi possível enviar a sua resposta. Tente de novo."
- Sucesso: "Resposta enviada. Você pode mudar até 21/12." → Tela 2.

---

## Tela 7 — Resultado da enquete  `#7`

```
┌──────────────────────────────────────┐
│ < Voltar   Jantar de confraternização│
├──────────────────────────────────────┤
│                                      │
│ 20/12 · Responda até 19/12           │
│ TOTAL: 46 pessoas *1                 │
│ [ Copiar link ]  [ Enviar link ] *2  │
│══════════════════════════════════════│
│ SEM RESPOSTA (12) *3                 │
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ Antônio Costa                    │ │
│ │ [Vou] [Não vou]                  │ │
│ └──────────────────────────────────┘ │
│ ┌──────────────────────────────────┐ │
│ │ Carlos Pereira                   │ │
│ │ [Ligar] [WhatsApp]               │ │
│ │ [Vou] [Não vou] *4               │ │
│ └──────────────────────────────────┘ │
│ • ... (mais 10)                      │
│══════════════════════════════════════│
│ VÃO (18) *5                          │
│ • João Silva (+2)                    │
│ • Presidente Lima (+1)               │
│ • ... (mais 16)                      │
│                                      │
│ NÃO VÃO (5)                          │
│ • Pedro Alves                        │
│ • ... (mais 4)                       │
└──────────────────────────────────────┘
```

**Notas:**
- Aberta pelo cadastro do evento com enquete, só pela diretoria (R58).
- `*1` Total do evento inteiro: quem vai mais as pessoas que cada um leva (R67).
- `*2` Copia ou compartilha o link da enquete (R70). No Android, com o aplicativo na tela
  inicial, o link abre direto nele (R71).
- `*3` Todos os associados do clube sem resposta, em ordem alfabética (R68). Quem não tem
  acesso, como o Antônio, aparece só com o nome, sem "Ligar" e "WhatsApp".
- `*4` A diretoria marca a resposta de qualquer associado; com "Vou", pergunta quantas
  pessoas ele leva. A diretoria também responde por si (R69).
- `*5` Evento de vários dias: no lugar de "Vão" e "Não vão", uma seção por dia, só com os
  nomes de quem vai e de quem não vai, sem quantidade por dia. O total continua sendo do
  evento inteiro (R67).

**Estados:**
- Carregando: a tela mostra "Carregando...".
- Todos responderam: a seção "Sem resposta" mostra "Todos responderam."
- Sem internet: "Sem internet. Confira a conexão e tente de novo."
- Erro: "Não foi possível carregar a enquete. Tente de novo." + `[ Tentar de novo ]`.
- Sucesso ao marcar uma resposta: o nome sai de "Sem resposta" e o total muda.

---

## Checklist antes de virar PWA

- [x] Telas principais desenhadas (não o app inteiro): 7, com a exceção explicada no topo
- [x] Todo botão de navegação tem `→N`
- [x] Todas as telas do mapa de navegação existem no arquivo (as não desenhadas estão
      justificadas abaixo do mapa)
- [x] Estados de carregando, vazio e erro descritos em cada tela
- [x] Regras marcadas com `*` explicadas
- [x] Nenhuma decisão de cor, fonte ou efeito foi tomada aqui

---

## Especificação do PWA de entrega

O que o cliente recebe, gerado a partir deste rascunho:

| Aspecto | Regra |
|---|---|
| Formato | PWA simples (HTML/CSS/JS estático), navegável no celular |
| Cor | Preto e branco apenas (cinza só nos pontos que não contam, R29) |
| Efeitos | Nenhum — sem sombra, gradiente, animação, transição |
| Imagem | Nenhuma. Retângulo cinza com o texto "imagem" |
| Fonte | Uma só, tamanho padrão |
| Navegação | Botões clicáveis entre as telas, seguindo os `→N` |
| Cobertura | As mesmas 7 telas deste arquivo |
| Entrega | Link publicado, não arquivo anexo |
