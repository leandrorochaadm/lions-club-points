import 'package:equatable/equatable.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';

/// Points added on top of the gap so the member passes, not ties, the one above.
// REQ-077
const int climbMargin = 1;

/// Points added on top of the gap so the member below passes, not ties, the
/// member.
// REQ-078
const int passMargin = 1;

/// Where the signed-in member stands in the ranking of the current year.
// REQ-076
class RankingNeighborhood extends Equatable {
  const RankingNeighborhood({required this.position, this.pointsToClimb, this.pointsToBePassed});

  /// The member's place in the ranking, shared when tied.
  final int position;

  /// Points the member still needs to climb a position: the points of the
  /// member just above, minus the member's points, plus [climbMargin]. The
  /// tiebreak by participations does not count. `null` when there is no better
  /// position or when another member shares the member's position.
  // REQ-077
  final int? pointsToClimb;

  /// Points the member just below still needs to pass the member: the
  /// member's points, minus the points of the member just below, plus
  /// [passMargin]. `null` when there is no worse position or when the member is
  /// 1st alone.
  // REQ-078
  final int? pointsToBePassed;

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
    return RankingNeighborhood(
      position: entry.position,
      pointsToClimb: _pointsToClimb(ranking.entries, entry),
      pointsToBePassed: _pointsToBePassed(ranking.entries, entry),
    );
  }

  // REQ-077
  static int? _pointsToClimb(List<RankingEntry> entries, RankingEntry member) {
    final isTied = entries.any((other) => other.memberId != member.memberId && other.position == member.position);
    if (isTied) return null;
    final above = entries.where((other) => other.position < member.position);
    if (above.isEmpty) return null;
    // Entries come sorted from the best place: the last one above is the closest.
    return above.last.points - member.points + climbMargin;
  }

  // REQ-078
  static int? _pointsToBePassed(List<RankingEntry> entries, RankingEntry member) {
    final isTied = entries.any((other) => other.memberId != member.memberId && other.position == member.position);
    if (member.position == 1 && !isTied) return null;
    final below = entries.where((other) => other.position > member.position);
    if (below.isEmpty) return null;
    // Entries come sorted from the best place: the first one below is the closest.
    return member.points - below.first.points + passMargin;
  }

  @override
  List<Object?> get props => [position, pointsToClimb, pointsToBePassed];
}
