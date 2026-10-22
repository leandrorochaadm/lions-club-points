import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/activity_type_rules.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

/// Cria um tipo de participação, respeitando o teto de tipos oferecidos.
///
/// **Existe porque ganhou decisão.** Até esta refatoração a criação era repasse
/// puro — o provider chamava o repositório e pronto —, e o projeto não cria
/// usecase para repasse puro. O teto mudou isso: agora há uma leitura antes da
/// escrita (contar os oferecidos) e uma recusa com falha de domínio, que é
/// exatamente o critério do guia de convenções para o usecase existir.
///
/// O domain é o único guardião do teto, do nome único e da descrição; o
/// servidor não confere nenhum deles.
class CreateActivityType {
  const CreateActivityType(this._repository);

  final ActivityTypeRepository _repository;

  Future<Result<ActivityType>> call({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async {
    final invalid = ActivityTypeRules.checkInput(
      name: name,
      defaultPoints: defaultPoints,
      description: description,
    );
    if (invalid != null) return Result<ActivityType>.failure(invalid);

    // Lista **todos**, e não só os oferecidos: o teto conta os oferecidos, e a
    // contagem de quem sabe filtrar é do domínio (`countOffered`), e o nome
    // único vale também para os arquivados.
    final existing = await _repository.list(clubId, onlyOffered: false);

    return switch (existing) {
      Failed(:final failure) => Result<ActivityType>.failure(failure),
      Success(:final value) when ActivityTypeRules.isNameTaken(value, name) => const Result<ActivityType>.failure(
        Duplicate(S.activityTypeNameTaken, field: ActivityTypeFields.name),
      ),
      Success(:final value) when !ActivityType.canOfferMore(value) => const Result<ActivityType>.failure(
        ActivityTypeLimitReached(),
      ),
      Success() => _repository.create(
        clubId: clubId,
        name: name.trim(),
        description: ActivityTypeRules.cleanDescription(description),
        defaultPoints: defaultPoints,
      ),
    };
  }
}
