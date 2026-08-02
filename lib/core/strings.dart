/// Arquivo único de textos da interface.
///
/// Nenhum widget escreve texto direto. Dois motivos: manter o vocabulário do
/// clube uniforme e permitir que outro clube ajuste termos sem caçar strings
/// pelo código.
///
/// Vocabulário obrigatório — sem sinônimos:
/// associado (nunca sócio/membro), atividade (nunca evento como termo geral),
/// participação (nunca frequência), pontos avulsos (nunca bônus),
/// ano leonístico (nunca temporada/exercício), tabela de pontos (nunca
/// regulamento), associado mais atuante (nunca campeão/vencedor).
///
/// Tom: frases curtas, voz ativa, sem jargão de software. Nada de "usuário",
/// "registro", "sistema indisponível", "sincronizar". Nada de emoji.
library;

/// Textos da interface, agrupados por tela.
abstract final class S {
  // ── Produto ──────────────────────────────────────────────────────────────
  static const String appName = 'Lions Pontos';
  static const String appDescription = 'Ranking de participação dos associados do clube.';

  // ── Ações gerais ─────────────────────────────────────────────────────────
  static const String back = 'Voltar';
  static const String save = 'Salvar';
  static const String cancel = 'Voltar';
  static const String confirm = 'Confirmar';
  static const String tryAgain = 'Tentar de novo';
  static const String add = 'Adicionar';
  static const String edit = 'Editar';
  static const String points = 'pontos';
  static const String pointsShort = 'pts';

  /// '12 participações' — plural cuidado, porque 1 participação aparece muito.
  static String participations(int count) => count == 1 ? '1 participação' : '$count participações';

  /// '120 pontos' na forma longa; usada no extrato e no texto compartilhado.
  static String pointsLabel(int value) => value == 1 ? '1 ponto' : '$value pontos';

  /// '12 atividades'.
  static String activitiesCount(int count) => count == 1 ? '1 atividade' : '$count atividades';

  /// '5 associados'.
  static String membersCount(int count) => count == 1 ? '1 associado' : '$count associados';

  // ── Estados (vazio, carregando, erro) ────────────────────────────────────
  static const String errorTitle = 'Não foi possível carregar';
  static const String errorHint = 'Verifique sua conexão e tente de novo.';
  static const String loading = 'Carregando';

  // ── Tela 1 e 6 — Ranking ─────────────────────────────────────────────────
  static const String rankingTitle = 'Ranking';
  static const String pointsTable = 'Tabela de pontos';

  /// Diz "copiar", não "compartilhar" nem "enviar": o app não abre o WhatsApp
  /// nem manda nada — quem cola é a pessoa.
  static const String copyToWhatsApp = 'Copiar ranking para o WhatsApp';
  static const String copyShort = 'Copiar';
  static const String downloadSheet = 'Baixar planilha';
  static const String downloadSheetShort = 'Planilha';
  static const String newMeeting = '+ Nova reunião';

  /// A confirmação não pode ser só "copiado": o app não abre o WhatsApp, e o
  /// secretário precisa saber que o próximo passo é dele.
  static const String copiedToClipboard = 'Ranking copiado. Abra o WhatsApp e cole no grupo.';

  /// Navegador que bloqueia a área de transferência — resta copiar à mão.
  static const String copyFailed =
      'Não foi possível copiar. Selecione o texto do ranking e copie '
      'manualmente.';

  static const String close = 'Fechar';

  /// Diálogo de `copyToClipboard`, quando o navegador recusa a cópia.
  ///
  /// O título não diz "erro": não houve erro nenhum do lado do sistema, e
  /// chamar assim faria o administrador procurar defeito. Diz o que fazer.
  static const String copyBlockedTitle = 'Copie o texto abaixo';
  static const String copyBlockedMessage =
      'O navegador não deixou copiar sozinho. Toque em Copiar, ou selecione o '
      'texto e copie à mão.';

  /// Segunda recusa, já com o texto à vista — resta a seleção manual.
  static const String copyStillBlocked = 'O navegador recusou de novo. Selecione o texto e copie à mão.';

  /// Ranking sem nenhuma linha.
  ///
  /// O título fala de **associado**, não de atividade: a lista traz todos os
  /// elegíveis, inclusive quem tem zero, então ela só fica vazia quando não há
  /// quem concorra — nunca por falta de atividade. Para o ano sem atividade
  /// lançada existe outro aviso, [yearWithoutActivity].
  static const String rankingEmptyTitle = 'Nenhum associado concorrendo';

  /// Dica para quem pode agir: presidente ou secretário, com sessão aberta.
  static const String rankingEmptyHintForClub =
      'Cadastre os associados do clube para o ranking começar. O presidente e '
      'o secretário do ano não concorrem.';

  /// Dica para o visitante do endereço público, que não tem o que cadastrar.
  /// Mandá-lo lançar atividade seria pedir o que ele não pode fazer.
  static const String rankingEmptyHintPublic = 'Assim que o clube cadastrar os associados, eles aparecem aqui.';
  static const String yearSelectorLabel = 'Ano leonístico';

  /// Faixa do ano encerrado, logo abaixo do título do ranking.
  static String officialResult(String date) => 'Resultado oficial · encerrado em $date';

  /// A informação de reabertura nunca some da faixa.
  static String reopenedAt(String date) => 'Reaberto em $date';

  static String updatedAt(String dateTime) => 'Atualizado em $dateTime';

  /// Faixa que explica ao dirigente por que ele não está na lista.
  ///
  /// **Cabe em uma linha de 360 px de propósito.** A explicação inteira é
  /// longa, e ocupar meia tela com ela toda vez roubaria o espaço do ranking —
  /// que é o motivo de a pessoa ter aberto o sistema. O texto completo vem no
  /// diálogo, e mora no domínio (`OfficerRankingNotice`), junto com o dos
  /// convites: é a mesma regra dita nos mesmos termos.
  static const String officerNotRanked = 'Você não pontua neste ano';
  static const String officerNotRankedAction = 'Por quê?';
  static const String officerNotRankedTitle = 'Por que você não aparece aqui';

  /// Fecha o aviso do primeiro acesso. **Não é "Fechar"**: o rótulo é o que
  /// registra que a pessoa leu, e é o único jeito de sair daquele diálogo.
  static const String understood = 'Entendi';

  static const String clubNotFoundTitle = 'Clube não encontrado';
  static const String clubNotFoundHint = 'Confira o endereço com quem enviou o link.';

  /// Ano leonístico sem nenhuma atividade lançada.
  ///
  /// Sem este aviso, abrir um ano vazio devolve a lista inteira do clube
  /// zerada — o que parece apuração errada, não ano sem movimento.
  static String yearWithoutActivity(String year) => 'Não há atividades no ano $year.';
  static const String availableYears = 'Anos com atividade lançada:';

  /// Nem sequer há outro ano a oferecer — clube que nunca lançou nada.
  static const String noYearWithActivity = 'Este clube ainda não lançou nenhuma atividade.';

  // ── Tela 2 — Tabela de pontos ────────────────────────────────────────────
  static const String activitiesGroup = 'ATIVIDADES';
  static const String otherContributionsGroup = 'OUTRAS CONTRIBUIÇÕES';
  static const String pointsTableFootnote = 'Presença conta cheia, mesmo chegando atrasado.';

  // ── Tela 3 — Extrato ─────────────────────────────────────────────────────
  static const String statementTotal = 'Total';
  static const String statementEmptyTitle = 'Nada lançado ainda';
  static const String statementEmptyHint = 'As participações aparecem aqui assim que forem lançadas.';

  static String rankPositionInYear(int position, String year) => '$positionº lugar em $year';

  // ── Tela 4 — Login ───────────────────────────────────────────────────────
  static const String or = 'ou';
  static const String username = 'Usuário';
  static const String password = 'Senha';

  /// O login é o WhatsApp da pessoa — o exemplo evita a dúvida do formato.
  /// Só os dígitos contam, então qualquer jeito de digitar serve.
  static const String loginWhatsAppHint = '(00) 00000-0000';

  /// Rótulo de acessibilidade do botão que revela a senha — a senha inicial é
  /// um número longo, e digitar às cegas erra fácil.
  static const String showPassword = 'Mostrar a senha';
  static const String hidePassword = 'Ocultar a senha';
  static const String signIn = 'Entrar';
  static const String signOut = 'Sair';
  static const String forgotPassword = 'Esqueceu a senha? Peça ao presidente ou ao secretário do seu clube.';
  static const String registerMyClub = 'Cadastrar meu clube';

  // ── Tela 5 — Cadastrar clube ─────────────────────────────────────────────
  static const String clubName = 'Nome do clube';
  static const String cnpj = 'CNPJ';
  static const String city = 'Cidade';
  static const String state = 'Estado';
  static const String division = 'Divisão';
  static const String district = 'Distrito';
  static const String fullAddress = 'Endereço completo';

  /// Os dois cabeçalhos saíram do formulário do clube. **Ficam aqui de
  /// propósito**: é por eles que o teste afirma que os campos de pessoa não
  /// existem mais. Constante apagada tornaria esse teste impossível de
  /// escrever, e a volta dos campos passaria despercebida.
  static const String presidentSection = 'PRESIDENTE';
  static const String secretarySection = 'SECRETÁRIO';
  static const String name = 'Nome';
  static const String whatsApp = 'WhatsApp';

  /// Exemplos nos campos mascarados — mostram o DDD e o tamanho esperado sem
  /// precisar de texto de instrução embaixo do campo.
  static const String whatsAppHint = '(69) 99999-0001';
  static const String cnpjHint = '12.345.678/0001-95';
  static const String accessSection = 'SEU ACESSO';
  static const String accessSectionHint =
      'É com este usuário e senha que você vai entrar para lançar presença. '
      'Guarde os dois: o sistema não envia e-mail de recuperação.';
  static const String passwordTooShort = 'A senha precisa ter pelo menos 6 caracteres.';
  static const String usernameHint = 'Sem espaços e sem acento.';

  /// O clube guarda nome e sobrenome separados, e a lista de associados é
  /// ordenada pelo sobrenome — só o primeiro nome não serve.
  static const String needsFullName = 'Informe o nome e o sobrenome.';
  static const String fullNameHint = 'Nome e sobrenome';
  // As três recusas que comparavam presidente e secretário saíram junto com os
  // campos: com o convite, os dois nunca preenchem o mesmo formulário. Mesmo
  // número virou impossível por construção (o login **é** o número), e mesmo
  // nome completo é recusado pela unicidade em `member` — ver `inviteNameTaken`.
  static const String invalidUsername = 'Use só letras, números, ponto, hífen ou traço baixo.';

  static const String registerClubFootnote =
      'Ao terminar, você recebe um convite para mandar à outra pessoa do '
      'clube. Ela cria o acesso dela com uma senha só dela.';
  static const String registerAndStart = 'Cadastrar e começar';

  /// O portão do cadastro: quem chega sem convite de fundador lê isto **no
  /// lugar** do formulário, e não depois de preencher os sete campos.
  static const String registerClubNeedsInviteTitle = 'O cadastro de clube é por convite';
  static const String registerClubNeedsInviteHint =
      'Esta conta não tem um convite para cadastrar clube. Peça o link a quem '
      'administra a plataforma — é por ele que o cadastro abre. Se você já '
      'recebeu um, abra o link que veio na mensagem.';
  static const String clubAlreadyRegistered =
      'Este clube já está na plataforma. Procure quem tem o acesso dentro do '
      'próprio clube.';

  /// Recusa que **não diz qual dado bateu com o de outro cadastro**.
  ///
  /// Apontar o dado — o endereço público do clube, por exemplo — confirmaria a
  /// existência de um cadastro alheio a quem só está preenchendo o formulário.
  /// O CNPJ é a única exceção, e por um motivo prático: sem ele a pessoa
  /// tentaria de novo indefinidamente, sem entender que o clube já está lá.
  static const String registerClubFailed = 'Não foi possível concluir o cadastro. Confira os dados e tente de novo.';

  static const String invalidState = 'UF inválida.';

  // ── Tela — Criar meu acesso (convite) ────────────────────────────────────
  static const String inviteTitle = 'Criar meu acesso';
  static const String inviteCodeLabel = 'Convite';
  static const String inviteRoleQuestion = 'Meu cargo no clube';
  static const String inviteInvalid =
      'Este convite não é válido. Confira se abriu o link que você recebeu, '
      'ou peça um novo.';

  /// **"para você" no fim não é enfeite.** O convite de parceiro vem do outro
  /// dirigente, que a pessoa conhece; o de fundação vem do administrador da
  /// plataforma, que ela não sabe como alcançar. A tela não distingue os dois —
  /// `invite_preview` não devolve o tipo no estado vencido, de propósito —,
  /// então a frase precisa servir aos dois casos. O rodapé com
  /// [inviteNoCode] completa para quem não sabe a quem recorrer.
  static const String inviteExpired = 'Este convite venceu. Peça um novo a quem enviou o link para você.';
  static const String inviteAlreadyUsed =
      'Este convite já foi usado. Se o acesso é seu, entre com o seu WhatsApp '
      'e a sua senha.';
  static const String inviteAlreadyYours = 'Você já criou o seu acesso com este convite.';

  /// Texto próprio, e não o [signIn] que já existe: aquele é o rótulo do botão
  /// que envia o formulário de entrada, e reaproveitá-lo aqui acoplaria dois
  /// botões sem relação nenhuma.
  static const String goToSignIn = 'Ir para a entrada';
  static const String continueLabel = 'Continuar';
  static const String inviteNoCode = 'Não tem um convite? Fale com quem administra a plataforma.';
  static const String inviteForClub = 'Você foi convidado para o ';
  static const String inviteChooseRole =
      'Escolha o cargo que você ocupa. Os dois têm as mesmas permissões — o '
      'cargo aparece na tela de acessos e tira você do ranking do ano.';
  static const String invitePasswordHint = 'Escolha uma senha só sua, que você lembre.';
  static const String confirmNewPassword = 'Repita a senha';

  /// Prefixo do rótulo de versão, na tela de entrada. **Sem espaço no fim** —
  /// quem separa é quem compõe, em `versionLabelText`.
  static const String versionPrefix = 'versão';

  /// Colisão de nome completo dentro do clube, dita **sem** revelar quem já
  /// está lá: confirmar o nome do outro dirigente a quem só está preenchendo
  /// um formulário entregaria dado de terceiro.
  static const String inviteNameTaken =
      'Já existe um associado com este nome no clube. Confira o seu nome '
      'completo.';

  // ── Convite do outro dirigente ───────────────────────────────────────────
  static const String partnerInviteTitle = 'Convite do outro dirigente';
  static const String partnerInvitePending = 'Convite enviado, aguardando o aceite.';
  static const String partnerInviteExpired = 'O convite venceu. Emita outro.';
  static const String partnerInviteNone = 'Ninguém foi convidado ainda.';
  static const String copyInvite = 'Copiar convite';
  static const String revokeInvite = 'Cancelar convite';
  static const String issueInvite = 'Emitir novo convite';
  static const String inviteCopied = 'Convite copiado. Cole no WhatsApp.';
  static const String inviteCreatedLater = 'Depois';
  static const String noClubRegisterClub = 'Cadastrar meu clube';

  static String inviteCreatedTitle(String roleLabel) => 'Convite do $roleLabel';

  // ── Tela 7 — Instalar no celular ─────────────────────────────────────────
  static const String installTitle = 'Instalar no celular';
  static const String installHint = 'Coloque um ícone na tela inicial e abra direto, sem procurar o link.';
  static const String installLater = 'Agora não';
  static const String install = 'Instalar';

  // ── Tela 8 — Associados ──────────────────────────────────────────────────
  static const String membersTitle = 'Associados';
  static const String outOfDisputeGroup = 'FORA DA DISPUTA';
  static const String pasteNameList = 'Colar lista de nomes';
  static const String pasteNameListHint = 'Um nome por linha, com nome e sobrenome:';
  static const String registerAll = 'Cadastrar todos';
  static const String viewStatement = 'Ver extrato';
  static const String editName = 'Editar nome';
  static const String markOutOfDispute = 'Marcar como fora da disputa';
  static const String bringBackToDispute = 'Trazer de volta para a disputa';
  static const String leftClub = '(saiu)';
  static const String firstName = 'Nome';
  static const String lastName = 'Sobrenome';
  static const String membersEmptyTitle = 'Nenhum associado cadastrado';
  static const String membersEmptyHint = 'Comece colando a lista de nomes do clube.';

  /// '4 nomes reconhecidos' — contador vivo da tela de colar lista.
  static String namesRecognized(int count) => count == 1 ? '1 nome reconhecido' : '$count nomes reconhecidos';

  /// '48 ativos · 2 fora da disputa'
  static String membersSummary(int active, int inactive) => '$active ativos · $inactive fora da disputa';

  // ── Tela 9 — Atividades ──────────────────────────────────────────────────
  static const String activitiesTitle = 'Atividades';
  static const String newActivity = 'Nova atividade';
  static const String activityName = 'Nome da atividade';
  static const String activityType = 'Tipo de atividade';
  static const String date = 'Data';
  static const String activityPoints = 'Pontos';
  static const String takeAttendance = 'Marcar presença';
  static const String cancelActivity = 'Cancelar atividade';
  static const String canceled = 'CANCELADA';
  static const String activitiesEmptyTitle = 'Nenhuma atividade neste ano';
  static const String activitiesEmptyHint = 'Cadastre as reuniões que já aconteceram para o ranking ficar completo.';
  static const String confirmCancelActivity = 'Sim, cancelar';
  static const String cancelKeepsHistory = 'A atividade continua no histórico.';

  /// Título do diálogo de cancelamento.
  static String cancelActivityQuestion(String name) => 'Cancelar "$name"?';

  /// O aviso que dá peso ao segundo toque: quem perde e quanto.
  static String cancelActivityImpact(int members, int points) =>
      '${membersCount(members)} ${members == 1 ? 'vai' : 'vão'} perder '
      '$points pontos cada.';

  /// '10 pts · 38 presentes'
  static String activitySubtitle(int points, int present) => '$points $pointsShort · $present presentes';

  // ── Tela 10 — Marcar presença ────────────────────────────────────────────
  static const String markAll = 'Marcar todos';
  static const String unmarkAll = 'Desmarcar';
  static const String saveAttendance = 'Salvar presença';
  static const String attendanceSaved = 'Presença salva.';

  /// '38 de 50 presentes' — conferência rápida com a sala.
  static String attendanceCounter(int present, int total) => '$present de $total presentes';

  // ── Tela 11 — Pontos avulsos ─────────────────────────────────────────────
  static const String bonusTitle = 'Pontos avulsos';
  static const String newBonusEntry = 'Novo lançamento avulso';
  static const String bonusReason = 'Motivo';
  static const String bonusNote = 'O que aconteceu?';
  static const String bonusNoteRequired = '(obrigatório)';
  static const String bonusNoteMissing = 'Escreva o que aconteceu.';
  static const String bonusRecipients = 'Para quem';
  static const String selectAll = 'Marcar todos';
  static const String clearSelection = 'Desmarcar todos';
  static const String submitBonus = 'Lançar';
  static const String bonusNoRecipients = 'Escolha pelo menos um associado.';
  static const String bonusEmptyTitle = 'Nenhum lançamento avulso neste ano';
  static const String bonusEmptyHint =
      'Use os pontos avulsos para reconhecer quem contribui fora das '
      'atividades.';

  /// 'Vale 20 pontos (fixo)' — deixa claro que o campo não é editável.
  static String bonusFixedValue(int points) => 'Vale $points pontos (fixo)';

  /// '1 selecionado'
  static String selectedCount(int count) => count == 1 ? '1 selecionado' : '$count selecionados';

  /// 'por Secretário, 03/09'
  static String byAuthorOn(String author, String date) => 'por $author, $date';

  /// '7 lançamentos'
  static String bonusCount(int count) => count == 1 ? '1 lançamento' : '$count lançamentos';

  // ── Tela 12 — Tipos de atividade e motivos ───────────────────────────────
  static const String activityTypesTitle = 'Tipos de atividade';
  static const String bonusReasonsTitle = 'Motivos de pontos avulsos';
  static const String defaultPoints = 'Valor padrão';
  static const String activityTypesFootnote = 'Alterar o valor não muda as atividades já lançadas.';
  static const String bonusReasonsFootnote = 'Alterar o valor não muda os lançamentos já feitos.';
  static const String archive = 'Deixar de oferecer';
  static const String archived = 'não é mais oferecido';

  // ── Tela 13 — Quem tem acesso ────────────────────────────────────────────
  static const String accessTitle = 'Quem tem acesso';
  static const String president = 'Presidente';
  static const String secretary = 'Secretário';
  static const String presidentSectionTitle = 'PRESIDENTE';
  static const String secretarySectionTitle = 'SECRETÁRIO';
  static const String accessFootnote =
      'Só duas pessoas podem lançar. Na troca da diretoria, passe o acesso '
      'por aqui.';
  static const String newPasswordTitle = 'Crie a sua senha';
  static const String newPasswordHint =
      'Você entrou com o seu número de WhatsApp. Agora escolha uma senha só '
      'sua — é ela que garante que ninguém lance presença no seu lugar.';
  static const String newPassword = 'Nova senha';
  static const String confirmPassword = 'Digite a senha de novo';
  static const String savePassword = 'Salvar minha senha';
  static const String newPasswordFootnote =
      'Escolha uma senha que você lembre. O sistema não envia e-mail: se '
      'esquecer, quem resolve é a outra pessoa com acesso ao clube.';

  // ── Conta sem clube ──────────────────────────────────────────────────────
  static const String noClubTitle = 'Esta conta não está ligada a um clube';

  /// O cadastro de clube interrompido no meio — a aba fechada entre a criação
  /// da conta e a criação do clube.
  static const String noClubExplanation =
      'Isto costuma acontecer quando um cadastro de clube foi interrompido '
      'antes de terminar.';

  /// Para quem **tem** convite de fundador: o botão de continuar está na tela.
  static const String noClubWhatToDo =
      'Para continuar de onde parou, use o botão abaixo e cadastre o clube. '
      'Se você entrou na conta errada, saia e entre de novo com o seu número '
      'de WhatsApp.';

  /// Para quem **não** tem convite. Sem esta versão, a tela mandaria cadastrar
  /// um clube por um botão que não está lá — e a pessoa ficaria procurando.
  static const String noClubNoInviteWhatToDo =
      'Se você entrou na conta errada, saia e entre de novo com o seu número '
      'de WhatsApp. Se é para cadastrar um clube novo, peça o convite a quem '
      'administra a plataforma: o cadastro só abre com ele.';

  /// **Só sai da conta** — não apaga nada. O texto dizia "Desfazer esta
  /// conta", promessa que a tela deixou de cumprir quando a limpeza saiu.
  static const String noClubSignOut = 'Sair e voltar para a entrada';
  static const String noClubFootnote =
      'Se você não lança presença, não precisa entrar: peça o endereço do '
      'ranking a alguém do clube.';

  static const String grantAccess = 'Dar acesso';
  static const String grantAccessWhatsAppHint =
      'É com este número que a pessoa vai entrar. Ele serve como usuário e '
      'como senha na primeira vez.';
  static const String copyAccessMessage = 'Copiar para o WhatsApp';
  static const String accessMessageCopied = 'Mensagem copiada. Cole na conversa com essa pessoa.';
  static const String accessCreatedLater = 'Depois';
  static const String accessCreatedHint =
      'Copie a mensagem abaixo e cole na conversa do WhatsApp. Ela já explica '
      'como entrar.';
  static const String accessCreatedFootnote =
      'Na primeira vez que entrar, o sistema pede que ela escolha uma senha '
      'só dela.';

  /// Título do aviso mostrado logo depois de criar o acesso.
  static String accessCreatedTitle(String firstName) => '$firstName já pode entrar';
  static const String changePerson = 'Trocar pessoa';
  static const String chooseMember = 'Qual associado é essa pessoa?';
  static const String resetPassword = 'Devolver o acesso';

  /// Título da confirmação de devolução de acesso.
  static String resetAccessQuestion(String memberName) => 'Devolver o acesso a $memberName?';

  /// O que acontece, em linguagem para leigo — sem "redefinir credencial".
  static String resetAccessWarning(String memberName) =>
      'A senha volta a ser o WhatsApp de $memberName, e o sistema vai pedir '
      'que ela escolha uma senha nova assim que entrar.\n\n'
      'Use isto quando ela esquecer a senha. A senha atual deixa de '
      'funcionar.';
  static const String noAccessYet = 'Ninguém com acesso ainda';

  /// Título do diálogo de concessão de acesso.
  static String grantAccessQuestion(String role, String member) => 'Dar acesso de $role a $member?';

  /// O aviso exigido antes de confirmar: o associado sai do ranking.
  static String grantAccessWarning(String member) =>
      'Ao receber o acesso, $member sai do ranking e não concorre ao prêmio '
      'de associado mais atuante deste ano.\n\n'
      'As presenças dele continuam sendo registradas.';

  // ── Tela 14 — Encerrar o ano ─────────────────────────────────────────────
  static const String topMemberTitle = 'Associado mais atuante';
  static const String closeYear = 'Encerrar o ano';
  static const String closeYearWarning =
      'Ao encerrar, ninguém mais lança nem altera nada deste ano leonístico. '
      'O ranking passa a exibir a faixa de resultado oficial, com a data.\n\n'
      'Para reabrir depois, será preciso falar com o administrador da '
      'plataforma.';
  static const String yearClosedDone = 'Ano encerrado.';

  /// Rótulo do botão desabilitado quando o ano já foi encerrado.
  static const String yearClosedShort = 'Ano encerrado';

  static String closeYearTitle(String year) => 'Encerrar $year';

  // ── Tela 15 — Administração ──────────────────────────────────────────────
  static const String adminTitle = 'Administração';
  static const String blockClub = 'Bloquear clube';
  static const String unblockClub = 'Desbloquear clube';
  static const String reopenYear = 'Reabrir ano encerrado';
  static const String restoreAccess = 'Devolver acesso ao clube';
  static const String blocked = 'BLOQUEADO';
  static const String active = 'ativo';

  /// '3 clubes'
  static String clubsCount(int count) => count == 1 ? '1 clube' : '$count clubes';

  // ── Administração — convites de fundação ─────────────────────────────────
  static const String founderInvitesTitle = 'Convites de fundação';
  static const String founderInvitesHint =
      'O convite é o único caminho para um clube novo entrar na plataforma. '
      'Vale por 30 dias.';
  static const String newFounderInvite = 'Emitir convite';
  static const String founderNoteLabel = 'Para quem é este convite';
  static const String founderNoteHint = 'Ex.: Lions Ji-Paraná — falei com o Carlos';
  static const String founderNoteRequired = 'Escreva para quem é o convite.';
  static const String founderInvitesEmpty = 'Nenhum convite emitido ainda.';
  static const String founderInviteCopied = 'Convite copiado. Cole no WhatsApp.';
  static const String revokeFounderInvite = 'Cancelar convite';
  static const String revokeFounderInviteWarning =
      'O código deixa de funcionar. Quem já recebeu o link não conseguirá mais '
      'cadastrar o clube.';

  /// Estado do convite, sempre **em palavra** — nunca só em cor.
  static const String founderPending = 'Aguardando';
  static const String founderExpired = 'Vencido';
  static const String founderRevoked = 'Cancelado';
  static const String founderClaimed = 'Aceito, clube ainda não cadastrado';

  static String founderFounded(String clubName) => 'Cadastrou $clubName';

  static String founderExpiresOn(String date) => 'Vence em $date';

  // ── Administração — detalhe do clube ─────────────────────────────────────
  static const String adminClubTitle = 'Clube';
  static const String adminAccessesTitle = 'QUEM TEM ACESSO';
  static const String adminNoAccess = 'Cargo vago.';
  static const String adminInvitePartner = 'Emitir convite para este cargo';
  static const String adminReissuePartner = 'Emitir outro convite';
  static const String adminPartnerInvitePending = 'Há um convite aguardando aceite para este cargo.';
  static const String adminPartnerInviteReplaced = 'O convite anterior deixa de valer.';
  static const String adminClubDataTitle = 'DADOS DO CLUBE';
  static const String adminSituationTitle = 'SITUAÇÃO';
  static const String adminClosedYears = 'ANOS ENCERRADOS';
  static const String adminNoClosedYear = 'Nenhum ano encerrado.';
  static const String adminCopyPublicLink = 'Copiar link do ranking';
  static const String adminLinkCopied = 'Link copiado.';
  static const String adminAuditFootnote =
      'Toda ação desta tela fica registrada no histórico do clube, com data e '
      'autor.';

  static String restoreAccessQuestion(String roleLabel) => 'Devolver o acesso de $roleLabel?';

  static const String restoreAccessWarning =
      'Escolha o associado que passa a ocupar o cargo. Use quando as duas '
      'pessoas do clube perderam o acesso.';
  static const String revokeAccess = 'Revogar acesso';

  static String revokeAccessQuestion(String name) => 'Revogar o acesso de $name?';

  static const String revokeAccessWarning =
      'A pessoa deixa de entrar no sistema. Ela continua fora do ranking do '
      'ano, porque foi dirigente durante ele. Nenhum dado é apagado.';

  // ── Validação de formulário ──────────────────────────────────────────────
  static const String requiredField = 'Preencha este campo.';
  static const String invalidCnpj = 'CNPJ inválido.';
  static const String invalidWhatsApp = 'Telefone inválido.';
  static const String invalidAreaCode = 'Informe o DDD.';
  static const String fullNameRequired = 'Informe nome e sobrenome.';
  static const String pointsMustBePositive = 'A pontuação precisa ser maior que zero.';
}
