import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';

/// Extrato e tabela de pontos da página pública.
///
/// Com `snapshots`, lê a cópia pronta. Sem ele vale o caminho legado
/// (`RankingRepository.publicStatement`/`publicPointsTable`), que existe só até
/// o passo 27.
class GetPublicSnapshot {
  const GetPublicSnapshot(this._ranking, {PublicSnapshotRepository? snapshots}) : _snapshots = snapshots;

  final RankingRepository _ranking;
  final PublicSnapshotRepository? _snapshots;

  Future<Result<Statement>> statement({
    required String slug,
    required LionsYear year,
    required String memberId,
  }) async {
    final snapshots = _snapshots;
    if (snapshots == null) {
      return _ranking.publicStatement(slug: slug, year: year, memberId: memberId);
    }
    switch (await snapshots.publicYear(slug, year)) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        final statement = value?.statements[memberId];
        if (statement == null) return const Result.failure(NotFound('este extrato'));
        return Result.success(statement);
    }
  }

  Future<Result<PointsTable>> pointsTable(String slug) async {
    final snapshots = _snapshots;
    if (snapshots == null) return _ranking.publicPointsTable(slug);
    switch (await snapshots.publicClub(slug)) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        if (value == null) return const Result.failure(NotFound('este clube'));
        return Result.success(value.pointsTable);
    }
  }
}
