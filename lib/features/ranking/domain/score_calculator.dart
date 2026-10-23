import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/attendance.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';

/// Calcula pontuação e extrato a partir das leituras cruas.
///
/// Não ordena nem calcula posição: isso é de `Ranking.from`.
abstract final class ScoreCalculator {
  /// Quem concorre no [year], com pontos e participações.
  ///
  /// Dirigentes saem pelos acessos vivos (só quando [year] é o [current]) e
  /// pelos mandatos do próprio [year]. A lista sai na ordem de [members].
  static List<MemberScore> scores({
    required LionsYear year,
    required LionsYear current,
    required List<Member> members,
    required List<Activity> activities,
    required List<Attendance> attendances,
    required List<ClubAccess> accesses,
    required List<Term> terms,
  }) {
    final validById = _validActivities(year, activities);
    final officers = <String>{
      if (year == current) ...accesses.map((access) => access.memberId),
      ...terms.where((term) => term.year == year).map((term) => term.memberId),
    };

    final pointsByMember = <String, int>{};
    final countByMember = <String, int>{};
    for (final attendance in attendances.toSet()) {
      final activity = validById[attendance.activityId];
      if (activity == null) continue;
      pointsByMember.update(attendance.memberId, (sum) => sum + activity.points, ifAbsent: () => activity.points);
      countByMember.update(attendance.memberId, (count) => count + 1, ifAbsent: () => 1);
    }

    return [
      for (final member in members)
        if (member.active && !officers.contains(member.id))
          MemberScore(
            memberId: member.id,
            fullName: member.fullName,
            points: pointsByMember[member.id] ?? 0,
            participations: countByMember[member.id] ?? 0,
          ),
    ];
  }

  /// Extrato de um associado no [year], por data e depois por nome.
  ///
  /// Vale para qualquer associado; a posição fica nula, quem conhece o ranking
  /// a preenche.
  static Statement statement({
    required String memberId,
    required String memberName,
    required LionsYear year,
    required List<Activity> activities,
    required List<Attendance> attendances,
  }) {
    final validById = _validActivities(year, activities);
    final entries = <Activity>[
      for (final attendance in attendances.toSet())
        if (attendance.memberId == memberId && validById.containsKey(attendance.activityId))
          validById[attendance.activityId]!,
    ]..sort(_byDateThenName);

    return Statement(
      memberId: memberId,
      memberName: memberName,
      year: year,
      entries: [
        for (final activity in entries)
          StatementEntry(
            date: activity.date,
            label: activity.name,
            points: activity.points,
            note: activity.note,
            cause: activity.globalCauseName,
          ),
      ],
    );
  }

  static Map<String, Activity> _validActivities(LionsYear year, List<Activity> activities) => {
    for (final activity in activities)
      if (activity.lionsYear == year && !activity.isCanceled) activity.id: activity,
  };

  static int _byDateThenName(Activity a, Activity b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}
