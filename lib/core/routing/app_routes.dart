/// Endereços do aplicativo.
///
/// **Rotas internas em português.** Duas famílias:
///
/// - **Pública, por slug** (`/c/lions-ji-parana-7k2m`) — ranking, tabela de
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

  static const String club = '/clube';
  static const String members = '/clube/associados';
  static const String pasteMembers = '/clube/associados/colar';
  static const String memberStatement = '/clube/associados/:id';
  static const String activities = '/clube/atividades';
  static const String newActivity = '/clube/atividades/nova';
  static const String editActivity = '/clube/atividades/:id/editar';
  static const String attendance = '/clube/atividades/:id/presenca';
  static const String bonusEntries = '/clube/avulsos';
  static const String newBonusEntry = '/clube/avulsos/novo';
  static const String activityTypes = '/clube/tipos-atividade';
  static const String bonusReasons = '/clube/motivos';
  static const String accesses = '/clube/acessos';
  static const String closeYear = '/clube/encerrar-ano';

  // ── Administração da plataforma ──────────────────────────────────────────
  static const String admin = '/admin';

  // ── Construtores de endereço ─────────────────────────────────────────────
  // Existem para que nenhuma tela monte URL concatenando string à mão.

  static String toPublicRanking(String slug, String year) => '/c/$slug/$year';

  static String toPublicPointsTable(String slug, String year) =>
      '/c/$slug/$year/pontos';

  static String toPublicStatement(String slug, String year, String memberId) =>
      '/c/$slug/$year/associado/$memberId';

  static String toMemberStatement(String memberId) =>
      '/clube/associados/$memberId';

  static String toAttendance(String activityId) =>
      '/clube/atividades/$activityId/presenca';

  static String toEditActivity(String activityId) =>
      '/clube/atividades/$activityId/editar';

  /// Link divulgável do clube, o que vai no rodapé da mensagem do WhatsApp.
  /// Sem o ano: é o endereço curto, que **nunca muda**.
  static String shareLink(String host, String slug) => '$host/c/$slug';
}
