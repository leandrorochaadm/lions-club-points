import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/datasources/legacy_admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';

/// Implementação sobre o PocketBase. As ações do admin passam pelo
/// `AdminActions` com as primitivas daqui; os métodos legados só servem ao
/// caminho legado e saem no passo 27.
///
/// Cada método é `guard(...)` chamando o datasource e convertendo model →
/// entidade. Nenhum `if` que não seja sobre presença de dado: quem decide são
/// o domain e as API Rules.
class AdminRepositoryImpl implements AdminRepository, AdminManagementRepository {
  const AdminRepositoryImpl(this._remote, this._legacy);

  final AdminRemoteDataSource _remote;
  final LegacyAdminRemoteDataSource _legacy;

  @override
  Future<Result<List<AdminClub>>> listClubs() =>
      guard(() async => (await _remote.listClubs()).map((model) => model.toEntity()).toList());

  @override
  Future<Result<AdminClubDetail>> clubDetail(String clubId) => guard(
    () async => (await _remote.clubDetail(clubId)).toEntity(),
    notFoundLabel: 'o clube',
  );

  @override
  Future<Result<void>> setBlocked({required String clubId, required bool blocked}) =>
      guard(() => _remote.setBlocked(clubId: clubId, blocked: blocked));

  @override
  Future<Result<void>> reopenYear({required String clubId, required LionsYear year}) => guard(
    () => _remote.reopenYear(clubId: clubId, year: year),
    year: year.label,
  );

  @override
  Future<Result<void>> restoreAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  }) => guard(
    () => _legacy.restoreAccess(
      clubId: clubId,
      role: role,
      memberId: memberId,
      authUserId: authUserId,
    ),
  );

  @override
  Future<Result<void>> revokeAccess({required String clubId, required ClubRole role}) => guard(
    () => _legacy.revokeAccess(clubId: clubId, role: role),
    // `P0007` chega como "não encontrado", e o rótulo genérico diria "o
    // registro não foi encontrado" — que não ajuda ninguém a entender que o
    // cargo estava vago.
    onNotFound: () => const NotFound('ninguém ocupando esse cargo'),
  );

  @override
  Future<Result<PartnerInvite>> issuePartnerInvite({
    required String clubId,
    required ClubRole role,
  }) => guard(() async => (await _legacy.issuePartnerInvite(clubId: clubId, role: role)).toEntity());

  @override
  Future<Result<List<AdminInvite>>> listFounderInvites() =>
      guard(() async => (await _remote.listFounderInvites()).map((model) => model.toEntity()).toList());

  @override
  Future<Result<AdminInvite>> issueFounderInvite({required String note}) =>
      guard(() async => (await _legacy.issueFounderInvite(note)).toEntity());

  @override
  Future<Result<void>> revokeFounderInvite(String code) => guard(() => _legacy.revokeFounderInvite(code));

  @override
  Future<Result<AdminAccessSlot?>> accessSlot({required String clubId, required ClubRole role}) => guard(() async {
    final slot = await _remote.accessSlot(clubId: clubId, role: role);
    if (slot == null) return null;
    final inviteRecordId = slot.inviteRecordId;
    return (
      accessId: slot.id,
      inviteCode: inviteRecordId == null ? null : InviteCode.fromRecordId(inviteRecordId),
    );
  });

  @override
  Future<Result<void>> saveAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  }) => guard(() => _remote.saveAccess(clubId: clubId, role: role, memberId: memberId, authUserId: authUserId));

  @override
  Future<Result<List<String>>> claimedInviteCodes({required String clubId, required ClubRole role}) => guard(
    () async => [
      for (final id in await _remote.claimedInviteRecordIds(clubId: clubId, role: role)) InviteCode.fromRecordId(id),
    ],
  );

  @override
  Future<Result<void>> removeAccess(
    AdminAccessSlot slot, {
    required DateTime at,
    List<String> alsoRevoke = const [],
  }) => guard(
    () => _remote.removeAccess(
      accessId: slot.accessId,
      inviteRecordId: slot.inviteCode == null ? null : InviteCode.toRecordId(slot.inviteCode!),
      alsoRevokeRecordIds: [for (final code in alsoRevoke) InviteCode.toRecordId(code)],
      at: at,
    ),
    // Acesso apagado por outro entre a leitura e o envio responde 404 no batch.
    onNotFound: () => const NotFound('ninguém ocupando esse cargo'),
  );

  @override
  Future<Result<void>> upsertTerm(Term term) => guard(() => _remote.upsertTerm(term));

  @override
  Future<Result<List<PartnerInvite>>> pendingPartnerInvites(String clubId) =>
      guard(() async => (await _remote.pendingPartnerInvites(clubId)).map((model) => model.toEntity()).toList());

  @override
  Future<Result<void>> savePartnerInvite(ClubInvite invite, {List<PartnerInvite> revoke = const []}) => guard(
    () => _remote.savePartnerInvite(
      invite,
      revokeRecordIds: [for (final pending in revoke) InviteCode.toRecordId(pending.code)],
    ),
    notFoundLabel: 'o convite pendente',
    onDuplicate: _inviteDuplicate,
  );

  @override
  Future<Result<void>> createFounderInvite(ClubInvite invite) =>
      guard(() => _remote.createFounderInvite(invite), onDuplicate: _inviteDuplicate);

  @override
  Future<Result<ClubInvite?>> inviteByCode(String code) =>
      guard(() async => (await _remote.inviteByCode(code))?.toEntity());

  @override
  Future<Result<void>> revokeInvites(List<String> codes, {required DateTime at}) => guard(
    () => _remote.revokeInvites([for (final code in codes) InviteCode.toRecordId(code)], at),
    notFoundLabel: 'o convite',
  );

  /// A mensagem nunca chega à tela: o usecase repete e, esgotado, devolve
  /// `UnexpectedFailure`.
  static Failure _inviteDuplicate(String? field) => field == PbFields.id
      ? const Duplicate(S.registerClubFailed, field: InviteCode.takenField)
      : const UnexpectedFailure();
}
