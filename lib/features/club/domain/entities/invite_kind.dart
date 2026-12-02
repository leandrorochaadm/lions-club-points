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
  founder,

  /// "Esta pessoa é o outro dirigente deste clube." Emitido pelo próprio
  /// fundador ao terminar o cadastro.
  partner;

  /// Valor gravado na coluna `club_invite.kind`.
  String get value => name;

  static InviteKind fromValue(String? value) => InviteKind.values.firstWhere(
    (kind) => kind.name == value,
    // Convite desconhecido é tratado como `partner`: é o tipo que **não**
    // deixa escolher cargo. Errar para o lado que pergunta menos evitaria, no
    // pior caso, uma escolha inválida; errar para o outro deixaria a tela
    // pedindo um cargo que o convite já define.
    orElse: () => InviteKind.partner,
  );
}
