import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

/// Por que quem está no cargo não pontua no ano do mandato — dito em palavras
/// do clube, num lugar só.
///
/// **É conteúdo de negócio, não de tela.** O clube leria a mesma coisa impressa,
/// e a explicação precisa ser idêntica onde quer que apareça: no primeiro acesso
/// e na faixa do próprio ranking. Uma redação só, num arquivo só — do contrário
/// a próxima revisão de texto acerta um lugar e esquece o outro, e o clube lê
/// duas versões diferentes da mesma regra.
///
/// **Fora das mensagens do WhatsApp, de propósito.** Ali ela empurrava para
/// baixo o que aquelas mensagens existem para entregar — o endereço, a senha, o
/// prazo. Estes dois lugares alcançam quem já está dentro do sistema, que é
/// exatamente quem vai procurar o próprio nome no ranking e não achar.
///
/// A segunda frase existe porque a primeira, sozinha, se lê como desconfiança.
/// Quem recebe é justamente quem vai fazer o trabalho; dizer só "você não
/// pontua" começa a relação cobrando confiança sem dar motivo.
abstract final class OfficerRankingNotice {
  /// A explicação inteira, em parágrafos — cada item é uma linha na mensagem do
  /// WhatsApp e um parágrafo no diálogo do ranking.
  ///
  /// [role] nomeia o cargo quando ele já é conhecido (o convite de dirigente);
  /// sem ele, o texto diz apenas "no cargo" — é o caso do convite de fundação,
  /// em que quem aceita ainda vai escolher entre presidência e secretaria.
  ///
  /// A redação evita marcar gênero: "no cargo de presidente", "na presidência",
  /// "na secretaria" servem a homem e a mulher sem duplicar a mensagem.
  static List<String> paragraphs({ClubRole? role}) => [
    'Uma coisa importante: no ano leonístico em que você estiver ${_position(role)}, '
        'você não aparece no ranking e não soma pontos.',
    'Não é desconfiança. É que só quem está na presidência e na secretaria '
        'lança e corrige os pontos do clube, e sempre aparece alguém para '
        'comentar que quem mexe nos pontos leva vantagem. Ficando de fora do '
        'ranking, essa conversa não começa e o seu trabalho não fica em dúvida.',
    'Isso vale só enquanto durar o seu ano no cargo. Nos anos em que você não '
        'estiver na presidência nem na secretaria, você volta a pontuar e a '
        'aparecer no ranking como qualquer associado.',
  ];

  /// A mesma explicação em terceira pessoa, para o diálogo do ranking — ali
  /// quem lê já está no cargo, e "você foi convidado" não faria sentido.
  static List<String> paragraphsForCurrentOfficer(ClubRole role) => [
    'Neste ano leonístico você está ${_position(role)}, e por isso não aparece '
        'no ranking e não soma pontos.',
    ...paragraphs(role: role).skip(1),
  ];

  static String _position(ClubRole? role) => switch (role) {
    null => 'no cargo',
    ClubRole.president => 'no cargo de presidente',
    ClubRole.secretary => 'no cargo de secretário',
  };
}
