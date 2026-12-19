# Regras para geração de código

1. Leia specs/glossary.md primeiro. Classes, métodos e campos do domínio
   usam exatamente o nome em inglês da coluna "No código" do glossário.
2. Código, nomes de arquivo, comentários e commits em inglês americano.
   Texto de tela em português do Brasil, simples e sem termos técnicos.
3. Implemente apenas requisitos marcados como [pronto].
4. Um requisito por tarefa.
5. Testes e código são gerados em sessões separadas: uma sessão escreve os
   testes a partir dos cenários, usando os nomes do glossário; outra escreve o
   código de domínio até eles passarem. Na sessão de testes, o erro por falta do
   código é esperado. Ao terminar, rode dart format, flutter analyze e flutter test
   só nos arquivos alterados, com fvm na frente quando houver .fvmrc.
6. Na sessão de código, nunca altere um teste. Se achar que o teste está
   errado, pare e pergunte com AskUserQuestion. Exceção: quando o run_plans
   roda com --allow-spec-test-edits (o prompt da sessão avisa), as duas sessões
   podem alterar ou remover teste existente que a spec contradiz, ou que tem
   erro próprio. Nunca mudar o valor esperado só para o código passar, nem
   afrouxar teste que a spec não contradiz.
7. Regras de negócio ficam só na camada de domínio, sem dependência
   de banco, API ou interface.
8. Autorização não é regra de negócio e fica no servidor, mesmo sem requisito:
   nada sem login, e só o dono acessa os próprios registros. Toda coleção nova
   nasce travada e vem com teste de permissão. Detalhes e sintaxe em
   ~/.claude/rules/backend-record-ownership.md.
9. Toda regra implementada referencia o ID do requisito em comentário.
   Valores da regra viram constantes nomeadas.
10. Conjunto fechado de valores (status, tipo, papel, chave de erro) vira enum,
    com fromApi e apiValue quando houver texto de fora. Sem string solta no domínio.
11. Valores monetários em centavos (inteiro) ou decimal, nunca double.
12. Não implemente regra de negócio que não esteja em um requisito.
13. Se a spec for ambígua ou contraditória e as respostas levarem a trabalhos
    diferentes, pergunte com AskUserQuestion, em opções fechadas. Sem ninguém para
    responder, encerre com `STATUS: FAIL`. Nunca invente regra ou valor de negócio.
    Decisão técnica trivial: aplique o padrão do projeto e declare a escolha na resposta.
14. Fora da `/spec`, nunca edite arquivos dentro de `specs/`.
15. Público 50+: os associados têm, em geral, 50 anos ou mais. Tela intuitiva, com texto
    fácil de ler e botão fácil de tocar. Para ganhar espaço, junte ou corte o que se repete;
    nunca diminua letra nem botão. Ação em botão ou faixa larga (nunca só um link pequeno),
    estado com ícone, cor e frase completa, palavra sem duplo sentido ("Falta responder",
    não "Pendente" quando "pendente" já é da presença) e, quando faltar uma ação, uma frase
    dizendo por quê. Única exceção ao "sem termo técnico": o Perfil mostra o código da
    última alteração ao lado da versão (R89), pedido do dono para o suporte.
16. Criar registro novo (associado, evento, tipo de evento, reunião) é sempre botão
    flutuante (`AppFab.extended`, sempre com o rótulo visível), nunca botão na app bar.
    Ações secundárias da tela (copiar, baixar, abrir outra tela, editar, tirar da disputa)
    ficam num menu na app bar, com ícone e texto completo em cada item. Exceção à regra 15,
    pedido do dono: o menu de ícone vale só para ações secundárias; a ação principal da
    tela fica grande (botão flutuante ou faixa).
17. Largura: coluna 480 px (PWA de celular/tablet). `AppWidthFrame` do `tekton_core` no
    `MaterialApp.builder` (`lib/main.dart`); no web largo o app fica em coluna com degradê nas laterais.
