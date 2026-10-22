import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/datasources/legacy_admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';

/// Implementação sobre o PocketBase; até o passo 21, convites e acessos ainda
/// passam pelo datasource legado.
///
/// Cada método é `guard(...)` chamando o datasource e convertendo model →
/// entidade. Nenhum `if` que não seja sobre presença de dado: quem decide são
/// o domain e as API Rules.
class AdminRepositoryImpl implements AdminRepository {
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
}
