/// Builds the ready message the board sends to a member along with the access link.
class BuildAccessLinkMessage {
  const BuildAccessLinkMessage();

  // REQ-047
  String call({required String memberName, required String clubName, required String link}) {
    final firstName = memberName.trim().split(RegExp(r'\s+')).first;
    return [
      '$firstName, a diretoria do $clubName gerou o seu link de acesso.',
      '',
      'Abra este endereço no celular e crie a sua senha:',
      // Alone on its line, with no period, so WhatsApp makes it tappable.
      link,
    ].join('\n');
  }
}
