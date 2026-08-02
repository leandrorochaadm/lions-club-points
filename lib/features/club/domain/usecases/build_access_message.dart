/// Monta a mensagem que o presidente cola no WhatsApp para avisar a pessoa
/// que ela já pode entrar.
///
/// O clube é autossuficiente: **o sistema não envia nada**. Quem comunica o
/// acesso é o presidente, pelo mesmo WhatsApp que ele já usa para falar com o
/// secretário. Sem esta mensagem pronta, ele teria de explicar por conta
/// própria o que é usuário, o que é senha e por que o sistema vai pedir outra
/// senha logo na entrada — e é aí que um leigo desiste.
///
/// O formato é conteúdo de negócio, não de tela: o clube leria a mesma coisa
/// impressa. Por isso mora no domínio, com teste próprio, e não dentro do
/// botão de copiar.
///
/// **Não explica por que quem está no cargo fica fora do ranking**
/// (`OfficerRankingNotice`). Essa explicação é longa, e no WhatsApp ela empurra
/// para baixo o que a mensagem existe para dizer: o endereço, o usuário e a
/// senha. Ela aparece no primeiro acesso e na faixa do ranking — nos dois casos
/// diante de quem já está dentro do sistema e pode perguntar "e eu, cadê?".
class BuildAccessMessage {
  const BuildAccessMessage();

  /// [login] é o WhatsApp da pessoa, que também é a senha inicial.
  String call({
    required String memberName,
    required String clubName,
    required String link,
    required String login,
  }) {
    // Só o primeiro nome: a mensagem é pessoal, não um ofício.
    final firstName = memberName.trim().split(' ').first;

    return [
      '$firstName, você já pode lançar a presença dos associados '
          'do $clubName.',
      '',
      'Abra este endereço no celular:',
      // Sozinho na linha e sem ponto final — é o que garante que o WhatsApp o
      // transforme em algo tocável.
      link,
      '',
      'Para entrar:',
      'Usuário: $login',
      'Senha: $login',
      '',
      'É o seu número de WhatsApp nos dois campos.',
      '',
      'Na primeira vez, o sistema vai pedir que você escolha uma senha só '
          'sua. Escolha uma que você lembre e não conte a ninguém — é ela que '
          'garante que só você lança as presenças.',
      '',
      // Sem isto, quem recebe a mensagem imagina que precisa arranjar senha
      // para os 50 associados. Só duas pessoas lançam; o resto do clube só
      // olha, e olha sem senha nenhuma.
      'Só você e o presidente entram com senha, porque são vocês dois que '
          'lançam as presenças.',
      'Os outros associados não precisam de senha nem de cadastro: eles só '
          'abrem o endereço do ranking e veem os pontos.',
    ].join('\n');
  }
}
