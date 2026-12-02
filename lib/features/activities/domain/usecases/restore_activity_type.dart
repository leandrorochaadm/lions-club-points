import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

/// Volta a oferecer um tipo arquivado, respeitando o teto de tipos oferecidos.
///
/// **Existe pelo mesmo motivo que [CreateActivityType]:** desarquivar consome
/// vaga. Os dois caminhos que ocupam vaga são criar e reativar — arquivar
/// libera, e por isso segue como repasse puro, sem usecase.
///
/// É a decisão que se esquece ao implementar só o botão: sem esta leitura, um
/// clube com 20 tipos oferecidos reativaria o 21º e só descobriria o problema
/// pelo `P0008` do gatilho `activity_type_limit`, com mensagem vinda do banco.
class RestoreActivityType {
  const RestoreActivityType(this._repository);

  final ActivityTypeRepository _repository;

  Future<Result<void>> call({required String clubId, required String id}) async {
    // Todos, não só os oferecidos: quem conta é `countOffered`, do domínio — o
    // mesmo cuidado que a criação toma.
    final existing = await _repository.list(clubId, onlyOffered: false);

    return switch (existing) {
      Failed(:final failure) => Result<void>.failure(failure),
      Success(:final value) =>
        ActivityType.canOfferMore(value)
            ? _repository.restore(id)
            : Future.value(const Result<void>.failure(ActivityTypeLimitReached())),
    };
  }
}
