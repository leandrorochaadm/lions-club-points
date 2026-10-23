/// Os dois tipos de convite.
///
/// A diferença que a tela precisa saber é uma só: o [founder] **não define
/// cargo**, e quem o recebe escolhe entre presidente e secretário; o [partner]
/// já vem com o cargo, e o que a pessoa mandar é ignorado.
///
/// O cargo é escolha de quem aceita porque presidente e secretário não têm
/// poderes diferentes em lugar nenhum do sistema. Ele serve para tirar a pessoa
/// do ranking, pelo mandato, e para nomear a linha na tela de acessos. Em clube
/// pequeno é comum que quem opere o sistema seja o secretário, e obrigá-lo a se
/// cadastrar como presidente seria pedir que ele registre um dado falso.
enum InviteKind {
  /// "Esta pessoa pode fundar um clube." Emitido pelo administrador da
  /// plataforma, fora do aplicativo.
  founder('founder'),

  /// "Esta pessoa é o outro dirigente deste clube." Emitido pelo próprio
  /// fundador ao terminar o cadastro.
  partner('partner');

  const InviteKind(this.apiValue);

  /// Valor gravado no campo `kind`. Escrito uma vez só, aqui.
  final String apiValue;

  /// Tipo assumido quando a resposta não traz `kind` (estados de recusa).
  ///
  /// É `partner` porque é o tipo que **não** deixa escolher cargo: errar para
  /// esse lado evita a tela pedir um cargo que o convite já define.
  static const InviteKind whenMissing = partner;

  /// Converte o valor do servidor. Valor desconhecido é quebra de contrato e
  /// lança [ArgumentError].
  static InviteKind fromApi(String raw) {
    for (final kind in values) {
      if (kind.apiValue == raw) return kind;
    }
    throw ArgumentError.value(raw, 'raw', 'Unknown invite kind');
  }
}
