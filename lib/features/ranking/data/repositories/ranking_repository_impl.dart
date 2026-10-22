import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/models/public_snapshot_models.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';

class RankingRepositoryImpl implements RankingRepository, RankingSourceRepository, PublicSnapshotRepository {
  const RankingRepositoryImpl(this._remote);

  final RankingRemoteDataSource _remote;

  @override
  Future<Result<List<MemberScore>>> scores(String clubId, LionsYear year) => guard(() async {
    final rows = await _remote.scores(clubId, year.startYear);
    return rows.map((row) => row.toEntity()).toList();
  }, notFoundLabel: 'o ranking deste ano');

  @override
  Future<Result<List<Member>>> members(String clubId) => guard(() async {
    final rows = await _remote.members(clubId);
    return rows.map((row) => row.toEntity()).toList();
  });

  @override
  Future<Result<Member>> member(String memberId) =>
      guard(() async => (await _remote.member(memberId)).toEntity(), notFoundLabel: 'este associado');

  @override
  Future<Result<List<ClubAccess>>> accesses(String clubId) => guard(() async {
    final rows = await _remote.accesses(clubId);
    return rows.map((row) => row.toEntity()).toList();
  });

  @override
  Future<Result<List<Term>>> terms(String clubId, LionsYear year) => guard(() async {
    final rows = await _remote.terms(clubId, year.startYear);
    return rows.map((row) => row.toEntity()).toList();
  });

  @override
  Future<Result<List<MemberScore>>> publicScores(String slug, LionsYear year) => guard(() async {
    final rows = await _remote.publicScores(slug, year.startYear);
    return rows.map((row) => row.toEntity()).toList();
  }, notFoundLabel: 'este clube');

  @override
  Future<Result<Statement>> statement(String memberId, LionsYear year) => guard(() async {
    final rows = await _remote.statement(memberId, year.startYear);
    final name = await _remote.memberName(memberId);
    return Statement(
      memberId: memberId,
      memberName: name,
      year: year,
      entries: rows.map((row) => row.toEntity()).toList(),
    );
  }, notFoundLabel: 'este associado');

  @override
  Future<Result<Statement>> publicStatement({
    required String slug,
    required LionsYear year,
    required String memberId,
  }) => guard(() async {
    final header = await _remote.publicStatementHeader(
      slug: slug,
      year: year.startYear,
      memberId: memberId,
    );

    // Cabeçalho vazio significa que o associado não aparece no ranking
    // daquele ano: dirigente, quem saiu do clube, ou clube/slug que não
    // existe. Todos respondem igual — o extrato de quem não concorre não
    // é público.
    if (header == null) throw const NotFoundException();

    final rows = await _remote.publicStatement(
      slug: slug,
      year: year.startYear,
      memberId: memberId,
    );

    return Statement(
      memberId: memberId,
      memberName: header.fullName,
      year: year,
      entries: rows.map((row) => row.toEntity()).toList(),
      position: header.position,
    );
  }, notFoundLabel: 'este extrato');

  @override
  Future<Result<PointsTable>> pointsTable(String clubId) =>
      guard(() async => _toTable(await _remote.pointsTable(clubId)));

  @override
  Future<Result<PointsTable>> publicPointsTable(String slug) => guard(
    () async => _toTable(await _remote.publicPointsTable(slug)),
    notFoundLabel: 'este clube',
  );

  @override
  Future<Result<PublicClubSnapshot?>> publicClub(String slug) =>
      guard(() async => (await _remote.publicClub(slug))?.toEntity(), notFoundLabel: 'este clube');

  @override
  Future<Result<PublicYearSnapshot?>> publicYear(String slug, LionsYear year) =>
      guard(() async => (await _remote.publicYear(slug, year.startYear))?.toEntity(), notFoundLabel: 'este clube');

  @override
  Future<Result<bool>> hasPublicYear(String clubId, LionsYear year) =>
      guard(() => _remote.hasPublicYear(clubId, year.startYear));

  @override
  Future<Result<void>> savePublicSnapshot(PublicClubSnapshot club, PublicYearSnapshot year) => guard(
    () => _remote.savePublicSnapshot(
      PublicClubSnapshotModel.fromEntity(club),
      PublicYearSnapshotModel.fromEntity(year),
    ),
  );

  /// Converte e entrega ao domínio. A **ordem alfabética** é aplicada em
  /// `PointsTable.from` — aqui não há mais nada a decidir, porque não há mais
  /// dois grupos para separar.
  PointsTable _toTable(List<PointsTableRowModel> rows) => PointsTable.from(rows.map((row) => row.toEntity()).toList());
}
