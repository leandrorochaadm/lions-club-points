import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';

/// Contrato dos tipos de atividade do clube.
abstract interface class ActivityTypeRepository {
  /// [onlyOffered] deixa de fora os tipos arquivados — usado nos cadastros
  /// novos; a tela de manutenção lista todos.
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  });

  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
  });

  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
  });

  /// Deixa de oferecer o tipo. Não exclui: as atividades passadas mantêm o
  /// tipo que tinham.
  Future<Result<void>> archive(String id);
}

/// Contrato das atividades e da presença.
abstract interface class ActivityRepository {
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year);

  Future<Result<Activity>> byId(String id);

  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
  });

  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
  });

  /// Cancela a atividade. Os pontos deixam de contar para todos os presentes;
  /// o registro continua no histórico.
  Future<Result<void>> cancel(String id);

  /// Ids dos associados com presença marcada na atividade.
  Future<Result<Set<String>>> attendanceOf(String activityId);

  /// Grava a presença da atividade inteira, substituindo a marcação anterior.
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
