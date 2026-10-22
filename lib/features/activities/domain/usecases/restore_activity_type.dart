import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';

/// Volta a oferecer um tipo arquivado, respeitando o teto de tipos oferecidos.
///
/// **Existe pelo mesmo motivo que [CreateActivityType]:** desarquivar consome
/// vaga. Os dois caminhos que ocupam vaga são criar e reativar — arquivar
/// libera, e por isso segue como repasse puro, sem usecase.
///
/// É a decisão que se esquece ao implementar só o botão: sem esta leitura, um
/// clube com 20 tipos oferecidos reativaria o 21º: nada o impede, porque o
/// servidor não confere o teto.
///
/// Gravou com sucesso e veio `club`, publica o snapshot do ano em andamento: a
/// tabela de pontos fica em `public_club`, que toda publicação regrava.
class RestoreActivityType {
  const RestoreActivityType(
    this._repository, {
    PublicSnapshotPublisher? publisher,
    DateTime Function() now = DateTime.now,
  }) : _publisher = publisher,
       _now = now;

  final ActivityTypeRepository _repository;
  final PublicSnapshotPublisher? _publisher;
  final DateTime Function() _now;

  Future<Result<void>> call({required String clubId, required String id, Club? club}) async {
    // Todos, não só os oferecidos: quem conta é `countOffered`, do domínio — o
    // mesmo cuidado que a criação toma.
    final existing = await _repository.list(clubId, onlyOffered: false);

    return switch (existing) {
      Failed(:final failure) => Result<void>.failure(failure),
      Success(:final value) =>
        ActivityType.canOfferMore(value)
            ? _restore(id, club)
            : Future.value(const Result<void>.failure(ActivityTypeLimitReached())),
    };
  }

  Future<Result<void>> _restore(String id, Club? club) async {
    final restored = await _repository.restore(id);
    if (restored is Success<void>) await _publish(club);
    return restored;
  }

  Future<void> _publish(Club? club) async {
    if (club == null) return;
    await PublicSnapshotRefresh.run(_publisher, club: club, years: [LionsYear.fromDate(_now())]);
  }
}
