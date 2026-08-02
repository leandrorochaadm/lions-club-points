import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/officer_ranking_notice.dart';

/// Monta a mensagem que o fundador cola no WhatsApp para convidar a outra
/// pessoa do clube.
///
/// O clube é autossuficiente: **o sistema não envia nada**. Quem convida é o
/// fundador, pelo mesmo WhatsApp que ele já usa. Sem esta mensagem pronta, ele
/// teria de explicar por conta própria o que é o link, por que só duas pessoas
/// entram com senha e o que a outra vai encontrar do lado de lá — e é aí que um
/// leigo desiste.
///
/// **Não menciona senha nenhuma, e isso é a diferença para
/// `BuildAccessMessage`.** Aquela mensagem existia para comunicar uma
/// credencial que o presidente havia criado; aqui quem aceita escolhe a própria
/// senha, e falar em senha só faria a pessoa procurar por uma que não existe.
///
/// O formato é conteúdo de negócio, não de tela: o clube leria a mesma coisa
/// impressa. Por isso mora no domínio, com teste próprio, e não dentro do botão
/// de copiar.
class BuildInviteMessage {
  const BuildInviteMessage();

  /// [link] é o endereço completo, já com o código do convite. [expiresAt] é o
  /// prazo **que o banco carimbou** — nunca um recalculado na tela, que
  /// divergiria da data real assim que os dois relógios discordassem.
  String call({
    required ClubRole role,
    required String clubName,
    required String link,
    required DateTime? expiresAt,
  }) => [
    'Você foi convidado para ser ${_article(role)} do $clubName no sistema de '
        'pontos do clube.',
    '',
    'Abra este endereço no celular e crie o seu acesso:',
    // Sozinho na linha e sem ponto final — é o que garante que o WhatsApp o
    // transforme em algo tocável.
    link,
    '',
    'Você vai informar o seu nome, o seu WhatsApp e escolher uma senha só sua. '
        'Escolha uma que você lembre e não conte a ninguém — é ela que garante '
        'que só você lança as presenças.',
    '',
    // Sem isto, quem recebe a mensagem imagina que precisa arranjar senha para
    // os 50 associados. Só duas pessoas lançam; o resto do clube só olha, e
    // olha sem senha nenhuma.
    'Só duas pessoas do clube entram com senha, porque são elas que lançam as '
        'presenças.',
    'Os outros associados não precisam de senha nem de cadastro: eles só abrem '
        'o endereço do ranking e veem os pontos.',
    '',
    // A pessoa descobriria isso sozinha ao não se achar no ranking, e leria
    // como defeito do sistema. Dito antes, e com o motivo junto, vira regra do
    // clube: quem lança os pontos não disputa os pontos.
    ...OfficerRankingNotice.paragraphs(role: role),
    '',
    // **A data, e não "vale por sete dias".** A mensagem é lida no WhatsApp
    // horas ou dias depois, longe de qualquer tela: um prazo relativo não diz a
    // partir de quando conta, e quem abre no dia seguinte não tem como saber.
    _deadline(expiresAt),
  ].join('\n');

  String _deadline(DateTime? expiresAt) => expiresAt == null
      ? 'Este convite não tem prazo para ser usado.'
      : 'Este convite vale até ${Fmt.date(expiresAt)}.';

  /// "o presidente" / "o secretário" — o artigo junto evita a concordância
  /// errada que sairia de concatenar o rótulo sozinho.
  String _article(ClubRole role) => switch (role) {
    ClubRole.president => 'o presidente',
    ClubRole.secretary => 'o secretário',
  };
}
