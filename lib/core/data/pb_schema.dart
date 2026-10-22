/// Nomes das coleções do PocketBase.
///
/// Único lugar com estas grafias: datasources e mappers usam as constantes.
/// Os valores batem com `pb_migrations/1792540800_init_schema.js`.
abstract final class PbCollections {
  static const String users = 'users';
  static const String superusers = '_superusers';
  static const String club = 'club';
  static const String clubInvite = 'club_invite';
  static const String clubInviteContact = 'club_invite_contact';
  static const String member = 'member';
  static const String clubAccess = 'club_access';
  static const String term = 'term';
  static const String globalCause = 'global_cause';
  static const String activityType = 'activity_type';
  static const String activity = 'activity';
  static const String attendance = 'attendance';
  static const String lionsYearStatus = 'lions_year_status';
  static const String publicClub = 'public_club';
  static const String publicYear = 'public_year';

  /// As coleções do app (`users` e as 13 criadas pela migration), sem a
  /// `_superusers`, que é de sistema.
  static const List<String> all = [
    users,
    club,
    clubInvite,
    clubInviteContact,
    member,
    clubAccess,
    term,
    globalCause,
    activityType,
    activity,
    attendance,
    lionsYearStatus,
    publicClub,
    publicYear,
  ];
}

/// Nomes dos campos do PocketBase, um por nome distinto.
///
/// Não diz de qual coleção o campo é: quem lê o datasource vê pela coleção
/// da chamada.
abstract final class PbFields {
  // Sistema.
  static const String id = 'id';
  static const String created = 'created';
  static const String updated = 'updated';
  static const String email = 'email';
  static const String emailVisibility = 'emailVisibility';
  static const String password = 'password';
  static const String passwordConfirm = 'passwordConfirm';
  static const String oldPassword = 'oldPassword';

  // `users`.
  static const String mustChangePassword = 'must_change_password';
  static const String sawOfficerNotice = 'saw_officer_notice';

  // Coleções do app.
  static const String name = 'name';
  static const String city = 'city';
  static const String state = 'state';
  static const String division = 'division';
  static const String district = 'district';
  static const String cnpj = 'cnpj';
  static const String address = 'address';
  static const String presidentName = 'president_name';
  static const String presidentWhatsapp = 'president_whatsapp';
  static const String secretaryName = 'secretary_name';
  static const String secretaryWhatsapp = 'secretary_whatsapp';
  static const String slug = 'slug';
  static const String blockedAt = 'blocked_at';
  static const String founderInvite = 'founder_invite';
  static const String kind = 'kind';
  static const String role = 'role';
  static const String club = 'club';
  static const String clubName = 'club_name';
  static const String note = 'note';
  static const String createdBy = 'created_by';
  static const String expiresAt = 'expires_at';
  static const String revokedAt = 'revoked_at';
  static const String claimedAt = 'claimed_at';
  static const String claimedBy = 'claimed_by';
  static const String invite = 'invite';
  static const String firstName = 'first_name';
  static const String lastName = 'last_name';
  static const String whatsapp = 'whatsapp';
  static const String active = 'active';
  static const String member = 'member';
  static const String user = 'user';
  static const String lionsYear = 'lions_year';
  static const String archivedAt = 'archived_at';
  static const String description = 'description';
  static const String defaultPoints = 'default_points';
  static const String activityType = 'activity_type';
  static const String activity = 'activity';
  static const String date = 'date';
  static const String points = 'points';
  static const String globalCause = 'global_cause';
  static const String canceledAt = 'canceled_at';
  static const String canceledBy = 'canceled_by';
  static const String closedAt = 'closed_at';
  static const String closedBy = 'closed_by';
  static const String reopenedAt = 'reopened_at';
  static const String pointsTable = 'points_table';
  static const String years = 'years';
  static const String status = 'status';
  static const String scores = 'scores';
  static const String statements = 'statements';
}

/// Parâmetros de query lidos pelas API Rules.
abstract final class PbQueryParams {
  static const String slug = 'slug';
}

/// Caminhos de `expand` dos registros.
///
/// Back-relation: `<coleção>_via_<campo>`. Caminho de leitura:
/// `'$prefix.<relação>.<campo>'`.
abstract final class PbExpand {
  static const String prefix = 'expand';
  static const String attendanceViaActivity = 'attendance_via_activity';
}
