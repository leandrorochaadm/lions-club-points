/// Exceções tipadas do aplicativo.
///
/// Nascem no `datasource`, ao traduzir um erro cru do SDK do servidor, e morrem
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
///
/// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
/// O PocketBase não levanta regra de negócio; o domain devolve o `Failure` antes da escrita.
class YearClosedException extends AppException {
  const YearClosedException({super.cause});
}

/// O clube está bloqueado pelo administrador da plataforma.
///
/// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
/// O PocketBase não levanta regra de negócio; o domain devolve o `Failure` antes da escrita.
class ClubBlockedException extends AppException {
  const ClubBlockedException({super.cause});
}

/// Violação de unicidade — CNPJ de clube ou nome de associado repetido.
class DuplicateException extends AppException {
  const DuplicateException({this.field, super.cause});

  /// Campo que já existe, quando o banco permite identificá-lo.
  final String? field;
}

/// O clube já tem o número máximo de tipos de participação oferecidos.
///
/// Vem do código `P0008`, levantado pelo gatilho `activity_type_limit`. Tem
/// exceção própria, e não uma [ValidationException] genérica, porque a recusa
/// não é sobre o dado digitado: o nome está certo, os pontos estão certos, e
/// mandar "confira os dados informados" faria o secretário revisar um formulário
/// que não tem defeito. O que ele precisa saber é que há um teto, e que a saída
/// é deixar de oferecer algum tipo antes de criar outro.
///
/// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
/// O PocketBase não levanta regra de negócio; o domain devolve o `Failure` antes da escrita.
class ActivityTypeLimitException extends AppException {
  const ActivityTypeLimitException({super.cause});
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

/// O número informado já tem conta no provedor de autenticação.
///
/// Não diz de quem é a conta, e não deve passar a dizer: o número identifica
/// uma pessoa, e confirmar que ela está cadastrada é informação de terceiro.
class AccountTakenException extends AppException {
  const AccountTakenException({super.cause});
}

/// O convite não serve: inexistente, revogado, vencido, já usado, ou para um
/// cargo que já foi ocupado no clube.
///
/// Vem do código `P0006`. **Os cinco casos chegam iguais de propósito**: a
/// função do banco não distingue "não existe" de "revogado" para não confirmar
/// a um estranho que aquele código existiu um dia. Quem distingue os estados
/// aproveitáveis é `invite_preview`, antes de qualquer escrita — esta exceção
/// é a recusa final, e nela a distinção não teria a quem servir.
///
/// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
/// O PocketBase não levanta regra de negócio; o domain devolve o `Failure` antes da escrita.
class InvalidInviteException extends AppException {
  const InvalidInviteException({super.cause});
}

/// Qualquer erro que não se encaixe nos anteriores.
class UnexpectedException extends AppException {
  const UnexpectedException({super.cause});
}
