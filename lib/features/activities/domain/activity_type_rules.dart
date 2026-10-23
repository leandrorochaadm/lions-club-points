import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';

/// Nomes dos campos do formulário de tipo, usados para apontar a recusa.
abstract final class ActivityTypeFields {
  static const String name = 'name';
  static const String description = 'description';
  static const String points = 'points';
}

/// Regras de nome, descrição e pontos do tipo de participação.
///
/// Eram `check`/`unique` do Postgres. Agora o domain é o único guardião, e este
/// é o lugar único para criar e editar.
abstract final class ActivityTypeRules {
  /// Primeira recusa, nesta ordem: pontos, nome, descrição. `null` se tudo certo.
  static Failure? checkInput({
    required String name,
    required int defaultPoints,
    String? description,
  }) {
    if (!ActivityType.isValidPoints(defaultPoints)) {
      return const ValidationFailure(S.pointsMustBePositive, field: ActivityTypeFields.points);
    }
    if (name.trim().isEmpty) {
      return const ValidationFailure(S.requiredField, field: ActivityTypeFields.name);
    }
    final cleaned = cleanDescription(description);
    if (cleaned != null && cleaned.runes.length > ActivityType.maxDescriptionLength) {
      return const ValidationFailure(S.typeDescriptionTooLong, field: ActivityTypeFields.description);
    }
    return null;
  }

  /// Descrição em branco vira nula; senão, o texto aparado.
  static String? cleanDescription(String? description) {
    final trimmed = description?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// `true` se algum tipo de [types] (oferecido ou arquivado) já usa [name].
  ///
  /// Comparação exata, com `trim`, diferenciando maiúsculas, como o antigo
  /// `unique (club_id, name)`. [exceptId] ignora o próprio tipo na edição.
  static bool isNameTaken(Iterable<ActivityType> types, String name, {String? exceptId}) {
    final wanted = name.trim();
    return types.any((t) => t.id != exceptId && t.name.trim() == wanted);
  }
}
