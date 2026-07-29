import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

/// Cancela uma atividade que não aconteceu.
///
/// Os pontos de todos os presentes deixam de contar — o cálculo do ranking
/// ignora atividade cancelada —, e o registro continua no histórico. Nada é
/// apagado.
class CancelActivity {
  const CancelActivity(this._repository);

  final ActivityRepository _repository;

  Future<Result<void>> call(String activityId) async {
    final activity = await _repository.byId(activityId);
    return switch (activity) {
      Failed(:final failure) => Result<void>.failure(failure),
      // Cancelar o que já está cancelado não é erro de sistema: é a regra
      // dizendo que não há o que fazer.
      Success(:final value) when !value.canBeCanceled =>
        const Result<void>.failure(
          ValidationFailure('Esta atividade já foi cancelada.'),
        ),
      Success() => _repository.cancel(activityId),
    };
  }
}
