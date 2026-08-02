/// Em que pé está um convite de fundação, na lista do administrador.
///
/// **São cinco porque são cinco as ações diferentes**, e não por gosto de
/// enumerar: o pendente se copia e se cancela, o vencido pede um convite novo,
/// o aceito está em andamento e não se toca, o que fundou é fim de linha, e o
/// cancelado é história. Um booleano "válido" apagaria justamente a diferença
/// que faz o administrador saber o que fazer.
///
/// O rótulo de cada valor mora em `core/strings.dart`, como todo texto de
/// interface: este enum é a decisão, não a palavra.
enum AdminInviteStatus {
  /// Emitido, dentro do prazo, e ninguém aceitou ainda. É o único estado em que
  /// o código ainda funciona.
  pending,

  /// Passou do prazo sem ninguém aceitar. Nada a fazer com ele: quem precisar
  /// entrar recebe um convite novo.
  expired,

  /// O administrador cancelou. Vence os demais estados na leitura: um convite
  /// cancelado não é "vencido" nem "pendente", ele está fora.
  revoked,

  /// Alguém criou a conta e reivindicou o convite, mas **ainda não cadastrou o
  /// clube**. É o estado retomável da `0014` — fechar a aba no meio não perde
  /// nada —, e é por isso que ele não pode ser cancelado.
  claimed,

  /// O convite fundou o clube. Fim de linha, e o único estado que tem um nome
  /// para mostrar ao lado.
  founded,
}
