import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/attendance.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/score_calculator.dart';

/// Pontuações do ano com as atividades e presenças que as originaram.
typedef ScoredYear = ({List<MemberScore> scores, List<Activity> activities, List<Attendance> attendances});

/// Junta as leituras cruas e entrega ao [ScoreCalculator].
///
/// As leituras saem **juntas**: sete idas ao servidor em fila deixariam a tela
/// lenta. A ordem das falhas é **fixa** (members, accesses, terms, activities,
/// attendances) para o resultado ser previsível no teste.
class ComputeScores {
  const ComputeScores({
    required RankingSourceRepository sources,
    required ActivityRepository activities,
    required AttendanceRepository attendances,
    required DateTime Function() now,
  }) : _sources = sources,
       _activities = activities,
       _attendances = attendances,
       _now = now;

  final RankingSourceRepository _sources;
  final ActivityRepository _activities;
  final AttendanceRepository _attendances;
  final DateTime Function() _now;

  /// Quem concorre no [year] e quanto somou. Não ordena.
  Future<Result<List<MemberScore>>> scores(String clubId, LionsYear year) async {
    return switch (await scoredYear(clubId, year)) {
      Failed(:final failure) => Result.failure(failure),
      Success(:final value) => Result.success(value.scores),
    };
  }

  /// Igual a [scores], mas devolve também as atividades e presenças lidas, para
  /// a publicação montar os extratos sem ler tudo de novo.
  Future<Result<ScoredYear>> scoredYear(String clubId, LionsYear year) async {
    final current = LionsYear.fromDate(_now());

    final membersFuture = _sources.members(clubId);
    // Os acessos só valem no ano corrente; nos outros, o pedido seria à toa.
    final accessesFuture = year == current
        ? _sources.accesses(clubId)
        : Future<Result<List<ClubAccess>>>.value(const Result.success(<ClubAccess>[]));
    final termsFuture = _sources.terms(clubId, year);
    final activitiesFuture = _activities.listByYear(clubId, year);
    final attendancesFuture = _attendances.attendancesOfYear(clubId, year);

    final List<Member> members;
    switch (await membersFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        members = value;
    }
    final List<ClubAccess> accesses;
    switch (await accessesFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        accesses = value;
    }
    final List<Term> terms;
    switch (await termsFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        terms = value;
    }
    final List<Activity> activities;
    switch (await activitiesFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        activities = value;
    }
    final List<Attendance> attendances;
    switch (await attendancesFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        attendances = value;
    }

    final scores = ScoreCalculator.scores(
      year: year,
      current: current,
      members: members,
      activities: activities,
      attendances: attendances,
      accesses: accesses,
      terms: terms,
    );
    return Result.success((scores: scores, activities: activities, attendances: attendances));
  }

  /// Extrato de qualquer associado — inclusive dirigente e inativo. A posição
  /// fica nula.
  Future<Result<Statement>> statement(String memberId, LionsYear year) async {
    final Member member;
    switch (await _sources.member(memberId)) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        member = value;
    }

    final activitiesFuture = _activities.listByYear(member.clubId, year);
    final attendancesFuture = _attendances.attendancesOfYear(member.clubId, year);

    final List<Activity> activities;
    switch (await activitiesFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        activities = value;
    }
    final List<Attendance> attendances;
    switch (await attendancesFuture) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        attendances = value;
    }

    return Result.success(
      ScoreCalculator.statement(
        memberId: memberId,
        memberName: member.fullName,
        year: year,
        activities: activities,
        attendances: attendances,
      ),
    );
  }
}
