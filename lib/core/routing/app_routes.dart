/// Endereços do aplicativo.
///
/// **Rotas internas em português.** Duas famílias:
///
/// - **Pública, por slug** (`/c/modelo-7k2m`) — ranking, tabela de
///   pontos e extrato de quem está no ranking, sem login. É o link
///   compartilhado no WhatsApp: **nunca muda**.
/// - **Logada** (`/clube/...`) — tudo que edita, mais o extrato de dirigentes e
///   de quem saiu do clube.
///
/// O trecho logado não carrega slug de propósito: o clube é resolvido pelo
/// vínculo do usuário, então ninguém troca o slug na barra de endereço para
/// alcançar outro clube.
abstract final class Routes {
  // ── Público ──────────────────────────────────────────────────────────────
  static const String home = '/';

  // REQ-061
  /// Query parameter of [home] that keeps the link asked for before signing in.
  static const String destinationParam = 'destino';

  /// Aceite do convite: `/criar-conta?convite=LIONS-7K2MPX`.
  ///
  /// Pública porque **tem de ser**: quem abre o link ainda não tem conta. É o
  /// único endereço em que uma conta nasce.
  static const String invite = '/criar-conta';

  /// Pedido de cadastro. Pública porque quem abre ainda não tem conta.
  static const String membershipRequest = '/criar-cadastro';

  // REQ-015
  /// Access link of a member: `/acesso?link=<token>`. Public: whoever opens it has no access yet.
  static const String accessLink = '/acesso';

  /// Cadastro do clube. **Deixou de ser público**: só quem já entrou pelo
  /// convite chega aqui.
  static const String registerClub = '/cadastrar-clube';

  /// `/c/:slug` — redireciona para o ano em andamento.
  static const String publicClub = '/c/:slug';

  /// `/c/:slug/:ano`
  static const String publicRanking = '/c/:slug/:ano';

  /// `/c/:slug/:ano/pontos`
  static const String publicPointsTable = '/c/:slug/:ano/pontos';

  /// `/c/:slug/:ano/associado/:id`
  static const String publicStatement = '/c/:slug/:ano/associado/:id';

  // ── Logado ───────────────────────────────────────────────────────────────
  /// Troca obrigatória da senha inicial. Fica fora de `/clube` porque é
  /// alcançada antes de qualquer dado do clube ser carregado.
  static const String newPassword = '/nova-senha';

  /// Home screen of the signed-in member. A root: there is nowhere to go back to.
  static const String memberHome = '/associado';

  // REQ-088
  /// Ranking tab of the member bar. A root: the bar is the way around.
  static const String memberRanking = '/associado/ranking';

  // REQ-088
  /// Points table opened from the Ranking tab of the member, so the bar stays on it.
  static const String memberRankingPointsTable = '/associado/ranking/tabela-de-pontos';

  // REQ-088
  /// Statement opened from the Ranking tab of the member, so the bar stays on it.
  static const String memberRankingStatement = '/associado/ranking/:id';

  /// Query parameter with the Lions year chosen in a ranking, as in `?ano=2025-2026`.
  static const String yearQuery = 'ano';

  // REQ-089
  /// Profile tab of the member bar. A root: the bar is the way around.
  static const String memberProfile = '/associado/perfil';

  // REQ-033
  /// Where the member deletes their own access or signs out.
  // REQ-089: under the Perfil tab, so its back arrow returns to the profile.
  static const String myAccess = '/associado/perfil/meu-acesso';

  // REQ-018
  /// Where the member sees the activities of their club.
  static const String memberActivities = '/associado/eventos';

  // REQ-052
  /// Where the member sees the poll of an activity.
  static const String memberActivityPoll = '/associado/eventos/:id/enquete';

  // REQ-027
  /// Where the member sees their own attendances.
  static const String myAttendances = '/associado/presencas';

  static const String club = '/clube';
  static const String members = '/clube/associados';
  static const String pasteMembers = '/clube/associados/colar';
  static const String memberStatement = '/clube/associados/:id';

  // REQ-047
  /// Where the board issues the access link of a member.
  static const String memberAccessLink = '/clube/associados/:id/link-de-acesso';

  // The Dart constants follow `activity`, and the paths, `eventos`: the
  // project glossary maps Evento→`Activity`, and the interface is in
  // Portuguese. Not a divergence — the same translation `Club`/`clube` and
  // `Member`/`associados` already follow in the whole file.
  static const String activities = '/clube/eventos';
  static const String newActivity = '/clube/eventos/novo';

  /// Uma rota para editar **e** marcar presença. A tela de presença deixou de
  /// existir como destino próprio: corrigir a chamada é editar o evento.
  static const String editActivity = '/clube/eventos/:id/editar';

  // REQ-067
  /// Where the board sees the answers to the poll of an activity.
  static const String activityPollResult = '/clube/eventos/:id/enquete';
  static const String activityTypes = '/clube/tipos-evento';

  /// A **mesma** tabela de pontos da rota pública, alcançada com login.
  ///
  /// Existe em duplicidade de propósito: enquanto o ranking logado mandava para
  /// `/c/:slug/:ano/pontos`, voltar dali caía no ranking **público** — a mesma
  /// tela sem menu, sem copiar e sem lançar. Quem tem sessão nunca sai de
  /// `/clube`.
  static const String pointsTable = '/clube/tabela-de-pontos';
  static const String accesses = '/clube/acessos';
  static const String closeYear = '/clube/encerrar-ano';
  static const String pendingApprovals = '/clube/aprovacoes';

  // REQ-106
  /// Profile tab of the board bar. A root: the bar is the way around.
  static const String boardProfile = '/clube/perfil';

  // ── Administração da plataforma ──────────────────────────────────────────
  static const String admin = '/admin';

  /// `/admin/clube/:id` — o detalhe de um clube, com acessos e ações de
  /// socorro. Carrega o id porque o administrador não tem clube próprio: aqui
  /// o clube **não** pode ser resolvido pelo vínculo de quem está logado.
  static const String adminClub = '/admin/clube/:id';

  // ── Construtores de endereço ─────────────────────────────────────────────
  // Existem para que nenhuma tela monte URL concatenando string à mão.

  static String toPublicRanking(String slug, String year) => '/c/$slug/$year';

  static String toPublicPointsTable(String slug, String year) => '/c/$slug/$year/pontos';

  static String toPublicStatement(String slug, String year, String memberId) => '/c/$slug/$year/associado/$memberId';

  // REQ-088: the chosen year rides along, so going back lands on the same year.
  static String toMemberRanking(String year) => '$memberRanking?$yearQuery=$year';

  // REQ-088
  static String toMemberRankingPointsTable(String year) => '$memberRankingPointsTable?$yearQuery=$year';

  // REQ-088
  static String toMemberRankingStatement(String year, String memberId) => '$memberRanking/$memberId?$yearQuery=$year';

  static String toMemberStatement(String memberId) => '/clube/associados/$memberId';

  // REQ-047
  static String toMemberAccessLink(String memberId) => '/clube/associados/$memberId/link-de-acesso';

  // REQ-052
  static String toMemberActivityPoll(String activityId) => '/associado/eventos/$activityId/enquete';

  static String toEditActivity(String activityId) => '/clube/eventos/$activityId/editar';

  // REQ-067
  static String toActivityPollResult(String activityId) => '/clube/eventos/$activityId/enquete';

  static String toAdminClub(String clubId) => '/admin/clube/$clubId';

  /// Link do convite, pronto para colar no WhatsApp. Montá-lo à mão é onde se
  /// erra — por isso ninguém concatena isto fora daqui.
  static String toInvite(String host, String code) => '$host/criar-conta?convite=$code';

  // REQ-047
  /// Public address of an access link.
  static String toAccessLink(String host, String token) => '$host/acesso?link=$token';

  /// Link divulgável do clube, o que vai no rodapé da mensagem do WhatsApp.
  /// Sem o ano: é o endereço curto, que **nunca muda**.
  static String shareLink(String host, String slug) => '$host/c/$slug';

  // REQ-070
  /// Public address of the poll of an activity: opens the member's answer page.
  static String toMemberActivityPollLink(String host, String activityId) => '$host${toMemberActivityPoll(activityId)}';

  // ── Sub-rotas ────────────────────────────────────────────────────────────

  /// Trecho de [child] que sobra depois de [parent] — o `path` relativo que uma
  /// sub-rota do `go_router` espera.
  ///
  /// Existe para que o endereço continue declarado **uma vez** aqui, por inteiro
  /// e legível, em vez de ser picado em pedaços na árvore de rotas.
  ///
  /// Lança [ArgumentError] quando [child] não está debaixo de [parent] — e não
  /// um `assert`, que só valeria em modo de depuração: em release o corte sairia
  /// no lugar errado e a rota nasceria quebrada, calada. Isso roda uma vez, na
  /// montagem do roteador, então falhar alto não custa nada.
  static String relativeTo(String parent, String child) {
    if (!child.startsWith('$parent/')) {
      throw ArgumentError.value(
        child,
        'child',
        'sub-rota fora do pai: não começa com $parent/',
      );
    }
    return child.substring(parent.length + 1);
  }

  // ── Voltar ───────────────────────────────────────────────────────────────

  /// Endereços que são fim de linha: deles não se volta para dentro do app.
  ///
  /// O ranking — logado e público — é a tela principal; a entrada e a área do
  /// administrador não têm acima.
  static const List<String> _roots = [
    '/',
    club,
    admin,
    memberHome,
    memberRanking,
    memberProfile,
    boardProfile,
    newPassword,
    invite,
    membershipRequest,
    accessLink,
    registerClub,
    publicRanking,
  ];

  /// Todos os endereços declarados, na forma de padrão de segmentos.
  ///
  /// É a lista que `parentOf` consulta para saber se um trecho intermediário é
  /// tela de verdade. Público porque é mantida à mão e precisa ser **cobrada**:
  /// `test/core/routing/back_navigation_test.dart` percorre a árvore de rotas do
  /// `appRouter` e exige que todo endereço declarado lá esteja aqui. Sem essa
  /// verificação, uma tela nova esquecida nesta lista volta a ficar sem seta —
  /// e no iPhone instalado, sem saída.
  static const List<String> all = [
    ..._roots,
    publicClub,
    publicPointsTable,
    publicStatement,
    memberRankingPointsTable,
    memberRankingStatement,
    myAccess,
    memberActivities,
    memberActivityPoll,
    myAttendances,
    members,
    pasteMembers,
    memberStatement,
    memberAccessLink,
    activities,
    newActivity,
    editActivity,
    activityPollResult,
    activityTypes,
    pointsTable,
    accesses,
    closeYear,
    pendingApprovals,
    adminClub,
  ];

  /// Para onde voltar quando **não há histórico** — o caso do link colado no
  /// WhatsApp e, principalmente, do app instalado no iPhone, que não tem botão
  /// de voltar do sistema nem barra do navegador.
  ///
  /// Sobe segmento a segmento até achar um endereço que existe de verdade:
  /// `/clube/eventos/<id>/editar` volta para `/clube/eventos`, porque
  /// `/clube/eventos/<id>` não é tela nenhuma. `null` quer dizer fim de
  /// linha — aí não há seta a mostrar.
  static String? parentOf(String location) {
    final segments = Uri.parse(location).pathSegments;
    if (_matchesAny(segments, _roots)) return null;

    for (var cut = segments.length - 1; cut > 0; cut--) {
      final candidate = segments.take(cut).toList();
      if (_matchesAny(candidate, all)) return '/${candidate.join('/')}';
    }
    return null;
  }

  static bool _matchesAny(List<String> segments, List<String> patterns) =>
      patterns.any((pattern) => _matches(segments, pattern));

  /// Compara segmento a segmento; trecho que começa com `:` é parâmetro e casa
  /// com qualquer valor.
  static bool _matches(List<String> segments, String pattern) {
    final expected = Uri.parse(pattern).pathSegments;
    if (expected.length != segments.length) return false;
    for (var i = 0; i < expected.length; i++) {
      if (expected[i].startsWith(':')) continue;
      if (expected[i] != segments[i]) return false;
    }
    return true;
  }
}
