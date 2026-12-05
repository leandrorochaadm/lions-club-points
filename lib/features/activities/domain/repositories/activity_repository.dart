import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';

/// Contrato do catálogo de tipos de participação do clube.
abstract interface class ActivityTypeRepository {
  /// [onlyOffered] deixa de fora os tipos arquivados — usado nos lançamentos
  /// novos; a tela de manutenção lista todos, e o teto de tipos precisa de todos
  /// para contar corretamente só os oferecidos.
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  });

  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  });

  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  });

  /// Deixa de oferecer o tipo. Não exclui: as participações passadas mantêm o
  /// tipo que tinham.
  Future<Result<void>> archive(String id);

  /// Volta a oferecer um tipo arquivado — o caminho de volta de [archive].
  ///
  /// Consome vaga no teto, e por isso quem chama é `RestoreActivityType`, não a
  /// tela: a decisão é do domínio.
  Future<Result<void>> restore(String id);
}

/// REQ-082: writes the flag Conta na sequência of an activity type.
abstract interface class ActivityTypeStreakWriter {
  Future<Result<void>> setCountsForStreak({required String id, required bool value});
}

/// Contrato das causas globais do Lions.
///
/// **Só leitura, e é definitivo:** a lista é do Lions Internacional, mantida pelo
/// administrador da plataforma direto no banco. Nenhuma tela do clube escreve
/// aqui, e a RLS recusaria se tentasse.
abstract interface class GlobalCauseRepository {
  /// As causas ainda oferecidas, em ordem alfabética.
  Future<Result<List<GlobalCause>>> list();
}

/// Contrato das participações e da presença.
abstract interface class ActivityRepository {
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year);

  Future<Result<Activity>> byId(String id);

  /// [date] is the start date; saves a single-day activity (end = start).
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  });

  /// [date] is the start date; saves a single-day activity (end = start).
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  });

  /// Cancela a participação. Os pontos deixam de contar para todos os presentes;
  /// o registro continua no histórico.
  Future<Result<void>> cancel(String id);

  /// Ids dos associados com presença marcada na participação.
  Future<Result<Set<String>>> attendanceOf(String activityId);

  /// Grava a presença da participação inteira, substituindo a marcação anterior.
  ///
  /// É uma operação só, e não uma marcação por associado: o secretário salva a
  /// sala inteira de uma vez, e uma falha no meio não pode deixar metade
  /// lançada.
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  });
}

/// REQ-051: saves an activity with a start date and an end date.
abstract interface class ActivityDateRangeWriter {
  Future<Result<Activity>> createWithDateRange({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  });

  Future<Result<Activity>> updateWithDateRange({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  });
}
