/// Exceções tipadas do aplicativo.
///
/// Nascem no `datasource`, ao traduzir um erro cru do SDK do Supabase, e morrem
/// no repositório, ao virarem [Failure] dentro de um `Result`. Nenhuma delas
/// atravessa a fronteira do repositório.
library;

/// Raiz de toda exceção tipada do aplicativo.
sealed class AppException implements Exception {
  const AppException({this.cause});

  /// Erro original do SDK, guardado só para diagnóstico — nunca exibido.
  final Object? cause;
}

/// Nenhuma linha encontrada onde exatamente uma era esperada.
class NotFoundException extends AppException {
  const NotFoundException({super.cause});
}

/// A política de acesso do banco recusou a operação.
class PermissionDeniedException extends AppException {
  const PermissionDeniedException({super.cause});
}

/// Escrita recusada porque o ano leonístico está encerrado.
class YearClosedException extends AppException {
  const YearClosedException({super.cause});
}

/// O clube está bloqueado pelo administrador da plataforma.
class ClubBlockedException extends AppException {
  const ClubBlockedException({super.cause});
}

/// Violação de unicidade — CNPJ de clube ou nome de associado repetido.
class DuplicateException extends AppException {
  const DuplicateException({this.field, super.cause});

  /// Campo que já existe, quando o banco permite identificá-lo.
  final String? field;
}

/// Falha de rede: sem conexão, tempo esgotado ou servidor fora do ar.
class NetworkException extends AppException {
  const NetworkException({super.cause});
}

/// Dado recusado por regra de validação do banco.
class ValidationException extends AppException {
  const ValidationException({this.field, super.cause});

  final String? field;
}

/// Falha de autenticação: credencial inválida ou sessão expirada.
class AuthenticationException extends AppException {
  const AuthenticationException({super.cause});
}

/// A conta do Google escolhida já pertence a outro acesso.
///
/// Acontece quando a pessoa tocou em "Entrar com o Google" antes de ligar o
/// Google ao acesso do clube: o GoTrue criou uma conta com aquele Gmail, e é
/// ela a dona da identidade agora.
class IdentityTakenException extends AppException {
  const IdentityTakenException({super.cause});
}

/// Qualquer erro que não se encaixe nos anteriores.
class UnexpectedException extends AppException {
  const UnexpectedException({super.cause});
}
