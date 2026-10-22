/// Em que pé está o convite que a pessoa acabou de abrir.
///
/// **É um estado, e não um booleano, e essa é a decisão central desta tela.**
/// O link chega pelo WhatsApp e fica lá para sempre: a pessoa toca nele de novo
/// dias depois, o cônjuge abre o mesmo link, o próprio fundador volta para
/// conferir. Nessas horas, "este convite não é válido" manda alguém procurar o
/// administrador da plataforma por um problema que não existe.
///
/// Cada valor tem uma saída diferente na tela, e é por isso que são cinco.
enum InviteStatus {
  /// Aproveitável: a tela monta o formulário.
  valid,

  /// Já foi usado **por esta conta**. É a retomada de quem fechou a aba no
  /// meio: a tela oferece "Continuar", e o destino depende de o clube já
  /// existir.
  claimedByMe,

  /// Já foi usado por outra conta. Só aparece para quem ainda enxerga o convite
  /// depois de usado (os dirigentes do clube); para os demais o servidor nem
  /// confirma que ele existe, e o valor é [unknown]. O cargo já ocupado não é
  /// mais conferido aqui.
  claimed,

  /// Passou do prazo sem ser usado. Distinto de [unknown] de propósito: aqui a
  /// saída é pedir outro, e não conferir se o link está certo.
  expired,

  /// Não existe **ou** foi revogado. Inclui o convite usado por outra pessoa,
  /// que o servidor não mostra.
  ///
  /// Os dois casos são o mesmo valor de propósito: separá-los confirmaria a um
  /// estranho que aquele código existiu um dia. É a mesma escolha da leitura
  /// pública por slug, que responde "não encontrado" tanto para slug
  /// inexistente quanto para clube bloqueado.
  unknown;

  /// Valor devolvido por `invite_preview`, em snake_case.
  String get value => switch (this) {
    InviteStatus.valid => 'valid',
    InviteStatus.claimedByMe => 'claimed_by_me',
    InviteStatus.claimed => 'claimed',
    InviteStatus.expired => 'expired',
    InviteStatus.unknown => 'unknown',
  };

  /// Resposta desconhecida cai em [unknown]: diante de algo que não se entende,
  /// a tela recusa. O contrário deixaria passar um formulário sobre um convite
  /// que ninguém confirmou.
  static InviteStatus fromValue(String? value) => InviteStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => InviteStatus.unknown,
  );
}
