import 'package:equatable/equatable.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';

/// Where the signed-in member stands in the ranking of the current year.
// REQ-076
class RankingNeighborhood extends Equatable {
  const RankingNeighborhood({required this.position});

  /// The member's place in the ranking, shared when tied.
  final int position;

  /// The member's neighborhood, or `null` when there is nothing to show: a
  /// ranking of another year, a ranking without list, or a member who does not
  /// compete (president and secretary of the year).
  // REQ-076
  static RankingNeighborhood? of({
    required Ranking ranking,
    required String memberId,
    required LionsYear currentYear,
  }) {
    if (ranking.year != currentYear) return null;
    if (ranking.blank != RankingBlank.none) return null;
    if (ranking.excludes(memberId)) return null;
    final entry = ranking.entries.firstWhere((entry) => entry.memberId == memberId);
    return RankingNeighborhood(position: entry.position);
  }

  @override
  List<Object?> get props => [position];
}
