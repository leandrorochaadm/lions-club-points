import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';

/// Fronteira **datasource → repositório**: envolve a chamada e devolve
/// [Result], convertendo [AppException] em [Failure].
///
/// Todo método de repositório é escrito assim:
///
/// ```dart
/// @override
/// Future<Result<Club>> bySlug(String slug) =>
///     guard(() async => (await _remote.bySlug(slug)).toEntity());
/// ```
///
/// Escrever `try/catch` à mão dentro de um repositório é o sinal de que esta
/// peça não foi usada.
Future<Result<T>> guard<T>(
  Future<T> Function() body, {

  /// Nome do que se buscava, em português, usado na mensagem de [NotFound]
  /// ('a participação', 'o associado').
  String? notFoundLabel,

  /// Ano leonístico envolvido, usado na mensagem de [YearClosed].
  String? year,

  /// Traduz uma violação de unicidade na mensagem certa para o contexto.
  Failure Function(String? field)? onDuplicate,

  /// Troca o "não encontrado" genérico por uma falha que explica o caso — e,
  /// quando dá, diz o que fazer.
  Failure Function()? onNotFound,
}) async {
  try {
    return Result<T>.success(await body());
  } on AppException catch (e) {
    return Result<T>.failure(
      _toFailure(e, notFoundLabel, year, onDuplicate, onNotFound),
    );
  }
}

Failure _toFailure(
  AppException e,
  String? notFoundLabel,
  String? year,
  Failure Function(String? field)? onDuplicate,
  Failure Function()? onNotFound,
) => switch (e) {
  NotFoundException() => onNotFound?.call() ?? NotFound(notFoundLabel),
  PermissionDeniedException() => const PermissionDenied(),
  YearClosedException() => YearClosed(year ?? 'selecionado'),
  ClubBlockedException() => const ClubBlocked(),
  DuplicateException(:final field) =>
    onDuplicate?.call(field) ?? Duplicate('Este dado já está cadastrado.', field: field),
  ActivityTypeLimitException() => const ActivityTypeLimitReached(),
  NetworkException() => const NetworkFailure(),
  ValidationException(:final field) => ValidationFailure(
    'Confira os dados informados.',
    field: field,
  ),
  AuthenticationException() => const AuthFailure(),
  AccountTakenException() => const AccountTaken(),
  AccountHasClubException() => const AccountHasClub(),
  InvalidInviteException() => const InvalidInvite(),
  UnexpectedException() => const UnexpectedFailure(),
};
