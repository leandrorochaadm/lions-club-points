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

/// A conta entrou, mas não está ligada a clube nenhum.
///
/// O caso real é quase sempre o mesmo: a pessoa tocou em "Entrar com o Google"
/// antes de ligar o Google ao acesso dela. O provedor cria uma conta nova, com
/// o e-mail do Gmail, que não tem vínculo com clube — e uma mensagem de "não
/// encontrado" a deixaria sem saber o que fazer.
class NoClubForAccount extends Failure {
  const NoClubForAccount();

  /// Curta de propósito: quem explica o caso ao usuário é a `NoClubView`, para
  /// onde o `ErrorView` desvia antes de chegar a montar esta mensagem. Ter o
  /// texto longo nos dois lugares só criaria duas redações para desencontrar.
  @override
  String get message => 'Esta conta não está ligada a um clube.';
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

/// A conta do Google escolhida já pertence a outro acesso.
///
/// Diferente de [AuthFailure], aqui nada foi digitado errado: o vínculo é que
/// não pode ser feito. Por isso a mensagem diz o que fazer em vez de sugerir
/// que a pessoa tente de novo com mais cuidado.
class IdentityTaken extends Failure {
  const IdentityTaken();

  @override
  String get message =>
      'Esta conta do Google já está sendo usada por outro acesso. '
      'Peça a alguém do clube para redefinir o seu acesso em '
      '"Acessos" — depois disso você poderá ligar o Google de novo.';
}

/// O número informado no cadastro não pode virar acesso.
///
/// **A mensagem não confirma que existe conta com aquele número.** O login é o
/// WhatsApp da pessoa, e responder "este número já está cadastrado" a quem
/// digitou um número qualquer transforma o formulário em consulta: dá para
/// descobrir quem está na plataforma testando números. Por isso o texto trata
/// os dois casos — número errado e número já usado — do mesmo jeito, e aponta
/// as duas saídas.
class AccountTaken extends Failure {
  const AccountTaken();

  @override
  String get message =>
      'Não foi possível criar o acesso com este número. Confira o número '
      'informado; se você já tem acesso, entre pela tela inicial.';
}

/// A conta já pertence a um clube — cadastrar outro não é possível.
class AccountHasClub extends Failure {
  const AccountHasClub();

  @override
  String get message =>
      'Esta conta já tem acesso a um clube. Saia e entre de novo para abri-lo, '
      'ou peça a alguém do clube para redefinir o seu acesso.';
}

/// O convite não serve mais — ou nunca serviu.
///
/// A mensagem trata todos os casos igual, e isso é escolha: dizer "este código
/// foi revogado" confirmaria a um estranho que ele existiu. Ela diz o que
/// fazer, que é a única coisa útil para quem está do outro lado.
class InvalidInvite extends Failure {
  const InvalidInvite();

  @override
  String get message =>
      'Este convite não é válido. Confira se você abriu o link que recebeu, '
      'ou peça um novo a quem enviou.';
}

/// Falha não prevista. É o caso que a tela reporta como "tente de novo".
class UnexpectedFailure extends Failure {
  const UnexpectedFailure();

  @override
  String get message => 'Não foi possível concluir. Tente de novo.';
}
