import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'attendance_form.g.dart';

/// Envio da presença.
///
/// Guarda **apenas** o estado do envio — enviando, falhou, concluiu. Quem está
/// marcado é estado local da tela, do formulário: não é regra de negócio, é o
/// que o usuário acabou de tocar, e mantê-lo aqui faria o `AsyncValue` de erro
/// derrubar a marcação.
@riverpod
class AttendanceForm extends _$AttendanceForm {
  @override
  Future<void> build(String activityId, String clubId) async {}

  /// Salva a sala inteira de uma vez.
  ///
  /// Em caso de falha, o estado vira erro e a `SubmitBar` mostra a faixa — a
  /// tela continua intacta, com a marcação preservada, pronta para tentar de
  /// novo.
  Future<void> save(Set<String> presentMemberIds) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(activityRepositoryProvider)
          .saveAttendance(
            clubId: clubId,
            activityId: activityId,
            presentMemberIds: presentMemberIds,
          )
          .unwrap();

      // A pontuação mudou: o ranking e a lista de atividades precisam ser
      // relidos na próxima vez que forem exibidos.
      ref.invalidate(activityAttendanceProvider(activityId));
      ref.invalidate(clubActivitiesProvider);
      ref.invalidate(clubRankingProvider);
    });
  }
}
