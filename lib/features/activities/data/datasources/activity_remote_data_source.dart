import 'package:lions_club_points/features/activities/data/datasources/supabase_activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

/// Contrato de acesso remoto a tipos de participação, participações, presença
/// e causas globais.
///
/// O servidor confere só o clube, o clube ativo e a relação do mesmo clube.
/// Ano encerrado, teto de tipos e nomes ficam no domain.
abstract interface class ActivityRemoteDataSource {
  /// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
  factory ActivityRemoteDataSource(SupabaseClient client) = SupabaseActivityRemoteDataSource;

  /// Tipos do clube, por nome. [onlyOffered] deixa de fora os arquivados.
  Future<List<ActivityTypeModel>> listTypes(String clubId, {required bool onlyOffered});

  Future<ActivityTypeModel> createType({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  });

  Future<ActivityTypeModel> updateType({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  });

  Future<void> archiveType(String id);

  /// Limpa `archived_at`. O teto de tipos é do `RestoreActivityType`.
  Future<void> restoreType(String id);

  /// Participações do ano, da mais recente para a mais antiga.
  Future<List<ActivityModel>> listByYear(String clubId, int year);

  Future<ActivityModel> byId(String id);

  Future<ActivityModel> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  });

  Future<ActivityModel> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  });

  Future<void> cancel(String id);

  /// Ids dos associados com presença marcada.
  Future<Set<String>> attendanceOf(String activityId);

  /// Grava só a diferença: remove quem foi desmarcado e cria quem foi marcado.
  Future<void> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  });

  /// Nomes dos presentes por participação, para a planilha.
  Future<Map<String, List<String>>> attendeesByActivity(String clubId, int year);

  /// Todos os pares (atividade, associado) do ano, inclusive de canceladas.
  Future<List<AttendanceModel>> attendancesOfYear(String clubId, int year);

  /// As causas ainda oferecidas, por nome. Coleção global, sem clube.
  Future<List<GlobalCauseModel>> listGlobalCauses();
}
