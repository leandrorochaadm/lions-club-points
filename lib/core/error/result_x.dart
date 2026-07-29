import 'package:lions_club_points/core/error/result.dart';

/// Fronteira **repositório → notifier**.
///
/// O notifier desembrulha o [Result]; a [Failure] vira exceção aqui e é
/// capturada pelo `AsyncValue` do próprio notifier. A exceção nasce e morre no
/// mesmo escopo — não atravessa camada. Serve só de canal, porque `AsyncValue`
/// é uma união `data | loading | error` e precisa de algo no ramo de erro.
///
/// **Este é o único `throw` do aplicativo.** Consequência garantida:
/// `AsyncError.error` é sempre uma `Failure` tipada, nunca uma string nem um
/// erro cru do SDK.
///
/// ```dart
/// @riverpod
/// Future<Club> club(Ref ref, String slug) async =>
///     (await ref.watch(clubRepositoryProvider).bySlug(slug)).unwrap();
/// ```
extension ResultX<T> on Result<T> {
  /// Devolve o valor ou lança a [Failure].
  T unwrap() => switch (this) {
    Success<T>(:final value) => value,
    Failed<T>(:final failure) => throw failure,
  };
}

/// Mesma fronteira, para quem tem o `Result` dentro de um `Future`.
extension FutureResultX<T> on Future<Result<T>> {
  /// Aguarda e desembrulha — ver [ResultX.unwrap].
  Future<T> unwrap() async => (await this).unwrap();
}
