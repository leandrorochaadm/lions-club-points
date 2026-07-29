/// Fora da web não existe convite de instalação.
class PwaInstall {
  const PwaInstall();

  /// `true` quando o navegador ofereceu o convite e ele ainda não foi usado.
  bool get isAvailable => false;

  /// Abre o convite do navegador. Devolve `true` se o usuário instalou.
  Future<bool> prompt() async => false;

  /// Marca como dispensado — o convite não volta.
  void dismiss() {}

  /// `true` quando o usuário já dispensou o convite antes.
  bool get wasDismissed => true;
}
