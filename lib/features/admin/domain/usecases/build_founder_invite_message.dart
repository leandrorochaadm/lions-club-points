import 'package:lions_club_points/core/utils/formatters.dart';

/// Monta a mensagem que o administrador da plataforma cola no WhatsApp para
/// convidar um clube novo a entrar.
///
/// **Irmã de `BuildInviteMessage`, e diferente dela em três pontos** — que são
/// justamente o que separa fundar um clube de entrar num que já existe:
///
/// - **não nomeia clube nenhum**, porque ele ainda não existe;
/// - **não fala em cargo**, porque quem aceita é que escolhe se é presidente ou
///   secretário (`0014`);
/// - explica que há **duas etapas**: criar a conta e, depois, cadastrar o
///   clube. Sem isso, quem chega ao fim da primeira acha que terminou.
///
/// O formato é conteúdo de negócio, não de tela: o clube leria a mesma coisa
/// impressa. Por isso mora no domínio, com teste próprio, e não dentro do botão
/// de copiar.
///
/// **Não explica por que quem está no cargo fica fora do ranking**
/// (`OfficerRankingNotice`). Essa explicação é longa, e no WhatsApp ela empurra
/// para baixo o link e o prazo — o que a mensagem existe para entregar. Ela
/// aparece no primeiro acesso e na faixa do ranking, diante de quem já está
/// dentro do sistema.
class BuildFounderInviteMessage {
  const BuildFounderInviteMessage();

  /// [link] é o endereço completo, já com o código do convite. [expiresAt] é o
  /// prazo **que o banco carimbou** — nunca um recalculado na tela.
  String call({required String link, required DateTime? expiresAt}) => [
    'Você foi convidado para cadastrar o seu Lions Clube no sistema de pontos '
        'de participação dos associados.',
    '',
    'Abra este endereço no celular e crie o seu acesso:',
    // Sozinho na linha e sem ponto final — é o que garante que o WhatsApp o
    // transforme em algo tocável.
    link,
    '',
    'São duas etapas: primeiro você informa o seu nome, o seu WhatsApp e '
        'escolhe uma senha só sua; depois cadastra os dados do clube. '
        'Escolha uma senha que você lembre e não conte a ninguém.',
    '',
    // Sem isto, quem recebe imagina que precisa arranjar senha para os 50
    // associados — e é aí que um leigo desiste antes de começar.
    'Só duas pessoas do clube entram com senha, porque são elas que lançam as '
        'presenças.',
    'Os outros associados não precisam de senha nem de cadastro: eles só abrem '
        'o endereço do ranking e veem os pontos.',
    '',
    // **A data por extenso, e não "vale por 30 dias".** A mensagem é lida no
    // WhatsApp semanas depois, longe de qualquer tela: um prazo relativo não
    // diz a partir de quando conta, e quem abre no dia 20 não tem como saber.
    _deadline(expiresAt),
  ].join('\n');

  String _deadline(DateTime? expiresAt) => expiresAt == null
      ? 'Este convite não tem prazo para ser usado.'
      : 'Este convite vale até ${Fmt.date(expiresAt)}. Depois dessa data ele '
            'deixa de funcionar e será preciso pedir outro.';
}
