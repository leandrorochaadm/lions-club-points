/// Falhas do domínio.
///
/// São o vocabulário de erro que a apresentação enxerga. A tela decide o que
/// mostrar a partir **do tipo** da falha, nunca comparando a mensagem.
///
/// [Failure] implementa `Exception` por um motivo único: permitir que
/// `ResultX.unwrap()` a coloque no ramo de erro de um `AsyncValue`. Esse é o
/// único `throw` do aplicativo — ver `core/error/result_x.dart`.
library;

/// Raiz de toda falha esperada do domínio.
sealed class Failure implements Exception {
  const Failure();

  /// Mensagem pronta para leitura, em português, sem jargão de software.
  String get message;

  @override
  String toString() => '$runtimeType: $message';
}

/// O que se procurava não existe — ou não é visível para quem procura.
class NotFound extends Failure {
  const NotFound([this.what]);

  /// O que não foi encontrado, em português ('a atividade', 'o associado').
  final String? what;

  @override
  String get message => what == null
      ? 'Não encontramos o que você procura.'
      : 'Não encontramos $what.';
}

/// A operação existe, mas quem pediu não pode executá-la.
class PermissionDenied extends Failure {
  const PermissionDenied();

  @override
  String get message => 'Você não tem permissão para fazer isso.';
}

/// Ano leonístico encerrado: nada mais entra nem muda nele.
class YearClosed extends Failure {
  const YearClosed(this.year);

  /// Ano no formato exibido ao usuário, ex.: `2026-2027`.
  final String year;

  @override
  String get message =>
      'O ano $year foi encerrado e não aceita mais lançamentos. '
      'Peça a reabertura ao administrador da plataforma.';
}

/// Clube bloqueado pelo administrador da plataforma.
class ClubBlocked extends Failure {
  const ClubBlocked();

  @override
  String get message =>
      'Este clube está bloqueado. Fale com o administrador da plataforma.';
}

/// Falha que sabe **qual campo** do formulário está errado.
///
/// A `SubmitBar` usa isto para destacar o campo em vez de exibir uma faixa
/// genérica — o usuário precisa ver o erro onde vai corrigi-lo.
mixin FieldFailure on Failure {
  /// Nome do campo, no vocabulário do formulário ('cnpj', 'name').
  String? get field;
}

/// Já existe um registro com o mesmo dado único.
class Duplicate extends Failure with FieldFailure {
  const Duplicate(this.message, {this.field});

  @override
  final String message;

  @override
  final String? field;
}

/// Sem conexão, tempo esgotado ou servidor indisponível.
class NetworkFailure extends Failure {
  const NetworkFailure();

  @override
  String get message =>
      'Não foi possível conectar. '
      'Verifique sua internet e tente de novo.';
}

/// Dado inválido. Quando [field] vem preenchido, a tela aponta o campo em vez
/// de exibir uma faixa genérica.
class ValidationFailure extends Failure with FieldFailure {
  const ValidationFailure(this.message, {this.field});

  @override
  final String message;

  @override
  final String? field;
}

/// Credencial inválida ou sessão expirada.
class AuthFailure extends Failure {
  const AuthFailure([this.message = 'Usuário ou senha incorretos.']);

  @override
  final String message;
}

/// Falha não prevista. É o caso que a tela reporta como "tente de novo".
class UnexpectedFailure extends Failure {
  const UnexpectedFailure();

  @override
  String get message => 'Não foi possível concluir. Tente de novo.';
}
