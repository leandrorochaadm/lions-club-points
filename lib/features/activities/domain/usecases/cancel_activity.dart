import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/write_guard.dart';

/// Cancela uma atividade que não aconteceu.
///
/// Os pontos de todos os presentes deixam de contar — o cálculo do ranking
/// ignora atividade cancelada —, e o registro continua no histórico. Nada é
/// apagado.
///
/// O clube e o estado do ano vêm de quem chama (a tela, que já os tem), e não do
/// `ClubRepository`: um teste protegido cancela pelo provider de produção sem
/// sobrescrever esse repositório. A tela sempre passa `club`. Sem `status` (estado
/// ainda desconhecido), só o bloqueio do clube é conferido.
///
/// Cancelada com sucesso e com `club`, publica o snapshot do ano da atividade.
class CancelActivity {
  const CancelActivity(this._repository, {PublicSnapshotPublisher? publisher}) : _publisher = publisher;

  final ActivityRepository _repository;
  final PublicSnapshotPublisher? _publisher;

  Future<Result<void>> call(String activityId, {Club? club, YearStatus? status}) async {
    final activity = await _repository.byId(activityId);
    switch (activity) {
      case Failed(:final failure):
        return Result<void>.failure(failure);
      // Cancelar o que já está cancelado não é erro de sistema: é a regra
      // dizendo que não há o que fazer.
      case Success(:final value) when !value.canBeCanceled:
        return const Result<void>.failure(ValidationFailure('Esta atividade já foi cancelada.'));
      case Success(:final value):
        if (club != null) {
          // Estado de outro ano é erro de programação de quem chama.
          if (status != null && status.year != value.lionsYear) {
            return const Result<void>.failure(UnexpectedFailure());
          }
          final refusal = WriteGuard.check(club: club, status: status);
          if (refusal != null) return Result<void>.failure(refusal);
        }
        final canceled = await _repository.cancel(activityId);
        if (club != null && canceled is Success<void>) {
          await PublicSnapshotRefresh.run(_publisher, club: club, years: [value.lionsYear]);
        }
        return canceled;
    }
  }
}
