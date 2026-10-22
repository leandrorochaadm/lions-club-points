import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/activity_type_rules.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

/// Edita um tipo de participação com as mesmas regras da criação.
///
/// **Existe porque ganhou decisão:** o nome único e a descrição eram
/// `unique`/`check` do Postgres e agora são conferidos aqui. Não aplica o teto:
/// renomear não ocupa vaga, e um catálogo com 20 tipos continua editável.
class UpdateActivityType {
  const UpdateActivityType(this._repository);

  final ActivityTypeRepository _repository;

  Future<Result<ActivityType>> call({
    required String clubId,
    required String id,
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

    final existing = await _repository.list(clubId, onlyOffered: false);

    return switch (existing) {
      Failed(:final failure) => Result<ActivityType>.failure(failure),
      // Manter o próprio nome não é duplicado: o próprio id é ignorado.
      Success(:final value) when ActivityTypeRules.isNameTaken(value, name, exceptId: id) =>
        const Result<ActivityType>.failure(
          Duplicate(S.activityTypeNameTaken, field: ActivityTypeFields.name),
        ),
      Success() => _repository.update(
        id: id,
        name: name.trim(),
        description: ActivityTypeRules.cleanDescription(description),
        defaultPoints: defaultPoints,
      ),
    };
  }
}
