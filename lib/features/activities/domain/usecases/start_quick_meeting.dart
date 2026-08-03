import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

/// Atalho "nova reunião": um toque cria a participação e leva direto ao
/// formulário, onde a presença é marcada.
///
/// É o caminho mais usado do sistema — o secretário, de pé, logo depois da
/// reunião. Nenhum formulário: tipo padrão do clube, data de hoje e o valor
/// que o tipo tiver naquele momento.
///
/// A adoção do projeto depende deste caminho ser curto; por isso ele é uma
/// operação de domínio, e não uma sequência montada dentro do botão.
class StartQuickMeeting {
  const StartQuickMeeting(this._types, this._activities);

  /// Tipo usado quando existe. É o padrão criado junto com o clube.
  static const String defaultTypeName = 'Reunião ordinária';

  final ActivityTypeRepository _types;
  final ActivityRepository _activities;

  Future<Result<Activity>> call({
    required String clubId,
    required DateTime today,
  }) async {
    final types = await _types.list(clubId);
    return switch (types) {
      Failed(:final failure) => Result<Activity>.failure(failure),
      Success(:final value) => _create(clubId, today, value),
    };
  }

  Future<Result<Activity>> _create(
    String clubId,
    DateTime today,
    List<ActivityType> types,
  ) {
    final type = _defaultType(types);
    if (type == null) {
      // Clube sem nenhum tipo oferecido: não dá para criar a reunião sem
      // inventar um valor de pontos, e inventar seria decidir no lugar do
      // clube.
      return Future.value(
        const Result<Activity>.failure(
          ValidationFailure(
            'Cadastre um tipo de participação antes de criar a reunião.',
          ),
        ),
      );
    }

    return _activities.create(
      clubId: clubId,
      activityTypeId: type.id,
      name: type.name,
      date: DateTime(today.year, today.month, today.day),
      points: type.defaultPoints,
    );
  }

  /// A reunião ordinária, quando o clube a mantém; senão, o primeiro tipo
  /// oferecido — o clube pode ter renomeado tudo.
  ActivityType? _defaultType(List<ActivityType> types) {
    final offered = types.where((type) => type.isOffered).toList();
    if (offered.isEmpty) return null;
    return offered.firstWhere(
      (type) => type.name.toLowerCase() == defaultTypeName.toLowerCase(),
      orElse: () => offered.first,
    );
  }
}
