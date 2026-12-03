# Requisitos — Lions Pontos

_Primeiro cliente: Lions Clube de Ji-Paraná_

_Levantado em 28/07/2026 · Última atualização em 28/07/2026_
_Entrevistado: Leandro, solicitante e responsável pelo desenvolvimento_
_Pendente de validação com o presidente e o secretário do clube_

## Problema e objetivos

Hoje a presença dos associados fica registrada apenas nas atas em papel. No fim do
ano o secretário relê o ano inteiro e soma tudo à mão numa planilha, para apurar o
prêmio de **associado mais atuante**. É um trabalho concentrado, demorado e sujeito
a esquecimento — e, como decide uma premiação, um erro vira injustiça.

O clube quer que a pontuação seja lançada ao longo do ano, fique visível para todos
e tenha rastro de cada lançamento, para responder a dúvidas e reclamações.

O sistema não atende um clube só: é uma **plataforma para vários clubes**. Cada clube
tem seus associados, suas atividades e seu ranking, e **nunca enxerga os dados de
outro clube**.

**Vamos saber que deu certo quando:** no fim do ano leonístico o secretário abrir o
sistema e já ter o ranking pronto, sem precisar reler as atas nem somar na planilha — e
quando, ao longo do ano, os associados acompanharem a própria pontuação sem precisar
perguntar a ninguém.

## Como funciona hoje

1. O clube realiza uma reunião ou evento.
2. O secretário anota a presença dos associados na ata, em papel.
3. As atas ficam guardadas ao longo do ano.
4. No fim do ano, o secretário relê todas as atas.
5. Ele soma a participação de cada associado à mão, numa planilha.
6. O total define quem é o associado mais atuante e recebe a premiação.

```mermaid
flowchart TD
    A[Clube realiza reunião ou evento] --> B[Secretário anota presença na ata em papel]
    B --> C[Atas guardadas ao longo do ano]
    C --> D[Fim do ano: secretário relê todas as atas]
    D --> E[Soma à mão numa planilha]
    E --> F[Total define o associado mais atuante]
    F --> G[Premiação no fim do ano]
```

**O que dói:** todo o esforço se concentra no fim do ano; presença esquecida na ata
não tem como ser recuperada; ninguém acompanha a própria pontuação durante o ano.

## Pessoas envolvidas

| Quem | O que faz | Decide/aprova algo? |
|------|-----------|---------------------|
| Administrador da plataforma | Acompanha os clubes cadastrados; bloqueia clube se necessário, reabre ano encerrado e socorre clube sem acesso | Sim — mas só em situações excepcionais |
| Presidente do clube | Cadastra o clube na plataforma; lança e corrige como o secretário; administra quem tem acesso; encerra o ano leonístico | Sim — é quem encerra o ano e define o resultado oficial |
| Secretário do clube | Registra presença nas atividades e lança os pontos do seu clube; também administra quem tem acesso | Sim — é a fonte oficial do lançamento |
| Associado | Consulta a própria pontuação e a dos demais associados do seu clube, pelo link, sem senha e sem se cadastrar | Não |

## Requisitos

### Essencial (1ª versão)

O clube decidiu entregar tudo de uma vez, sem fatiar em etapas.

1. **Cadastro de clube na plataforma** — o clube entra **por convite do administrador**, e
   por nenhum outro caminho. Quem recebe o link cria a própria conta, com senha escolhida
   por ele, informa nome e WhatsApp e escolhe se é presidente ou secretário; em seguida
   cadastra o clube, informando nome, cidade, divisão, distrito, CNPJ e endereço completo.
   O acesso é liberado na hora, sem aprovação posterior, e o sistema já emite o convite do
   cargo oposto para a outra pessoa do clube. O administrador da plataforma pode bloquear
   um clube depois, se for necessário.
   - _Pronto quando:_ um segundo clube recebe o convite, cadastra-se, entra no mesmo
     instante, recebe seu próprio endereço de ranking, cadastra seus associados, e nem ele
     enxerga os dados do Lions de Ji-Paraná nem o contrário.
   - _Pronto quando:_ quem está logado sem convite não alcança o cadastro de clube por
     caminho nenhum — nem por botão na tela, nem digitando o endereço.
2. **Manter a lista de associados** — incluir com nome e sobrenome, alterar, e marcar quem
   saiu do clube. O nome e sobrenome é o que diferencia dois associados de mesmo primeiro
   nome. No primeiro uso, o secretário pode colar a lista inteira de uma vez, um nome por
   linha, em vez de cadastrar um a um.
   - _Pronto quando:_ o secretário cola os 21 a 50 associados do clube de uma só vez e
     consegue, depois, corrigir um nome e marcar um associado como fora da disputa.
3. **Manter os tipos de atividade do clube** — cada clube cria seus próprios tipos
   (reunião ordinária, evento, campanha...) e define quanto cada um vale por padrão. O
   clube já nasce com os tipos "Reunião ordinária", "Evento" e "Campanha" prontos, livres
   para alterar ou apagar, para ninguém encontrar uma tela vazia no primeiro uso.
   - _Pronto quando:_ um clube recém-cadastrado já consegue cadastrar uma atividade sem
     precisar criar tipo nenhum antes; e o clube que quiser muda o nome e o valor deles.
4. **Manter as atividades** — cadastrar reunião ou evento com nome, tipo, data e quanto
   vale em pontos; alterar e cancelar. A data é livre: pode ser passada, para recuperar a
   partir das atas o que já aconteceu. Há também um atalho de **nova reunião**, que já cria
   a atividade com o tipo padrão do clube e a data de hoje e leva direto para a tela de
   marcar presença — o caminho mais comum, feito num toque.
   - _Pronto quando:_ é possível cadastrar "Reunião de 5 de agosto, tipo Reunião
     ordinária, 10 pontos" e depois mudar o valor para 15 pontos.
   - _Pronto quando:_ no primeiro uso, o clube lança as reuniões de julho que já ocorreram
     e o ranking do ano fica completo desde o dia 1º.
   - _Pronto quando:_ ao fim de uma reunião comum, o secretário toca em "nova reunião" e cai
     direto na lista de presença, sem preencher formulário nenhum.
5. **Marcar presença numa atividade** — abrir a atividade e tocar nos nomes de quem
   participou, pelo celular. Na mesma tela há a opção de **marcar todos** e de **desmarcar
   todos**, para o secretário partir do cenário que der menos trabalho: numa reunião cheia,
   marca todos e tira os faltantes; num evento com poucos presentes, desmarca todos e marca
   só quem foi.
   - _Pronto quando:_ ao fim de uma reunião, o secretário marca os presentes em menos de
     um minuto e os pontos aparecem no ranking na sequência.
   - _Pronto quando:_ numa reunião com 40 associados e 5 faltas, ele resolve a presença
     com 6 toques em vez de 35.
   - _Pronto quando:_ num evento com 40 associados e só 6 presentes, ele desmarca todos e
     marca os 6, sem precisar tocar nos outros 34.
6. **Ranking do clube no ano leonístico** — lista de **todos** os associados ativos daquele
   clube que estão concorrendo, do primeiro ao último colocado, sem corte, ordenada por
   pontos, com desempate por número de participações. O presidente e o secretário em
   exercício não aparecem: eles não concorrem ao prêmio enquanto estiverem no cargo. Cada linha mostra a posição, os pontos e o número de
   participações, para o desempate ficar claro. Quem ainda não pontuou também aparece, com
   zero. Empatados dividem a mesma posição e, se empatarem também nas participações, saem
   em ordem alfabética. Cada ano tem seu
   próprio link (`.../modelo-7k2m/2026-2027`); o link sem ano abre o ano em
   andamento; um botão leva à tabela de pontos; e
   dentro da tela um filtro troca de ano, mostrando só os anos com atividade lançada.
   - _Pronto quando:_ qualquer associado abre o link do seu clube e vê a mesma ordem que
     o secretário obteria somando à mão — e só nomes do próprio clube; e ao mandar o link
     do ano passado no grupo, quem abrir cai direto no ranking daquele ano.
7. **Tabela de pontos** — tela que mostra quanto vale cada coisa no clube: os tipos de
   atividade e os motivos de lançamento avulso, com seus valores, em **ordem alfabética**.
   É aberta a quem tem o link, como o ranking, e se chega nela por um botão na tela do
   ranking.
   - _Pronto quando:_ um associado que abriu o ranking toca no botão e vê, numa tela só,
     que reunião ordinária vale 10 pontos, evento vale 20 e trazer associado novo vale 20,
     com os itens listados em ordem alfabética.
   - _Pronto quando:_ o clube altera o valor de um tipo e a tabela passa a mostrar o valor
     novo, sem ninguém precisar atualizar nada à mão.
8. **Extrato do associado, a partir do ranking** — tocar no nome de um associado no
   ranking abre a lista do que ele fez no ano — atividades de que participou e
   lançamentos avulsos —, cada item com **data, tipo (ou motivo) e pontuação**, mais a
   observação nos lançamentos avulsos, e o total.
   O extrato de quem não aparece no ranking — quem saiu do clube e os dirigentes do ano — é
   alcançado pela lista de associados, e só por quem tem acesso ao clube: o secretário abre o
   cadastro da pessoa e vê o extrato dela por ali. Pelo link público, só se chega ao extrato
   de quem está no ranking.
   - _Pronto quando:_ diante de uma dúvida, o secretário toca no nome do associado no
     ranking e mostra, item a item, as atividades que formaram o total dele; e consegue
     fazer o mesmo, pela lista de associados, com alguém que já saiu do clube.
9. **Histórico dos lançamentos** — todo registro guarda quem fez e a data e hora, tanto
   no lançamento original quanto em cada alteração e cancelamento posterior. Vale para
   associados, tipos de atividade, atividades e presenças.
   - _Pronto quando:_ depois de corrigir uma presença lançada errado, é possível ver o
     lançamento original (quem lançou e quando) e a correção (quem alterou, quando e o
     que mudou), sem que o registro anterior tenha sido apagado.
10. **Cancelar atividade** — ao cancelar, os pontos de todos os presentes deixam de contar
   no ranking, sem apagar o registro. Antes de concluir, o sistema avisa quantos
   associados perderão pontos e pede confirmação.
   - _Pronto quando:_ um evento cancelado some do ranking de todo mundo, mas continua
     aparecendo no histórico.
   - _Pronto quando:_ ao cancelar um evento com 30 presentes, aparece "30 associados vão
     perder 15 pontos cada" e nada acontece sem o segundo toque.
11. **Acesso** — cada clube tem seu link de ranking, legível por gente e gerado a partir do
    nome do clube com um código curto no fim (ex.: `modelo-7k2m`), aberto a quem
    o tiver; lançar e cadastrar exige entrar no sistema, e o acesso só vale para o próprio
    clube. Entra-se com usuário e senha.
    O próprio clube administra quem tem acesso: presidente e secretário **convidam** um ao
    outro, trocam quem são as duas pessoas na virada da diretoria e redefinem a senha um
    do outro, sem passar pelo administrador da plataforma. Quem recebe o convite cria a
    própria conta e escolhe a própria senha. Ao entrar, indica-se
    qual associado da lista é aquela pessoa — é esse vínculo que tira o presidente e o
    secretário do ranking —, e o sistema avisa, ali mesmo, que aquele associado sairá do
    ranking e não concorrerá ao prêmio deste ano. Toda criação, troca ou redefinição de
    acesso fica registrada no histórico.
    - _Pronto quando:_ um associado sem senha vê o ranking do clube dele, mas não consegue
      alterar nada; e um secretário logado não consegue abrir nem alterar dados de outro
      clube por nenhum caminho.
    - _Pronto quando:_ na virada do ano leonístico, o presidente que sai entrega o acesso
      ao novo presidente, e o que saiu deixa de conseguir lançar.
    - _Pronto quando:_ o secretário que esqueceu a senha volta a entrar no mesmo dia,
      resolvendo com o presidente, sem acionar ninguém de fora.
12. **Compartilhar o ranking** — gerar o ranking em formato de imagem ou texto pronto para
    colar no grupo de WhatsApp do clube. A mensagem traz os **3 primeiros colocados** e
    avisa que a lista completa está no link. No rodapé vem sempre o link do ranking, com um
    aviso curto de que qualquer um pode abrir quando quiser e de que o link nunca muda.
    - _Pronto quando:_ o secretário toca em compartilhar e cola no grupo um ranking legível
      no celular, sem precisar tirar print e recortar.
    - _Pronto quando:_ um associado que recebeu a mensagem toca no link do rodapé, abre o
      ranking sem senha e sem se cadastrar, e entende que pode voltar ali quando quiser.
13. **Encerrar o ano leonístico** — o presidente encerra o ano; o ranking congela como
    resultado oficial e ninguém mais lança nem altera nada daquele ano. Só o
    administrador da plataforma pode reabrir, e a reabertura fica registrada.
    - _Pronto quando:_ depois de encerrado 2026-2027 e entregue o prêmio, o secretário
      tenta lançar uma presença naquele ano e o sistema não deixa.
14. **Exportar os dados do ano** — baixar em planilha o ranking e a lista de atividades
    com seus presentes. Só quem está logado no clube pode exportar; o visitante que abre o
    ranking pelo link não tem essa opção.
    - _Pronto quando:_ o secretário baixa a planilha do ano e consegue abri-la no
      computador do clube, com os mesmos números que o sistema mostra.
    - _Pronto quando:_ alguém que abriu o ranking pelo link, sem estar logado, não encontra
      nem consegue acionar a exportação por nenhum caminho.
15. **Manter os motivos de lançamento avulso** — cada clube cria seus próprios motivos
    (trazer associado novo, participar de comissão, representar o clube, doar) e define
    quanto cada um vale por padrão, do mesmo jeito que faz com os tipos de atividade.
    - _Pronto quando:_ o clube cria o motivo "Trouxe associado novo" valendo 20 pontos e
      ele passa a ser oferecido na hora de lançar pontos avulsos; e o clube que quiser
      muda o nome e o valor depois.
16. **Lançamento avulso de pontos** — dar pontos por uma contribuição que não é presença em
    atividade, escolhendo um dos motivos cadastrados pelo clube. O valor vem do motivo e não
    pode ser alterado no lançamento; quem precisar de outro valor cria outro motivo. É
    obrigatório escrever uma observação curta dizendo o que aconteceu. Um mesmo lançamento
    pode contemplar vários associados de uma vez. Existe também uma tela com todos os
    lançamentos avulsos do ano, para conferência.
    - _Pronto quando:_ o secretário lança "trouxe associado novo, 20 pontos" para um
      associado, com a observação "trouxe o João Pereira", e isso aparece no extrato dele
      com data, motivo, observação e pontuação.
    - _Pronto quando:_ ao lançar, não há como digitar um valor diferente do definido no
      motivo escolhido.
    - _Pronto quando:_ uma comissão com 5 associados é lançada de uma só vez, escolhendo o
      motivo, a data e marcando os 5 nomes.
    - _Pronto quando:_ o presidente abre a lista de lançamentos avulsos do ano e vê, numa
      tela só, o que foi dado, para quem, por qual motivo e com qual observação.
17. **Instalar no celular** — o sistema convida quem entra pelo celular a colocar um ícone
    na tela inicial, para o secretário abrir direto, sem procurar o link no WhatsApp.
    - _Pronto quando:_ o secretário aceita o convite e passa a abrir o sistema pelo ícone
      do celular, sem digitar nem procurar endereço.
18. **Administração da plataforma** — área reservada ao administrador, para as três ações
    excepcionais que não cabem ao clube: bloquear (e desbloquear) um clube, reabrir um ano
    leonístico encerrado e devolver o acesso a um clube que ficou sem ninguém. Toda ação
    fica registrada no histórico.
    - _Pronto quando:_ o administrador bloqueia um clube e o ranking dele sai do ar, sem
      que nenhum dado seja apagado; e consegue desbloqueá-lo depois.
    - _Pronto quando:_ o administrador reabre um ano encerrado, o clube volta a poder
      lançar naquele ano, e fica registrado quem reabriu e quando.
    - _Pronto quando:_ diante de um clube sem ninguém com acesso, o administrador devolve
      o acesso a uma pessoa indicada pelo clube, com registro no histórico.

### Desejável

1. Filtrar o ranking por período menor (mês, trimestre) além do ano inteiro.
2. Marcar o vencedor de cada ano encerrado, para aparecer como campeão daquele ano.
3. Marcar presença sem internet, com envio automático quando a conexão voltar — útil se a
   reunião for em local sem sinal. Ficou de fora da 1ª versão pelo custo de construção.
4. Domínio próprio, com link mais apresentável e recuperação de senha por e-mail, sem
   depender do colega de clube nem do administrador da plataforma.

### Futuro

1. Login individual do associado. _Em andamento: ver `docs/member-login/requirements.md`._
2. Aviso automático (e-mail ou WhatsApp) sobre atividades e pontuação.
3. Relatório de prestação de contas no formato do distrito Lions.

## Não faz parte (por enquanto)

Nunca vai fazer parte, salvo decisão nova do clube:

- Escrever ou guardar a ata — a ata continua sendo feita fora do sistema, como hoje.
- Controlar mensalidades, cobranças ou qualquer parte financeira do clube.
- Ranking geral comparando clubes ou associados de clubes diferentes.
- Cobrança pelo uso da plataforma pelos clubes.
- Conferir se o CNPJ informado existe na Receita ou se quem cadastrou é mesmo da diretoria
  do clube — risco aceito conscientemente, controlado pelo bloqueio do administrador.

Fica de fora desta versão, mas está previsto em **Futuro**: login individual do associado,
avisos automáticos por e-mail ou WhatsApp e o relatório de prestação de contas do distrito.

## Regras de negócio

### O clube na plataforma

- Todo dado pertence a um clube: associados, tipos de atividade, atividades, presenças e
  histórico. Um clube nunca vê nem altera dados de outro.
- **O clube só entra na plataforma por convite.** O administrador emite um convite de
  fundador e o envia a quem vai operar o sistema; não há outra forma de cadastrar um
  clube. Quem recebe o link cria a própria conta, com senha escolhida por ele, e em
  seguida cadastra o clube — sem aprovação posterior de ninguém: terminado o cadastro, o
  clube já está de pé e já pode lançar.
- Quem aceita o convite **escolhe o cargo que ocupa**, presidente ou secretário. Os dois
  têm exatamente os mesmos poderes; o cargo serve para tirar a pessoa do ranking e para
  identificar quem é quem. Ao fim do cadastro, o sistema emite sozinho o convite do cargo
  oposto, para ser enviado à outra pessoa do clube.
- Um CNPJ só pode ter um clube na plataforma. A plataforma não verifica documento nem
  vínculo de diretoria — quem responde por isso é o administrador, ao decidir a quem
  entrega cada convite, e o controle posterior continua sendo o bloqueio do clube.
- Clube bloqueado pelo administrador não lança nada e seu ranking sai do ar; os dados
  continuam guardados.
- O administrador da plataforma participa de quatro momentos, e só o primeiro é rotina:
  emitir o convite de um clube novo, bloquear um clube, reabrir um ano encerrado e
  socorrer um clube que ficou sem nenhum acesso. Nenhum deles faz parte da rotina do
  clube já cadastrado.

### Quem entra e o que pode fazer

- Cada clube tem exatamente duas pessoas com acesso para lançar: o presidente e o
  secretário. Somente eles lançam ou corrigem participação.
- Cada acesso é vinculado a um associado da lista do clube, indicado na hora em que o acesso
  é concedido. É esse vínculo que identifica quem está no cargo e, portanto, fora do ranking.
- Ao conceder o acesso, o sistema avisa em texto claro que aquele associado sairá do ranking
  e não concorrerá ao prêmio do ano, e que suas presenças continuam sendo registradas. Texto
  sugerido: _"Ao receber o acesso, [Nome] sai do ranking e não concorre ao prêmio de
  associado mais atuante deste ano. As presenças dele continuam sendo registradas
  normalmente."_
- Só há um jeito de entrar: usuário e senha. O sistema não envia e-mails.
- O clube é autossuficiente: presidente e secretário **convidam** um ao outro, trocam quem
  ocupa esses acessos e redefinem a senha um do outro, sem o administrador. O convite é o
  caminho porque ninguém escolhe a senha de outra pessoa: quem recebe o link cria a
  própria conta. O administrador só é acionado se as duas pessoas perderem o acesso ao
  mesmo tempo — e essa devolução também fica registrada.

### O endereço do ranking

- O link do ranking de cada clube é fixo: uma vez criado, não muda.
- O link é legível por gente, montado a partir do nome do clube, com um código curto no
  fim para não ser adivinhável — por exemplo `modelo-7k2m`. O sistema gera esse
  endereço sozinho no momento do cadastro do clube.
- Quem tiver o link vê o ranking sem senha; quem não tiver não chega nele por adivinhação.
- Ver o ranking não exige estar logado. Entrar no sistema é necessário para cadastrar ou
  alterar dados e para exportar a planilha do ano.
- A tabela de pontos é pública como o ranking, alcançada por um botão na tela do ranking, e
  lista os tipos de atividade e os motivos de lançamento avulso em ordem alfabética, com os
  valores sempre atualizados.
- O associado não se cadastra na plataforma nem tem senha: ele é apenas cadastrado pelo
  clube e consulta o ranking pelo link.
- A tela do ranking mostra todas as posições; a mensagem compartilhada no WhatsApp mostra
  os 3 primeiros e remete ao link para a lista completa. São **posições**, e não nomes:
  empatados na terceira posição entram todos.
- A mensagem de compartilhamento traz, no rodapé, o link do ranking com um aviso curto de
  que qualquer um pode abrir quando quiser e de que o link nunca muda. Texto sugerido:
  _"Veja a lista completa e o ranking atualizado quando quiser: [link] — este link é sempre
  o mesmo, salve no celular."_
- Cada ano leonístico tem seu próprio link, com o ano no fim — por exemplo
  `modelo-7k2m/2026-2027`. Serve para mandar no grupo e a pessoa já cair no ano
  certo, sem precisar mexer em nada.
- O link sem o ano abre sempre o ano leonístico em andamento. É o link que o clube
  divulga uma vez e nunca mais precisa trocar.
- Dentro da tela, quem quiser ver outro ano troca pelo filtro, que mostra apenas os anos
  em que o clube teve alguma atividade lançada — nunca um ano vazio.

### Associados

- Cada associado é cadastrado com nome e sobrenome, o que evita confundir dois associados
  de mesmo primeiro nome na hora de marcar presença.
- Associado que entra no clube no meio do ano leonístico começa do zero e concorre em
  igualdade com os demais — não há ajuste proporcional.
- Associado que sai do clube durante o ano deixa de aparecer no ranking, mas todas as
  presenças dele continuam guardadas, e seu extrato segue acessível pela lista de
  associados.
- Associado que sai e depois volta é reativado e reaparece no ranking com todos os pontos
  que já tinha acumulado no ano — nada se perde no período em que esteve fora.

### Como se ganham pontos

- Cada clube cria seus próprios tipos de atividade e define quanto cada tipo vale. Ao se
  cadastrar, o clube já recebe três tipos prontos, que pode alterar ou apagar.
- Cada atividade tem um valor em pontos definido por quem a cadastra (reunião vale um
  valor, evento vale outro), partindo do valor padrão do tipo escolhido.
- Quem participa de uma atividade recebe os pontos daquela atividade.
- Presença é tudo ou nada: quem chega atrasado, mesmo no fim da reunião, recebe os pontos
  cheios da atividade. Não existe pontuação parcial.
- Além da presença em atividades, o clube pode lançar pontos avulsos por outras
  contribuições. Cada motivo é cadastrado pelo clube com um valor padrão, do mesmo modo que
  os tipos de atividade.
- O valor do lançamento avulso é sempre o do motivo escolhido e não pode ser alterado na
  hora de lançar. Precisou de valor diferente, cria-se outro motivo — assim a regra fica
  escrita para todo mundo, em vez de depender de quem lançou.
- Todo lançamento avulso exige uma observação curta dizendo o que aconteceu, e essa
  observação aparece no extrato do associado.
- Um lançamento avulso pode contemplar vários associados de uma vez, com o mesmo motivo,
  data e observação.
- Presidente e secretário podem lançar pontos avulsos, como fazem com a presença.
- Motivo excluído depois de já ter lançamentos: os lançamentos passados continuam com o
  motivo que tinham; o motivo apenas deixa de ser oferecido em novos lançamentos.
- Uma atividade pode ser cadastrada com data passada, para recuperar o que já aconteceu
  a partir das atas.

### O ranking e a premiação

- A contagem fecha por **ano leonístico** (julho a junho).
- O ranking é sempre do próprio clube, visível para todos, com a pontuação de todos; não
  existe comparação entre clubes.
- O ranking mostra todos os associados ativos que concorrem, da primeira à última posição,
  sem corte de quantidade. Quem ainda não pontuou aparece com zero, no fim da lista —
  decisão consciente do clube: ninguém fica de fora da lista, mesmo sem pontos.
- O presidente e o secretário em exercício não concorrem ao prêmio e não aparecem no
  ranking. A presença deles continua sendo lançada normalmente; os pontos apenas não valem
  para a disputa daquele ano.
- Como o cargo muda a cada ano, quem foi presidente ou secretário volta a concorrer no ano
  leonístico seguinte, se não estiver mais no cargo.
- O sistema guarda quem ocupou cada cargo em cada ano leonístico. O ranking de um ano
  passado continua sem os dirigentes daquele ano, mesmo depois que a diretoria mudar — um
  resultado já apurado nunca muda de composição.
- No fim do ano leonístico, o associado com mais pontos é o **associado mais atuante**.
- Em caso de empate em pontos, fica à frente quem tem mais participações. Contam como
  participação tanto as presenças em atividades quanto os lançamentos avulsos.
- Empatados também nas participações aparecem em ordem alfabética, para a lista ser sempre
  a mesma e ninguém se sentir prejudicado pela ordem.
- Quem empata divide a posição: dois em primeiro aparecem os dois como 1º, e o seguinte é o
  3º. Ninguém recebe posição melhor do que conquistou.
- Ano leonístico encerrado pelo presidente fica travado: ninguém lança nem altera nada
  daquele ano. Só o administrador da plataforma reabre, e a reabertura fica registrada.

### O rastro de tudo

- Todo lançamento guarda o rastro: quem lançou, a data e a hora, e — nas alterações — o
  que foi alterado. Nada é apagado; a correção fica ao lado do registro original.

## Quando dá errado

As situações abaixo não são o caminho normal; cada uma tem um desfecho definido pelo clube.
Os casos de entrada, saída e retorno de associado estão em **Regras de negócio**, porque lá
são rotina, não exceção.

- **Atividade cancelada depois de a presença já ter sido lançada** → a atividade é
  cancelada e os pontos de todos os presentes deixam de contar, saindo do ranking.
- **Lançamento errado** → secretário ou presidente corrigem; a correção fica registrada
  com quem fez e quando, sem apagar o que havia antes.
- **Clube bloqueado pelo administrador** → ninguém do clube consegue lançar e o ranking
  sai do ar; os dados continuam guardados, e o bloqueio fica registrado.
- **Tentativa de cadastrar um clube com CNPJ já existente** → o sistema avisa que aquele
  clube já está na plataforma e orienta a pessoa a procurar, dentro do próprio clube, quem
  já tem o acesso. O sistema não revela quem é.
- **Secretário esqueceu a senha** → o presidente redefine o acesso dele ali mesmo, sem
  depender de ninguém de fora; a redefinição fica registrada no histórico.
- **As duas pessoas do clube perderam o acesso** → aí sim o administrador da plataforma
  devolve o acesso, também com registro no histórico.
- **Tentativa de acessar outro clube** → o sistema não mostra nada; o acesso vale só para
  o clube de quem entrou.
- **Tentativa de lançar em ano já encerrado** → o sistema não permite e explica que o ano
  foi encerrado; o clube precisa pedir a reabertura ao administrador da plataforma.
- **Alguém abre o link de um ano em que o clube não teve atividade** → o sistema avisa que
  não há atividades naquele ano e oferece os anos que existem.
- **Tipo de atividade excluído depois de já ter atividades** → as atividades passadas
  continuam com o tipo que tinham; o tipo apenas deixa de ser oferecido em novos cadastros.

## Informações e volume

- **Associados**: entre 21 e 50 pessoas. A lista existe hoje só no papel, então o cadastro
  inicial é feito colando os nomes de uma vez, a partir do que está escrito no caderno.
- **Atividades**: de 2 a 4 por mês (reuniões e um evento eventual) — algo como 30 a 50
  atividades por ano leonístico.
- **Uso simultâneo**: baixo. O lançamento é feito por uma pessoa por vez; a consulta ao
  ranking pode acontecer em qualquer momento, por qualquer associado.
- **Dados do associado**: nome e sobrenome, e a situação (ativo ou fora da disputa) — o
  clube não quer telefone, e-mail nem foto, para o cadastro ser rápido de digitar.
- **CNPJ do clube**: obrigatório no cadastro, e único na plataforma.
- **Dados que o clube lida**: nome do associado, situação (ativo ou não), tipos de
  atividade do clube, atividades com data, tipo e valor em pontos, e a lista de presentes
  em cada atividade.
- **Clubes**: começa com o Lions de Ji-Paraná; a plataforma precisa suportar novos clubes
  entrando ao longo do tempo, cada um com esse mesmo volume.
- **Dados do clube no cadastro**: nome do clube, cidade, divisão, distrito,
  CNPJ, endereço completo do clube, nome e WhatsApp do presidente, nome e WhatsApp do
  secretário.

## Limites

- O sistema será um site que também funciona como aplicativo no celular, feito pelo
  Leandro.
- O prazo pretendido era o início do ano leonístico, que já passou: o sistema entra em uso
  com o ano 2026-2027 em andamento, e quanto antes entrar, menos ata haverá para recuperar.
- Quem lança é gente que não tem intimidade com sistemas: as telas precisam ser óbvias,
  com poucos passos e sem termos difíceis.
- O clube precisa ser autossuficiente: nada do dia a dia pode depender do administrador da
  plataforma, sob pena de virar gargalo. O administrador é exceção, não rotina.
- O uso principal é no celular, durante ou logo depois da reunião.
- Não há sistema existente para conversar com este; o cadastro inicial dos associados é
  digitado pelo próprio clube, colando a lista de uma vez.
- O ano leonístico 2026-2027 começou em 1º de julho de 2026 e as reuniões desse mês já
  aconteceram: o sistema entra em uso com o ano em andamento e precisa receber os
  lançamentos retroativos a partir das atas.
- A plataforma começa sem domínio próprio, no endereço gratuito da hospedagem. Um domínio
  próprio pode entrar depois, deixando o link mais apresentável e abrindo a possibilidade
  de o sistema enviar e-mails.
- Como não há domínio, o sistema não envia e-mail nesta versão: nada de link de
  recuperação de senha nem aviso automático.
- O ranking fica visível na internet a quem tiver o link, com os nomes dos associados. O
  clube deve avisar os associados disso (em reunião ou no estatuto) antes de publicar o
  primeiro ranking.

## Pontos em aberto

Nenhum ponto em aberto. Documento pronto para aprovação.

## Glossário

- **Associado**: membro de um clube cadastrado na plataforma.
- **Atividade**: reunião, evento ou ação do clube que gera pontos para quem participa.
- **Ata**: registro escrito da reunião, onde hoje a presença é anotada.
- **Ano leonístico**: período oficial do Lions, de julho a junho.
- **Distrito**: agrupamento regional de clubes na estrutura do Lions.
- **Divisão**: subdivisão do distrito, reunindo os clubes de uma mesma região menor.
- **Associado mais atuante**: quem termina o ano leonístico com mais pontos; é o premiado.
- **Endereço do clube (link)**: o caminho do ranking do clube na internet, montado a
  partir do nome do clube mais um código curto (ex.: `modelo-7k2m`).
- **Clube**: cada clube de serviço cadastrado na plataforma, com seus próprios associados
  e atividades, isolado dos demais.
- **Tipo de atividade**: categoria criada pelo clube (reunião ordinária, evento,
  campanha...) que já traz um valor padrão em pontos.
- **Lançamento avulso**: pontos dados a um associado por uma contribuição que não é
  presença em atividade (trazer associado novo, comissão, doação).
- **Participação**: cada presença em atividade ou lançamento avulso; é o que conta no
  desempate.
- **Mandato**: o período em que um associado ocupa a presidência ou a secretaria do clube,
  num determinado ano leonístico. Quem está em mandato não concorre ao prêmio daquele ano.
- **Administrador da plataforma**: quem cuida da plataforma como um todo; não é do clube.
  Só age em situações excepcionais — bloquear clube, reabrir ano encerrado, socorrer clube
  sem acesso.

## Cobertura da entrevista

- [x] Objetivo — resultado esperado e como saber que deu certo
- [x] Hoje — processo atual e o que dói
- [x] Pessoas — quem usa, quem faz o quê, quem aprova
- [x] O que o sistema faz — tarefas de negócio
- [x] Regras e exceções
- [x] Informações — dados e de onde vêm
- [x] Volume e ritmo — quantidades, picos
- [x] Limites — prazo, orçamento, integrações, obrigações legais
- [x] Prioridade — o clube optou por entregar tudo na 1ª versão
- [x] Não-objetivos confirmados
- [x] Validação de qualidade dos Essenciais

## Histórico de sessões

- 28/07/2026 — abertura da entrevista: problema e objetivo, processo atual (ata em
  papel + soma manual no fim do ano), pessoas envolvidas e regras principais de
  pontuação; exceções, volume, limites, não-objetivos e requisitos essenciais.
  Documento fechado; o clube optou por implementar tudo na primeira versão.
  Ao fim da sessão, o escopo mudou para **plataforma multi-clube**: cada clube com seus
  dados isolados, tipos de atividade próprios, ranking do próprio clube e extrato do
  associado acessível ao tocar no nome dentro do ranking. Fechados também os dados do
  pedido de cadastro do clube, o cadastro enxuto do associado (só nome), a troca de acesso
  na virada da diretoria e o log com data e hora. Incluídos ainda o link por ano
  leonístico com filtro na tela, os tipos de atividade já prontos no clube novo, a
  marcação de presença em massa, o compartilhamento do ranking no WhatsApp e o
  lançamento retroativo. Numa última rodada entraram o encerramento do ano leonístico, a
  confirmação antes de cancelar atividade, a exportação em planilha e a regra do associado
  que volta ao clube. Por fim, entraram o lançamento avulso de pontos (com motivos
  cadastrados pelo clube, contando no desempate) e a exibição do número de participações
  no ranking, além do login (Google ou usuário e senha, criados pelo próprio clube), do
  nome e sobrenome do associado e da decisão de começar sem domínio próprio.
  Definido também o princípio de autonomia do clube: presidente e secretário criam e
  redefinem o acesso um do outro, deixando o administrador da plataforma apenas para
  bloquear clube, reabrir ano encerrado e socorrer clube sem nenhum acesso. O cadastro de
  clube passou a ser automático, com quem cadastra entrando como presidente, e o cadastro
  de associados ganhou a colagem da lista inteira de uma vez. Registrado como risco aceito
  o fato de a plataforma não verificar se quem cadastra um clube é mesmo da diretoria dele.
  Ao final, o documento foi reauditado: corrigidas oito contradições deixadas pelas
  mudanças de escopo e fechado o acesso ao extrato de quem saiu do clube, pela lista de
  associados. Numa segunda revisão, os requisitos foram renumerados de 1 a 18, removidas
  as regras repetidas e as regras de negócio agrupadas por assunto. Numa terceira revisão,
  os requisitos que descreviam a mesma tarefa foram consolidados — de 18 para 14 —, com os
  detalhes virando critérios de aceitação do requisito principal. Numa quarta revisão,
  removida a repetição entre "Não faz parte" e "Futuro" e entre "Quando dá errado" e as
  regras de negócio, e acrescentados distrito e divisão ao glossário. Numa quinta revisão,
  corrigida a identificação do entrevistado, completadas as responsabilidades do presidente
  e do secretário e ampliado o critério de sucesso para incluir o acompanhamento durante o
  ano. Ao gerar o handoff técnico, apareceram duas lacunas de escopo, agora fechadas: o
  cadastro dos motivos de lançamento avulso ganhou requisito próprio (14) e as ações do
  administrador da plataforma, antes só citadas em regras, viraram o requisito 16.
  Por fim, ficou explícito que ver o ranking não exige login e que o associado não se
  cadastra na plataforma; a exportação da planilha passou a exigir login; e a mensagem de
  compartilhamento ganhou rodapé com o link e o aviso de que ele nunca muda. Definido ainda
  que a tela do ranking mostra todas as posições, do primeiro ao último colocado, incluindo
  quem tem zero, enquanto a mensagem do WhatsApp traz os 10 primeiros e remete ao link.
  Por último, ficou definido que o presidente e o secretário em exercício não concorrem nem
  aparecem no ranking: o acesso passa a ser vinculado a um associado, o cargo é guardado por
  ano leonístico (mandato) para não alterar resultados já apurados, e o sistema avisa a
  pessoa, na concessão do acesso, que ela sairá da competição. O lançamento avulso ganhou
  quatro garantias contra contestação: valor travado no motivo, observação obrigatória,
  lançamento para vários associados de uma vez e uma tela de conferência com todos os
  lançamentos do ano. Entraram ainda, para reduzir fricção: a tabela de pontos pública, em
  ordem alfabética, acessível por botão no ranking; o atalho de nova reunião; a opção de
  marcar e desmarcar todos na tela de presença; e o convite para instalar o ícone no celular.
  Documento pronto para aprovação.
- **29/07/2026 — mensagem do WhatsApp reduzida de 10 para 3 posições.** Com o sistema já
  construído, a mensagem de dez colocados ficou com cerca de quarenta linhas: no grupo, texto
  desse tamanho é rolado sem ser lido, e o endereço — que é o que leva à lista completa —
  fica longe demais do começo. Passa a trazer o pódio, três posições, com o endereço logo
  abaixo. O corte continua sendo por **posição**: empatados no terceiro lugar entram todos.
  A tela do ranking não muda — continua mostrando todas as posições, inclusive quem tem zero.
  **Decisão tomada na construção, ainda não validada com o secretário** — confirmar junto com
  o restante do documento.

- **02/08/2026 — o login pelo Google sai do sistema.** Passa a haver uma única forma de
  entrar: usuário e senha, criados e administrados pelo próprio clube. O caminho pelo
  Google já havia saído da interface durante a construção, porque quem ainda não tinha
  acesso tocava no botão por hábito, o provedor criava uma conta nova com o Gmail e a
  pessoa terminava dentro do sistema sem clube nenhum. Agora sai também por baixo: o
  provedor é desligado no Supabase. **Nada muda para quem já usa** — quem tinha a conta do
  Google ligada continua entrando pela senha, que nunca deixou de valer. A devolução de
  acesso pelo outro dirigente continua sendo a saída de quem esquece a senha.

- **02/08/2026 — o clube só entra por convite, e o documento passa a dizer isso.** A regra
  já valia no sistema desde a construção, mas o documento continuava afirmando que "o
  clube se cadastra sozinho" e que "quem preencheu o cadastro entra como presidente" — as
  duas coisas deixaram de ser verdade e foram corrigidas acima. O que vale: o
  administrador emite um convite de fundador; quem o recebe cria a própria conta com senha
  escolhida por ele, escolhe se é presidente ou secretário e cadastra o clube; o sistema
  emite sozinho o convite do cargo oposto. **Nenhuma conta nasce mais com senha conhecida
  por terceiro**, que era o preço do desenho anterior — o acesso do secretário era criado
  pelo presidente com o número de WhatsApp dele como senha. Sobra um caminho em que a
  senha volta a ser o número: a devolução de acesso pelo outro dirigente, que é a única
  recuperação do sistema, já que ele não envia e-mails.
  Duas consequências assumidas: **a emissão do convite é manual**, feita pelo
  administrador direto no banco, sem tela — decisão consciente enquanto os clubes entram
  um a um; e a conta que existe sem clube passou a ser um **estado legítimo e retomável**,
  não um resíduo a limpar. Fechar a aba no meio do cadastro não perde nada: a pessoa entra
  de novo e continua de onde parou.

**Pendência fora do documento:** as respostas vieram do solicitante, não do secretário do
clube. Recomenda-se ler o documento junto com o secretário e o presidente antes de
começar a construção.
