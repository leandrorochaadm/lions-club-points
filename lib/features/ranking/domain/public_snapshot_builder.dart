import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/attendance.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/score_calculator.dart';

/// Decide o conteúdo da cópia pronta da página pública.
///
/// Antes, as funções `public_*` do banco decidiam isso na consulta; agora a
/// decisão é do domain e o servidor só guarda o resultado.
abstract final class PublicSnapshotBuilder {
  static PublicClubSnapshot club({
    required Club club,
    required PointsTable pointsTable,
    required List<LionsYear> years,
  }) => PublicClubSnapshot(clubId: club.id, name: club.name, pointsTable: pointsTable, years: years);

  /// Extrato **só** de quem está em [scores]: dirigente do ano e inativo não
  /// concorrem, então ficam sem extrato público. A posição é a de
  /// `Ranking.from` (empate divide a posição).
  static PublicYearSnapshot year({
    required String clubId,
    required LionsYear year,
    required YearStatus status,
    required List<MemberScore> scores,
    required List<Activity> activities,
    required List<Attendance> attendances,
  }) {
    final positions = {
      for (final entry in Ranking.from(year: year, scores: scores, status: status, hasActivity: true).entries)
        entry.memberId: entry.position,
    };

    return PublicYearSnapshot(
      clubId: clubId,
      year: year,
      status: status,
      scores: scores,
      statements: {
        for (final score in scores)
          score.memberId: ScoreCalculator.statement(
            memberId: score.memberId,
            memberName: score.fullName,
            year: year,
            activities: activities,
            attendances: attendances,
          ).copyWith(position: positions[score.memberId]),
      },
    );
  }
}
