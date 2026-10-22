import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';

part 'public_snapshot.freezed.dart';

/// Cópia pronta do clube que a página pública lê (`public_club`).
@freezed
abstract class PublicClubSnapshot with _$PublicClubSnapshot {
  const factory PublicClubSnapshot({
    required String clubId,
    required String name,
    required PointsTable pointsTable,
    required List<LionsYear> years,
  }) = _PublicClubSnapshot;
}

/// Cópia pronta de um ano do clube que a página pública lê (`public_year`).
@freezed
abstract class PublicYearSnapshot with _$PublicYearSnapshot {
  const factory PublicYearSnapshot({
    required String clubId,
    required LionsYear year,
    required YearStatus status,
    required List<MemberScore> scores,

    /// Mapa `memberId → Statement`; o conteúdo (só quem está em [scores]) é
    /// decidido pelo `PublishPublicSnapshot`.
    required Map<String, Statement> statements,
  }) = _PublicYearSnapshot;
}
