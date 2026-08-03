import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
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
/// **O banco também garante o teto**, pelo gatilho `activity_type_limit`. A
/// duplicação é intencional e tem divisão de trabalho: o gatilho garante mesmo
/// que o app erre; aqui a recusa chega antes, sem viagem de rede, com a mesma
/// mensagem que a tela sabe mostrar.
class CreateActivityType {
  const CreateActivityType(this._repository);

  final ActivityTypeRepository _repository;

  Future<Result<ActivityType>> call({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async {
    // A pontuação é conferida **antes** da leitura: recusar por causa dela não
    // depende de saber quantos tipos o clube tem, e ir ao banco para descobrir o
    // que já se sabe é uma viagem de rede desperdiçada.
    if (!ActivityType.isValidPoints(defaultPoints)) {
      return Future.value(
        const Result<ActivityType>.failure(
          ValidationFailure(S.pointsMustBePositive, field: 'points'),
        ),
      );
    }

    // Lista **todos**, e não só os oferecidos: o teto conta os oferecidos, e a
    // contagem de quem sabe filtrar é do domínio (`countOffered`). Pedir a lista
    // já filtrada funcionaria hoje e quebraria no dia em que `onlyOffered`
    // mudasse de padrão — e quebraria em silêncio, aceitando o 21º tipo.
    final existing = await _repository.list(clubId, onlyOffered: false);

    return switch (existing) {
      Failed(:final failure) => Result<ActivityType>.failure(failure),
      Success(:final value) =>
        ActivityType.canOfferMore(value)
            ? _repository.create(
                clubId: clubId,
                name: name.trim(),
                description: _cleaned(description),
                defaultPoints: defaultPoints,
              )
            : Future.value(
                const Result<ActivityType>.failure(ActivityTypeLimitReached()),
              ),
    };
  }

  /// Descrição em branco vira nula.
  ///
  /// O campo é opcional, e um formulário que o deixa vazio manda `''` — que o
  /// `check` do banco recusa, e que na tabela pública viraria uma linha de
  /// descrição vazia abaixo do nome. Nulo é a ausência; string vazia é ausência
  /// disfarçada de conteúdo.
  static String? _cleaned(String? description) {
    final trimmed = description?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
