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

/// Which main phrase the You card shows.
// REQ-079
enum RankingStanding {
  /// Below the 1st place and alone in the position: how many points to climb.
  climb,

  /// Another member shares the position.
  tied,

  /// 1st alone, with more points than the 2nd.
  lead,

  /// 1st alone with the same points as the 2nd, ahead by the tiebreak.
  aheadByParticipations,
}

/// Where the signed-in member stands in the ranking of the current year.
// REQ-076
class RankingNeighborhood extends Equatable {
  const RankingNeighborhood({
    required this.position,
    this.pointsToClimb,
    this.pointsToBePassed,
    this.standing = RankingStanding.climb,
    this.leadPoints,
  });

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

  /// Which main phrase the card shows.
  // REQ-079
  final RankingStanding standing;

  /// Points the member has over the 2nd place when 1st alone: the member's
  /// points minus the points of the 2nd. `null` when the member is not 1st
  /// alone or nobody else is in the ranking.
  // REQ-079
  final int? leadPoints;

  /// Whether another member shares the member's position.
  // REQ-079
  bool get isTied => standing == RankingStanding.tied;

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
    final leadPoints = _leadPoints(ranking.entries, entry);
    return RankingNeighborhood(
      position: entry.position,
      pointsToClimb: _pointsToClimb(ranking.entries, entry),
      pointsToBePassed: _pointsToBePassed(ranking.entries, entry),
      standing: _standing(ranking.entries, entry, leadPoints),
      leadPoints: leadPoints,
    );
  }

  // REQ-079
  static bool _isTied(List<RankingEntry> entries, RankingEntry member) =>
      entries.any((other) => other.memberId != member.memberId && other.position == member.position);

  // REQ-079
  static RankingStanding _standing(List<RankingEntry> entries, RankingEntry member, int? leadPoints) {
    if (_isTied(entries, member)) return RankingStanding.tied;
    if (leadPoints == null) return RankingStanding.climb;
    return leadPoints == 0 ? RankingStanding.aheadByParticipations : RankingStanding.lead;
  }

  // REQ-079
  static int? _leadPoints(List<RankingEntry> entries, RankingEntry member) {
    if (member.position != 1 || _isTied(entries, member)) return null;
    final below = entries.where((other) => other.position > member.position);
    if (below.isEmpty) return null;
    // Entries come sorted from the best place: the first one below is the 2nd.
    return member.points - below.first.points;
  }

  // REQ-077
  static int? _pointsToClimb(List<RankingEntry> entries, RankingEntry member) {
    if (_isTied(entries, member)) return null;
    final above = entries.where((other) => other.position < member.position);
    if (above.isEmpty) return null;
    // Entries come sorted from the best place: the last one above is the closest.
    return above.last.points - member.points + climbMargin;
  }

  // REQ-078
  static int? _pointsToBePassed(List<RankingEntry> entries, RankingEntry member) {
    if (member.position == 1 && !_isTied(entries, member)) return null;
    final below = entries.where((other) => other.position > member.position);
    if (below.isEmpty) return null;
    // Entries come sorted from the best place: the first one below is the closest.
    return member.points - below.first.points + passMargin;
  }

  @override
  List<Object?> get props => [position, pointsToClimb, pointsToBePassed, standing, leadPoints];
}
