import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/public_snapshot_builder.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/compute_scores.dart';

/// Monta e grava a cópia pronta da página pública de um clube num ano.
class PublishPublicSnapshot implements PublicSnapshotPublisher, PublicSnapshotEnsurer {
  const PublishPublicSnapshot({
    required PublicSnapshotRepository snapshots,
    required ComputeScores compute,
    required RankingRepository ranking,
    required ClubRepository club,
  }) : _snapshots = snapshots,
       _compute = compute,
       _ranking = ranking,
       _club = club;

  final PublicSnapshotRepository _snapshots;
  final ComputeScores _compute;
  final RankingRepository _ranking;
  final ClubRepository _club;

  /// Lê tudo junto e grava `public_club` e `public_year`.
  ///
  /// Se alguma leitura falhar, devolve a **primeira** falha na ordem fixa
  /// scoredYear → yearStatus → pointsTable → yearsWithActivity, sem gravar.
  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    final scoredFuture = _compute.scoredYear(club.id, year);
    final statusFuture = _club.yearStatus(club.id, year);
    final tableFuture = _ranking.pointsTable(club.id);
    final yearsFuture = _club.yearsWithActivity(club.id);

    final ScoredYear scored;
    switch (await scoredFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        scored = value;
    }
    final YearStatus status;
    switch (await statusFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        status = value;
    }
    final PointsTable table;
    switch (await tableFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        table = value;
    }
    final List<LionsYear> withActivity;
    switch (await yearsFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        withActivity = value;
    }

    // Ano só com atividade cancelada também entra (R9), mesmo que a leitura de
    // anos ainda não o traga.
    final years = LionsYear.distinctDescending([
      ...withActivity.map((item) => item.startYear),
      if (scored.activities.isNotEmpty) year.startYear,
    ]);

    return _snapshots.savePublicSnapshot(
      PublicSnapshotBuilder.club(club: club, pointsTable: table, years: years),
      PublicSnapshotBuilder.year(
        clubId: club.id,
        year: year,
        status: status,
        scores: scored.scores,
        activities: scored.activities,
        attendances: scored.attendances,
      ),
    );
  }

  /// Publica só se o ano ainda não foi publicado.
  ///
  /// Quem chama (passos 22–23) ignora o `Failed`: a publicação não desfaz a
  /// escrita de origem, e o inesperado já chega ao Sentry pelo
  /// `RemoteDataSource.run`.
  @override
  Future<Result<void>> ensure(Club club, LionsYear year) async {
    switch (await _snapshots.hasPublicYear(club.id, year)) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        if (value) return const Result.success(null);
    }
    return call(club, year);
  }
}
