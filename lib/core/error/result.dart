import 'package:lions_club_points/core/error/failures.dart';

/// Resultado de uma operação que pode falhar de forma esperada.
///
/// É o que os repositórios devolvem. Torna a falha visível na assinatura e
/// impede que uma exceção crua atravesse a fronteira entre camadas.
sealed class Result<T> {
  const Result();

  /// Sucesso, com o valor produzido.
  const factory Result.success(T value) = Success<T>;

  /// Falha esperada do domínio.
  const factory Result.failure(Failure failure) = Failed<T>;

  /// `true` quando a operação deu certo.
  bool get isSuccess => this is Success<T>;

  /// Valor em caso de sucesso, `null` em caso de falha.
  T? get valueOrNull => switch (this) {
    Success<T>(:final value) => value,
    Failed<T>() => null,
  };

  /// Falha em caso de erro, `null` em caso de sucesso.
  Failure? get failureOrNull => switch (this) {
    Success<T>() => null,
    Failed<T>(:final failure) => failure,
  };

  /// Aplica [transform] ao valor, preservando a falha.
  Result<R> map<R>(R Function(T value) transform) => switch (this) {
    Success<T>(:final value) => Result<R>.success(transform(value)),
    Failed<T>(:final failure) => Result<R>.failure(failure),
  };
}

/// Ramo de sucesso de [Result].
final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;

  @override
  bool operator ==(Object other) => other is Success<T> && other.value == value;

  @override
  int get hashCode => Object.hash(Success<T>, value);
}

/// Ramo de falha de [Result].
final class Failed<T> extends Result<T> {
  const Failed(this.failure);

  final Failure failure;

  @override
  bool operator ==(Object other) =>
      other is Failed<T> && other.failure.runtimeType == failure.runtimeType;

  @override
  int get hashCode => Object.hash(Failed<T>, failure.runtimeType);
}
