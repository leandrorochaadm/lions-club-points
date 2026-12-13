/// Arquivo único de textos da interface.
///
/// Nenhum widget escreve texto direto. Dois motivos: manter o vocabulário do
/// clube uniforme e permitir que outro clube ajuste termos sem caçar strings
/// pelo código.
///
/// Vocabulário obrigatório — sem sinônimos:
/// associado (nunca sócio/membro), **participação** (nunca atividade, evento
/// como termo geral, ou frequência), tipo de participação (nunca tipo de
/// atividade nem motivo de pontos), ano leonístico (nunca temporada/exercício),
/// tabela de pontos (nunca regulamento), associado mais atuante (nunca
/// campeão/vencedor).
///
/// "Pontos avulsos" **saiu do vocabulário**: o termo deixou de existir no
/// domínio quando o lançamento avulso passou a ser uma participação de um só
/// associado. Não há sinônimo a proibir, porque não há mais conceito.
///
/// **"Participação" serve a dois sentidos, e é intencional:** o evento que o
/// clube lançou ("as participações do ano") e a contagem de quem esteve nele
/// ("38 participações"). O clube já fala assim, e inventar um segundo termo para
/// desambiguar criaria um vocabulário que ninguém usa. Onde o número apareceria
/// ao lado da palavra e o resultado ficaria estranho, o texto muda de forma em
/// vez de mudar de termo — ver [activitiesCount].
///
/// Tom: frases curtas, voz ativa, sem jargão de software. Nada de "usuário",
/// "registro", "sistema indisponível", "sincronizar". Nada de emoji.
library;

/// Textos da interface, agrupados por tela.
abstract final class S {
  // ── Produto ──────────────────────────────────────────────────────────────
  static const String appName = 'Lions Pontos';
  static const String appDescription = 'Ranking de eventos dos associados do clube.';

  // ── Ações gerais ─────────────────────────────────────────────────────────
  static const String back = 'Voltar';
  static const String submitDone = 'Pronto';
  static const String save = 'Salvar';
  static const String cancel = 'Voltar';
  static const String confirm = 'Confirmar';
  static const String tryAgain = 'Tentar de novo';
  static const String add = 'Adicionar';
  static const String edit = 'Editar';
  static const String points = 'pontos';
  static const String pointsShort = 'pts';

  /// '12 eventos' — plural cuidado, porque 1 evento aparece muito.
  static String participations(int count) => count == 1 ? '1 evento' : '$count eventos';

  /// '120 pontos' na forma longa; usada no extrato e no texto compartilhado.
  static String pointsLabel(int value) => value == 1 ? '1 ponto' : '$value pontos';

  /// '33 no ano' — a contagem de participações do ano.
  ///
  /// **Não diz "participações", de propósito.** Ela aparece no subtítulo ao lado
  /// do ano ("2026-2027 · 33 no ano"), e "33 participações" ali seria lido como a
  /// contagem de presenças, que é outro número — o mesmo termo serve aos dois
  /// sentidos, e neste ponto os dois cabem. Omitir o substantivo resolve sem
  /// inventar palavra nova: o contexto é a lista de participações.
  static String activitiesCount(int count) => count == 1 ? '1 no ano' : '$count no ano';

  /// '5 associados'.
  static String membersCount(int count) => count == 1 ? '1 associado' : '$count associados';

  // ── Estados (vazio, carregando, erro) ────────────────────────────────────
  static const String errorTitle = 'Não foi possível carregar';
  static const String errorHint = 'Verifique sua conexão e tente de novo.';
  static const String loading = 'Carregando';

  // ── Tela 1 e 6 — Ranking ─────────────────────────────────────────────────
  static const String rankingTitle = 'Ranking';
  static const String pointsTable = 'Tabela de pontos';

  /// Título do card "Você" no topo do ranking (REQ-076).
  static const String rankingYouTitle = 'Você está em';

  /// Posição de quem entrou no ranking do ano: "3º lugar" (REQ-076).
  static String rankingYouPosition(int position) => '$positionº lugar';

  /// Quanto falta para passar quem está acima (REQ-077). [points] é o valor
  /// final e decide singular ou plural; [shown] é o número na tela enquanto
  /// ele conta até o valor final.
  static String pointsToClimb(int points, {int? shown}) {
    final number = shown ?? points;
    return points == 1
        ? 'Falta $number ponto para você subir de posição'
        : 'Faltam $number pontos para você subir de posição';
  }

  /// Quanto falta para quem está logo abaixo passar o Associado (REQ-078).
  /// [points] é o valor final e decide singular ou plural; [shown] é o número
  /// na tela enquanto ele conta até o valor final.
  /// The approved points celebrated when the member opens the app; [shown] is the number while it counts.
  // REQ-080
  static String approvalCelebration(int points, {int? shown}) {
    final number = shown ?? points;
    return points == 1 ? '+$number ponto' : '+$number pontos';
  }

  static String pointsToBePassed(int points, {int? shown}) {
    final number = shown ?? points;
    return points == 1 ? 'Falta $number ponto para alguém te passar' : 'Faltam $number pontos para alguém te passar';
  }

  /// Vantagem do Associado em 1º lugar sozinho (REQ-079). [points] é o valor
  /// final e decide singular ou plural; [shown] é o número na tela enquanto
  /// ele conta até o valor final.
  static String leadPoints(int points, {int? shown}) {
    final number = shown ?? points;
    return points == 1 ? 'Você tem $number ponto de vantagem' : 'Você tem $number pontos de vantagem';
  }

  /// Sequência de reuniões do Associado (REQ-081). [count] é o valor final e
  /// decide singular ou plural; [shown] é o número na tela enquanto ele conta
  /// até o valor final.
  static String meetingStreak(int count, {int? shown}) {
    final number = shown ?? count;
    return count == 1 ? '$number reunião seguida' : '$number reuniões seguidas';
  }

  /// Associado empatado com outro na mesma posição (REQ-079).
  static const String youAreTied = 'Você está empatado. 1 ponto e você passa.';

  /// Associado em 1º com os mesmos pontos do 2º, na frente pelo desempate (REQ-079).
  static const String aheadByParticipations = 'Você está na frente pelo número de eventos';

  /// Diz "copiar", não "compartilhar" nem "enviar": o app não abre o WhatsApp
  /// nem manda nada — quem cola é a pessoa.
  static const String copyToWhatsApp = 'Copiar ranking para o WhatsApp';
  static const String copyShort = 'Copiar';
  static const String downloadSheet = 'Baixar planilha';
  static const String downloadSheetShort = 'Planilha';
  // REQ-060
  static const String newMeeting = 'Nova reunião';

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
  /// O título fala de **associado**, não de participação: a lista traz todos os
  /// elegíveis, inclusive quem tem zero, então ela só fica vazia quando não há
  /// quem concorra — nunca por falta de participação. Para o ano sem participação
  /// lançada existe outro aviso, [yearWithoutActivity].
  static const String rankingEmptyTitle = 'Nenhum associado concorrendo';

  /// Dica para quem pode agir: presidente ou secretário, com sessão aberta.
  static const String rankingEmptyHintForClub =
      'Cadastre os associados do clube para o ranking começar. O presidente e '
      'o secretário do ano não concorrem.';

  /// Dica para o visitante do endereço público, que não tem o que cadastrar.
  /// Mandá-lo lançar participação seria pedir o que ele não pode fazer.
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

  /// Ano leonístico sem nenhuma participação lançada.
  ///
  /// Sem este aviso, abrir um ano vazio devolve a lista inteira do clube
  /// zerada — o que parece apuração errada, não ano sem movimento.
  static String yearWithoutActivity(String year) => 'Não há eventos no ano $year.';
  static const String availableYears = 'Anos com evento lançado:';

  /// Nem sequer há outro ano a oferecer — clube que nunca lançou nada.
  static const String noYearWithActivity = 'Este clube ainda não lançou nenhum evento.';

  // ── Tela 2 — Tabela de pontos ────────────────────────────────────────────
  //
  // Os dois cabeçalhos de grupo — 'ATIVIDADES' e 'OUTRAS CONTRIBUIÇÕES' — saíram
  // com o catálogo único. Eles separavam tipos de motivos, e o associado que lê a
  // tabela nunca precisou saber em qual metade um item estava: ele precisa saber
  // quanto vale.
  static const String pointsTableFootnote = 'Presença conta cheia, mesmo chegando atrasado.';

  // ── Tela 3 — Extrato ─────────────────────────────────────────────────────
  static const String statementTotal = 'Total';
  static const String statementEmptyTitle = 'Nada lançado ainda';
  static const String statementEmptyHint = 'Os eventos aparecem aqui assim que forem lançados.';

  static String rankPositionInYear(int position, String year) => '$positionº lugar em $year';

  // ── Tela 4 — Login ───────────────────────────────────────────────────────
  static const String or = 'ou';
  static const String username = 'Usuário';
  static const String password = 'Senha';

  /// O login é o WhatsApp da pessoa — o exemplo evita a dúvida do formato.
  /// Só os dígitos contam, então qualquer jeito de digitar serve.
  static const String loginWhatsAppHint = '(00) 00000-0000';

  static const String signIn = 'Entrar';
  static const String signOut = 'Sair';
  static const String forgotPassword = 'Esqueceu a senha? Peça ao presidente ou ao secretário do seu clube.';
  static const String registerMyClub = 'Cadastrar meu clube';

  /// Entra com a conta pública do clube de exemplo, que volta ao normal toda noite.
  static const String demoSignIn = 'Entrar na demonstração';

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

  // ── Tela — Entrar ────────────────────────────────────────────────────────
  static const String signInWhatsAppWithoutAreaCode = 'Informe o seu WhatsApp com DDD.';
  static const String signInPasswordMissing = 'Informe a sua senha.';
  static const String signInRejected = 'WhatsApp ou senha não conferem. Esqueceu a senha? Fale com a diretoria.';
  static const String signInRequestPending = 'Seu cadastro ainda está aguardando a aprovação da diretoria.';
  static const String signInRequestRejected = 'Seu cadastro foi recusado. Fale com a diretoria do seu clube.';

  // ── Tela — Início do associado ───────────────────────────────────────────
  static const String memberHomeNoAccessTitle = 'Acesso não encontrado';
  static const String memberHomeNoAccessHint = 'Fale com a diretoria do seu clube.';

  // ── Barra do associado ──
  static const String memberTabRanking = 'Ranking'; // REQ-088
  static const String memberTabAttendance = 'Presença';
  static const String memberTabStatement = 'Extrato';
  static const String memberTabProfile = 'Perfil';
  static const String attendanceTabMark = 'Marcar'; // REQ-088
  static const String attendanceTabMine = 'Minhas';

  // ── Barra da Diretoria ──
  static const String boardTabPendingApprovals = 'Aprovações'; // REQ-105
  static const String boardTabActivities = 'Eventos';
  static const String boardTabMembers = 'Associados';
  static const String boardTabRanking = 'Ranking';
  static const String boardTabProfile = 'Perfil';

  // ── Tela — Perfil da Diretoria ──
  static const String boardProfileTitle = 'Perfil'; // REQ-106

  /// Tooltip of the "⋮" menu of the app bar.
  static const String moreOptions = 'Mais opções';
  static const String newMember = 'Novo associado';

  // ── Tela — Meu acesso ──
  static const String myAccessTitle = 'Meu acesso';
  static const String myAccessHint =
      'Você pode sair do aplicativo ou apagar o seu acesso. Seus pontos continuam no ranking.';
  static const String deleteMyAccess = 'Apagar meu acesso';
  static const String deletingMyAccess = 'Apagando...';

  /// Done label of the dialog that deletes the own access.
  // REQ-033
  static const String deletedMyAccess = 'Acesso apagado';

  /// Greeting at the top of the member home: the first name, or just "Olá" without a name.
  // REQ-001
  static String memberHomeGreeting(String? memberName) {
    final firstName = (memberName ?? '').trim().split(RegExp(r'\s+')).first;
    return firstName.isEmpty ? 'Olá' : 'Olá, $firstName';
  }

  static const String deleteMyAccessConfirmTitle = 'Apagar meu acesso?';
  static const String deleteMyAccessConfirmMessage =
      'Seu WhatsApp e sua senha serão apagados, e você não vai mais conseguir entrar. Seus pontos continuam no ranking.';
  static const String deleteMyAccessConfirm = 'Apagar';
  static const String holdToDeleteMyAccess = 'Segure para apagar';

  // ── Tela — Perfil do associado ──
  static const String memberProfileTitle = 'Perfil'; // REQ-089
  static const String memberVersionPrefix = 'Versão';
  static const String signingOut = 'Saindo...';

  // ── Tela — Eventos para marcar presença ──
  static const String memberActivitiesTitle = 'Eventos para marcar presença';
  static const String noOpenActivities = 'Nenhum evento aberto para marcar presença agora.'; // REQ-026 / REQ-018
  static const String markAttendance = 'Marcar presença';
  static const String markingAttendance = 'Marcando...';
  static const String attendanceMarked = 'Presença marcada';
  static const String attendancePending = 'pendente';
  static const String attendanceApproved = 'aprovada';
  static const String attendanceRejected = 'recusada';
  static const String attendanceCanceled = 'cancelada';
  static const String attendanceActivityNotFound = 'Este evento não está mais disponível. A lista foi atualizada.';
  static const String attendanceNotOpenYet = 'A presença só abre no dia do evento.'; // REQ-019
  static const String attendanceDeadlinePassed =
      'O prazo para marcar esta presença acabou. Fale com a diretoria.'; // REQ-020
  static const String attendanceNotActivityDay = 'Este dia não faz parte do evento.'; // REQ-021
  static const String attendanceAlreadyMarked =
      'Sua presença neste dia já foi registrada. A lista foi atualizada.'; // REQ-024
  static const String attendanceRejectedNotice = 'Sua presença foi recusada. Fale com a diretoria.'; // REQ-025
  static const String undoAttendance = 'Desfazer'; // REQ-023
  static const String undoingAttendance = 'Desfazendo...';
  static const String attendanceNotPending = 'Esta presença não pode mais ser desfeita. A lista foi atualizada.';

  static String pollAnswerUntil(String when) => 'Responda até $when'; // REQ-052
  static const String attendanceOpensOnActivityDay = 'A presença abre no dia do evento.'; // REQ-091
  static const String weekdayMonday = 'Segunda';
  static const String weekdayTuesday = 'Terça';
  static const String weekdayWednesday = 'Quarta';
  static const String weekdayThursday = 'Quinta';
  static const String weekdayFriday = 'Sexta';
  static const String weekdaySaturday = 'Sábado';
  static const String weekdaySunday = 'Domingo';
  static String weekdayLead(String weekday) => '$weekday,'; // 'Sábado,'

  // ── Tela — Minhas presenças ──
  static const String myAttendancesTitle = 'Minhas presenças';
  static const String noAttendancesYet = 'Você ainda não tem presenças.'; // REQ-027
  static const String seeMore = 'Ver mais'; // REQ-027
  static const String loadingMore = 'Carregando...';
  static const String filterAll = 'Todas'; // REQ-028
  static const String filterPending = 'Pendentes'; // REQ-028
  static const String filterApproved = 'Aprovadas'; // REQ-028
  static const String filterRejected = 'Recusadas'; // REQ-028
  static const String filterCanceled = 'Canceladas'; // REQ-028
  static const String noAttendancesInFilter = 'Nenhuma presença nesta situação.'; // REQ-028

  // ── Tela — Criar cadastro ────────────────────────────────────────────────
  static const String membershipRequestTitle = 'Criar cadastro';
  static const String membershipRequestSent = 'Cadastro enviado. Agora é só esperar a diretoria do seu clube aprovar.';
  static const String zipCode = 'CEP';
  static const String zipCodeHint = '00000-000';
  static const String searchingCity = 'Buscando...';
  static const String chooseStateAndCity = 'Escolha o estado e a cidade.';
  static const String yourClub = 'Seu clube';
  static const String chooseClub = 'Escolha o seu clube.';
  static const String noClubInCity = 'Ainda não há clube desta cidade no aplicativo.';
  static const String memberPasswordTooShort = 'A senha precisa ter pelo menos 8 caracteres.';
  static const String memberPasswordsDoNotMatch = 'As senhas não são iguais.';
  static const String sendMembershipRequest = 'Enviar cadastro';
  static const String duplicateMemberName =
      'Já existe um associado com este nome no clube. Use outro sobrenome ou fale com a diretoria: talvez ela '
      'já tenha feito o seu cadastro.';
  static const String whatsAppInUse = 'Este WhatsApp já está em uso. Use outro número ou fale com a diretoria.';

  // ── Tela — Aprovações pendentes ──────────────────────────────────────────
  static const String pendingApprovalsTitle = 'Aprovações pendentes';
  static const String attendancesSection = 'Presenças'; // REQ-034
  static String pendingAttendanceGroup(String name, int count) => '$name ($count)'; // REQ-034
  static const String membershipRequestsSection = 'Cadastros';
  static const String noPendingApprovals = 'Nenhuma aprovação pendente.';
  static const String allCaughtUp = 'Tudo em dia!'; // REQ-084
  static const String approve = 'Aprovar';
  static const String reject = 'Recusar';
  static const String approveAll = 'Aprovar todas'; // REQ-035
  static const String attendanceAlreadyDecided = 'Esta presença já foi decidida. A lista foi atualizada.';
  static String whatsAppOf(String phone) => 'WhatsApp: $phone';
  static const String membershipRequestAlreadyDecided = 'Este pedido já foi decidido. A lista foi atualizada.';

  // REQ-038
  static String pendingApprovalsSummary(int attendances, int requests) {
    final parts = [
      if (attendances > 0) attendances == 1 ? '1 presença' : '$attendances presenças',
      if (requests > 0) requests == 1 ? '1 cadastro' : '$requests cadastros',
    ];
    return parts.isEmpty ? '' : '${parts.join(' e ')} para aprovar';
  }

  /// Members waiting for the board (REQ-083). [count] is the final value and decides singular or plural; [shown]
  /// is the number on screen while it counts to the final value.
  static String waitingMembers(int count, {int? shown}) {
    final number = shown ?? count;
    return count == 1 ? '$number associado espera para ver os pontos' : '$number associados esperam para ver os pontos';
  }

  /// Days the oldest pending attendance waits (REQ-083).
  static String oldestWait(int days) =>
      days == 1 ? 'A mais antiga espera há 1 dia' : 'A mais antiga espera há $days dias';

  /// The oldest pending attendance was marked today (REQ-083).
  static const String oldestWaitToday = 'A mais antiga é de hoje';

  // ── Tela — Avisos de aprovações ──────────────────────────────────────────
  static const String installGuideTitle = 'Coloque o aplicativo na tela inicial'; // REQ-040
  static const String installGuideStep1 = '1. Toque em Compartilhar, embaixo da tela.';
  static const String installGuideStep2 = '2. Escolha "Adicionar à Tela de Início".';
  static const String installGuideStep3 = '3. Abra o Lions Pontos pelo ícone novo.';
  static const String installGuideWhy = 'Só assim os avisos chegam no seu iPhone.';
  static const String reminderOptInTitle = 'Avisos no celular'; // REQ-039
  static const String reminderOptInBody = 'Receba um aviso quando houver presenças ou cadastros para aprovar.';
  static const String reminderOptInButton = 'Ativar avisos';
  static const String reminderOptInDone = 'Avisos ativados.';
  static const String reminderNotPhone = 'Os avisos só chegam no celular.';
  static const String reminderNeedsHomeScreen = 'Coloque o aplicativo na tela inicial para receber avisos.';
  static const String reminderUnsupported = 'Este celular não recebe avisos.';
  static const String reminderPermissionDenied = 'Os avisos estão bloqueados neste celular. Libere nas configurações.';
  static const String reminderNotBoard = 'Só a Diretoria recebe avisos.';

  // ── Tela — Link de acesso ────────────────────────────────────────────────
  static const String accessLinkTitle = 'Link de acesso';
  static const String issueAccessLink = 'Gerar link de acesso';
  static const String issuingAccessLink = 'Gerando...';
  static const String sendAccessLink = 'Enviar';
  static const String accessLinkReady = 'Link pronto. Copie ou envie para o associado.';
  static const String accessLinkCopied = 'Mensagem copiada. Abra o WhatsApp e cole na conversa do associado.';
  static const String accessLinkSendFailed = 'Não foi possível abrir o WhatsApp. Toque em Copiar e cole a mensagem.';
  static const String accessLinkMemberNotFound = 'Associado não encontrado.';
  static String accessLinkValidUntil(String when) => 'Vale até $when';
  static const String revokeAccessLink = 'Cancelar link';
  static const String revokingAccessLink = 'Cancelando...';
  static const String accessLinkRevoked = 'Link cancelado. Ele não vale mais.';
  static const String accessLinkNotActive = 'Este link já foi usado ou venceu. Não dá mais para cancelar.';
  static const String accessLinkHistoryTitle = 'Links anteriores';
  static String accessLinkIssuedOn(String when) => 'Gerado em $when';
  static String accessLinkUsedOn(String when) => 'Usado em $when';
  static String accessLinkUsedWhatsApp(String phone) => 'WhatsApp: $phone';
  static const String accessLinkStatusActive = 'Ainda vale';
  static const String accessLinkStatusUsed = 'Usado';
  static const String accessLinkStatusExpired = 'Venceu sem uso';
  static const String accessLinkStatusRevoked = 'Cancelado';
  static const String accessLinkHistoryFailed = 'Não foi possível carregar os links anteriores.';
  static const String removeAccess = 'Tirar acesso';
  static const String removingAccess = 'Tirando...';
  static const String removeAccessConfirmTitle = 'Tirar este acesso?';
  static String removeAccessConfirmMessage(String phone) =>
      'O WhatsApp $phone e a senha deixam de valer, e quem entrou com eles sai do aplicativo. '
      'Os pontos do associado continuam.';
  static const String accessRemoved = 'Acesso tirado. Gere um link novo para o associado.';
  static const String accessAlreadyRemoved = 'Este acesso já foi tirado ou trocado por um link mais novo.';

  // ── Tela — Criar senha pelo link ─────────────────────────────────────────
  static const String accessLinkRedeemTitle = 'Criar senha pelo link';
  static const String accessLinkChecking = 'Conferindo o link...';
  static const String accessLinkNotValid = 'Este link não vale mais. Peça um novo à diretoria.';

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

  /// **Duas pessoas diferentes leem esta frase, e o texto tem de servir às
  /// duas.** `claimed` é o estado de quem reabre o próprio link deslogado — e
  /// também o de quem recebeu, encaminhado, o link que outra pessoa já usou. A
  /// versão anterior só falava com a primeira ("entre com o seu WhatsApp e a
  /// sua senha"), e mandava a segunda tentar entrar numa conta que ela não tem:
  /// foi assim que um secretário convidado com o link do presidente ficou sem
  /// saída. A segunda frase é o que devolve o caminho a ela — pedir um link
  /// novo, que só quem convida pode emitir.
  static const String inviteAlreadyUsed =
      'Este convite já foi usado. Se foi você que criou este acesso, entre com '
      'o seu WhatsApp e a sua senha. Se alguém encaminhou este link para você, '
      'ele não serve: peça um link novo, só seu.';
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

  /// Fica ao lado do botão de copiar, nos **dois** lugares em que o dirigente
  /// convida o outro: o diálogo do fim do cadastro e o cartão da tela de
  /// acessos.
  ///
  /// **Existe por um erro que já aconteceu.** O presidente, com o link do
  /// próprio convite ainda no WhatsApp, encaminhou-o ao secretário — os dois
  /// endereços são parecidos, e nada dizia que não era para reaproveitar o
  /// dele. O convite já tinha sido usado, e o secretário parou numa tela que
  /// mandava entrar com uma senha que ele não tinha. O aviso mora aqui, junto
  /// do botão, porque é neste segundo que a escolha entre copiar e encaminhar
  /// é feita.
  static const String inviteIsPersonal =
      'Este link é diferente do que você recebeu. Copie o daqui: o seu convite '
      'já foi usado e não funciona para outra pessoa.';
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

  // ── Tela 12 — Participações do ano ───────────────────────────────────────
  static const String activitiesTitle = 'Eventos';
  static const String newActivity = 'Novo evento';
  static const String activityName = 'Nome';
  // REQ-055
  static const String activityType = 'Tipo de evento';
  static const String date = 'Data';
  static const String activityPoints = 'Pontos';
  static const String activityPointsFromType = 'Definido pelo tipo de evento.';
  // REQ-074
  static const String cancelActivity = 'Cancelar evento';
  static const String canceled = 'CANCELADA';
  static const String activitiesEmptyTitle = 'Nenhum evento neste ano';
  static const String activitiesEmptyHint = 'Lance as reuniões que já aconteceram para o ranking ficar completo.';
  static const String confirmCancelActivity = 'Sim, cancelar';
  static const String holdToCancelActivity = 'Segure para cancelar';
  // REQ-074
  static const String cancelActivityConfirmation = 'O cancelamento não pode ser desfeito. Cancelar o evento?';

  /// O aviso que dá peso ao segundo toque: quem perde e quanto.
  static String cancelActivityImpact(int members, int points) =>
      '${membersCount(members)} ${members == 1 ? 'vai' : 'vão'} perder '
      '$points pontos cada.';

  /// '38 participantes · 10 pts'
  ///
  /// Ordem invertida em relação à versão anterior: com os antigos avulsos na
  /// mesma lista, o número de participantes é o que distingue as linhas de
  /// relance — 1 participante é o lançamento individual, 38 é a reunião.
  static String activitySubtitle(int points, int present) => '${participantsCount(present)} · $points $pointsShort';

  /// '38 participantes', '1 participante'
  static String participantsCount(int count) => count == 1 ? '1 participante' : '$count participantes';

  /// Ficha da participação, aberta ao tocar na linha. É onde a observação
  /// aparece **inteira** — na lista ela é cortada em uma linha para caber em
  /// 360 px.
  static const String activityDetailsNote = 'Observação';
  static const String activityDetailsParticipants = 'Participantes';
  static const String noNote = 'Sem observação.';

  /// Ocupa o lugar da lista de presentes quando a chamada ainda não foi
  /// marcada — situação comum, porque a participação pode ser lançada antes da
  /// reunião acontecer.
  static const String noParticipantsYet = 'Ninguém marcado como presente ainda.';
  static const String activityStatus = 'Situação';
  static const String activityStatusActive = 'Ativa';
  static const String activityStatusCanceled = 'Cancelada';

  // ── Tela 10 — Formulário de participação ─────────────────────────────────
  //
  // Uma tela para lançar, editar e marcar presença. Absorveu 'Marcar presença' e
  // 'Novo lançamento avulso', que eram três telas para o mesmo ato.
  static const String markAll = 'Marcar todos';
  static const String unmarkAll = 'Desmarcar';
  static const String saveActivity = 'Salvar evento';
  static const String activitySaved = 'Evento salvo.';
  static const String startDate = 'Data de início';
  static const String endDate = 'Data de fim';
  static const String endDateSameDay = 'Mesmo dia do início';
  static String activityDateRange(String start, String end) => '$start a $end'; // '20/12 a 22/12'
  static const String participants = 'PARTICIPANTES';
  static const String activityNote = 'O que aconteceu?';
  static const String duplicateActivityTitle = 'Evento repetido';
  static const String duplicateActivityWarning = 'Já existe um evento desse tipo neste dia'; // REQ-056
  static const String saveAnyway = 'Salvar mesmo assim';
  static const String activityHasPoll = 'Este evento tem enquete'; // REQ-058
  static const String activityHasPollHint = 'Os associados respondem se vão participar.';
  static const String pollDeadlineDate = 'Data do prazo da enquete';
  static const String pollDeadlineTime = 'Hora do prazo da enquete';
  static const String pollDeadlineChoose = 'Toque para escolher';
  static const String pollRestartHint = 'A nova data recomeça a enquete. Informe o novo prazo.'; // REQ-059

  /// Aviso abaixo do campo de observação.
  ///
  /// **Ela é pública, e o rótulo sozinho não diz isso.** "O que aconteceu?" soa
  /// como registro interno do secretário, e o texto vai para o extrato do
  /// associado — que é alcançado pelo link do WhatsApp, sem login. Antes desta
  /// unificação a observação existia só no lançamento avulso, que eram poucos;
  /// hoje qualquer participação tem o campo, e o secretário vai preenchê-lo com
  /// frequência. Sem o aviso, ele descobre a exposição quando alguém a lê.
  static const String activityNoteHint = 'Aparece no extrato público do associado.';
  static const String optionalField = '(opcional)';
  static const String globalCause = 'Causa global';
  static const String globalCauseNone = 'Nenhuma';

  /// Aviso da seção de participantes quando o clube não tem associado nenhum.
  ///
  /// O envio **continua habilitado**: lançar a participação sem ninguém marcado é
  /// estado válido, e é o fluxo de duas etapas que o clube já usa. Barrar aqui
  /// obrigaria a cadastrar cinquenta associados antes da primeira reunião.
  static const String noMembersToMark = 'Nenhum associado cadastrado.';

  /// '38 de 50 marcados' — conferência rápida com a sala.
  static String participantsCounter(int marked, int total) => '$marked de $total marcados';

  // ── Tela 11 — Tipos de participação ──────────────────────────────────────
  //
  // Um catálogo, uma tela. Eram duas — tipos de atividade e motivos de pontos
  // avulsos —, gêmeas e mantidas em paralelo.
  static const String activityTypesTitle = 'Tipos de evento';
  static const String newActivityType = 'Novo tipo de evento';
  static const String defaultPoints = 'Valor padrão';
  static const String activityTypesFootnote = 'Alterar o valor não muda os eventos já lançados.';

  /// Par de ações do tipo de participação: **ativar** e **desativar**.
  ///
  /// Era "deixar de oferecer"/"voltar a oferecer" — descrição correta do efeito,
  /// mas de leitura ambígua: quem lê "deixar de oferecer" no menu não sabe se
  /// está desligando o tipo ou registrando algo sobre ele. O par ativar/desativar
  /// é lido sem esforço e diz o mesmo. Nada de "excluir": o tipo continua nas
  /// participações passadas, e a palavra prometeria o contrário.
  static const String archive = 'Desativar';
  static const String archived = 'desativado';
  static const String restore = 'Ativar';

  /// Rótulo do chip que revela os tipos desativados.
  ///
  /// Traz o número: 'Mostrar desativados (3)' responde de longe se há algo
  /// escondido, sem obrigar a tocar para descobrir. O rótulo **não muda** quando
  /// o chip está ligado — ele fica marcado, e trocar o texto para "Esconder"
  /// faria o controle parecer outro a cada toque.
  static String showArchivedCount(int count) => 'Mostrar desativados ($count)';

  /// Ficha do tipo, aberta ao tocar na linha. É onde a descrição aparece
  /// **inteira** — na lista ela é cortada em duas linhas para caber em 360 px.
  static const String typeStatus = 'Situação';
  static const String typeStatusActive = 'Ativo';
  static const String typeStatusArchived = 'Desativado';
  static const String noDescription = 'Sem descrição.';

  /// REQ-082: switch in the type sheet that puts the type in the meeting streak.
  static const String countsForStreak = 'Conta na sequência';
  static const String countsForStreakHint = 'Os eventos deste tipo contam nas reuniões seguidas.';
  static const String typeDescription = 'Descrição';
  static const String typeDescriptionHint = 'Aparece na tabela de pontos pública. Até 128 caracteres.';

  /// Motivo do botão de adicionar desabilitado, visível **antes** do toque.
  ///
  /// Mesma regra que o ano encerrado segue: descobrir o teto depois de digitar
  /// nome, descrição e pontos é fazer o trabalho duas vezes.
  static const String activityTypeLimitReached = 'O clube já tem 20 tipos ativos. Desative algum antes de criar outro.';
  static const String catalogEmptyTitle = 'Nenhum tipo cadastrado ainda';
  static const String catalogEmptyHint = 'Cadastre o primeiro para começar a pontuar.';

  /// Há tipos, mas todos desativados — e o filtro os esconde. Sem esta frase, a
  /// tela diria "nenhum tipo cadastrado" para um clube que tem vários.
  static const String catalogOnlyArchivedHint =
      'Todos os tipos estão desativados. Mostre os desativados para ativar um.';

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
  // REQ-107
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

  /// O convite pendente, dito por inteiro: código e prazo.
  ///
  /// **A frase genérica não bastava, e o custo disso era concreto.** Sem ver
  /// qual é o convite, a única ação que sobrava ao administrador era emitir
  /// outro — que revoga o anterior. Socorrer um clube cujo dirigente já mandou
  /// o link significava, na prática, quebrar o link que estava a caminho.
  static String adminPartnerInviteCode(String code, String deadline) => '$code · vence em $deadline';

  /// Mesma linha, para o convite sem prazo carimbado.
  static String adminPartnerInviteCodeNoDeadline(String code) => '$code · sem prazo';

  /// Convite pendente que passou do prazo, visto pelo administrador. Copiá-lo
  /// não adianta: ninguém mais consegue aceitá-lo.
  static const String adminPartnerInviteExpired = 'O convite deste cargo venceu. Emita outro.';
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
  static const String activityEndBeforeStart = 'A data de fim não pode ser antes da data de início.';
  // REQ-075
  static const String activityDatesLocked =
      'Este evento já tem presenças. Para mudar a data, cancele e cadastre de novo.';
  // REQ-058
  static const String pollDeadlineMissing = 'Informe a data e a hora do prazo da enquete.';

  // ── Tela — Enquete do evento ──
  static const String activityPollTitle = 'Enquete';
  static const String pollNotFound = 'Enquete não encontrada.';
  static const String pollGoing = 'Vou'; // REQ-062
  static const String pollNotGoing = 'Não vou'; // REQ-062
  static const String saidGoing = 'Disse que ia'; // REQ-085
  static const String saidNotGoing = 'Disse que não ia'; // REQ-085
  static const String pollGuestCount = 'Pessoas que leva junto';
  static const String sendPollAnswer = 'Enviar resposta';
  static const String pollChoiceMissing = 'Escolha se você vai.'; // REQ-062
  static const String pollGuestCountMissing = 'Informe quantas pessoas você leva. Se for sozinho, deixe 0.'; // REQ-062
  static const String pollClosed = 'Enquete encerrada.'; // REQ-063
  static const String pollActivityCanceled = 'Este evento foi cancelado.'; // REQ-066
  static String canceledActivityTitle(String name) => '$name — Cancelado'; // REQ-066
  static const String memberActivityCanceled = 'Cancelado'; // REQ-066
  static String pollAnswerSent(String when) => 'Resposta enviada. Você pode mudar até $when.'; // REQ-063
  static const String pollStatusNotAnswered = 'Falta responder a enquete'; // REQ-090
  static const String pollStatusAnswered = 'Enquete respondida'; // REQ-090
  static const String pollStatusClosed = 'Enquete encerrada'; // REQ-090

  // ── Tela — Resultado da enquete ── REQ-067
  static const String pollResultTitle = 'Resultado da enquete';
  static const String seePoll = 'Ver enquete';
  static String pollTotalPeople(int count) => 'Total de pessoas: $count';
  static String pollAnsweredCount(int answered, int members) => 'Responderam: $answered de $members';
  static String pollMemberGoing(String name) => '$name — vai';
  static String pollMemberNotGoing(String name) => '$name — não vai';
  static const String pollDayNoAnswers = 'Ninguém marcou este dia ainda.';

  // ── Resultado da enquete — Sem resposta ── REQ-068
  static const String pollNoResponse = 'Sem resposta';
  static const String callMember = 'Ligar';
  static const String pollAllResponded = 'Todos responderam.';
  static const String pollCallFailed = 'Não foi possível abrir a ligação. Tente de novo.';
  static const String pollWhatsAppFailed = 'Não foi possível abrir o WhatsApp. Tente de novo.';
  static const String markPollAnswer = 'Marcar resposta'; // REQ-069
  static const String pollAnswerMarked = 'Resposta marcada.'; // REQ-069

  // ── Resultado da enquete — Enviar o link ── REQ-070
  static const String copyLink = 'Copiar link';
  static const String sendLink = 'Enviar link';
  static const String pollLinkCopied = 'Link copiado. Abra o WhatsApp e cole no grupo do clube.';
  static const String pollLinkSendFailed = 'Não foi possível abrir o WhatsApp. Tente de novo.';
  static String pollShareMessage(String activityName, String link) =>
      'Enquete do evento $activityName. Responda se você vai: $link';

  // ── Espera da aprovação ── REQ-086
  static String pendingWait(int days) =>
      days == 1 ? 'Sua presença espera a aprovação há 1 dia' : 'Sua presença espera a aprovação há $days dias';
  static const String talkToBoard = 'Falar com a Diretoria';
  static const String talkToBoardSheetTitle = 'Com quem você quer falar?';
  static const String talkToBoardFailed = 'Não foi possível abrir o WhatsApp. Tente de novo.';
}
