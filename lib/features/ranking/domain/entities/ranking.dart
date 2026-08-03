import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';

part 'ranking.freezed.dart';

/// Por que o ranking não tem posições a exibir.
///
/// Mora no domínio, e não na tela, porque a diferença entre "este ano não teve
/// participação" e "não há associado concorrendo" é do clube, não da interface.
enum RankingBlank {
  /// Há posições: a tela mostra a lista.
  none,

  /// O ano escolhido não teve participação lançada. É o caso descrito nos
  /// requisitos em "Quando dá errado": a tela avisa e oferece os anos que
  /// existem, em vez de listar todo mundo com zero.
  yearWithoutActivity,

  /// Ninguém concorre neste ano — clube recém-cadastrado, em que só existem o
  /// presidente e o secretário, que ficam fora do ranking.
  noMembers,
}

/// Uma linha do ranking, com a posição já decidida.
@freezed
abstract class RankingEntry with _$RankingEntry {
  const factory RankingEntry({
    required String memberId,
    required String fullName,
    required int points,
    required int participations,

    /// Posição exibida. **Não é o índice da linha**: empatados compartilham a
    /// mesma posição e a seguinte pula (1º, 1º, 3º).
    required int position,
  }) = _RankingEntry;

  const RankingEntry._();

  /// Primeiro colocado. É o único lugar do ranking em que o amarelo aparece.
  bool get isFirstPlace => position == 1;

  /// Pódio: as três primeiras posições recebem o número em corpo maior.
  bool get isPodium => position <= 3;
}

/// Ranking de um clube num ano leonístico.
///
/// **Toda a decisão sobre ordem e posição mora aqui**, não no widget nem na
/// consulta. O banco calcula o mesmo com `rank()` — guardião e expressão da
/// mesma regra, deliberadamente duplicados.
@freezed
abstract class Ranking with _$Ranking {
  const factory Ranking({
    required LionsYear year,
    required List<RankingEntry> entries,
    required YearStatus status,

    /// Houve alguma participação lançada neste ano leonístico.
    ///
    /// **Não é o mesmo que [entries] vazio**, e confundir as duas coisas foi o
    /// defeito que este campo corrige. Um clube com quarenta associados num
    /// ano em que nada foi lançado tem quarenta linhas zeradas: [entries] está
    /// cheio, e mesmo assim não há ranking nenhum para mostrar — há um aviso a
    /// dar. Quem decide isso é o domínio, não a tela.
    required bool hasActivity,
  }) = _Ranking;

  /// Monta o ranking a partir das pontuações apuradas.
  ///
  /// Regras aplicadas, todas verificáveis sem widget e sem banco:
  ///
  /// - **ordem**: mais pontos primeiro; empate desempata por mais
  ///   participações; persistindo o empate, ordem alfabética — este último
  ///   critério não é estético, é o que torna a listagem idêntica entre
  ///   carregamentos;
  /// - **posição compartilhada**: quem empata em pontos *e* participações
  ///   divide a posição, e a seguinte pula (1º, 1º, 3º);
  /// - **ninguém é cortado**: todas as posições, do 1º ao último, inclusive
  ///   quem tem zero.
  ///
  /// O nome desempata a *exibição*, não a *posição* — dois associados com os
  /// mesmos pontos e participações aparecem ambos como 2º.
  factory Ranking.from({
    required LionsYear year,
    required List<MemberScore> scores,
    required YearStatus status,
    required bool hasActivity,
  }) {
    final sorted = [...scores]..sort(_byPointsThenParticipationsThenName);

    final entries = <RankingEntry>[];
    var position = 0;
    for (var i = 0; i < sorted.length; i++) {
      final score = sorted[i];
      final tiedWithPrevious =
          i > 0 && sorted[i - 1].points == score.points && sorted[i - 1].participations == score.participations;
      // A posição pula o tanto de empatados que já passaram: 1º, 1º, 3º.
      if (!tiedWithPrevious) position = i + 1;
      entries.add(
        RankingEntry(
          memberId: score.memberId,
          fullName: score.fullName,
          points: score.points,
          participations: score.participations,
          position: position,
        ),
      );
    }

    return Ranking(
      year: year,
      entries: entries,
      status: status,
      hasActivity: hasActivity,
    );
  }

  const Ranking._();

  static int _byPointsThenParticipationsThenName(MemberScore a, MemberScore b) {
    final byPoints = b.points.compareTo(a.points);
    if (byPoints != 0) return byPoints;
    final byParticipations = b.participations.compareTo(a.participations);
    if (byParticipations != 0) return byParticipations;
    return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
  }

  /// Nenhum associado concorrendo — clube sem cadastro ainda.
  bool get isEmpty => entries.isEmpty;

  /// Por que não há lista a mostrar — e, portanto, qual aviso a tela dá.
  ///
  /// **A tela não deduz isso.** Antes, o widget perguntava só `isEmpty` e
  /// anunciava "Nenhuma participação neste ano", que era falso justamente no
  /// único caso em que aparecia. São dois motivos diferentes, com saídas
  /// diferentes, e distingui-los é decisão de negócio: continuaria valendo no
  /// papel ou numa planilha.
  ///
  /// A precedência é deliberada: **sem associado concorrendo vem primeiro**.
  /// Num clube recém-cadastrado as duas condições valem juntas, e mandar essa
  /// pessoa "procurar um ano com participação" seria mandá-la a lugar nenhum — o
  /// que falta ali é cadastrar associado.
  RankingBlank get blank {
    if (entries.isEmpty) return RankingBlank.noMembers;
    if (!hasActivity) return RankingBlank.yearWithoutActivity;
    return RankingBlank.none;
  }

  /// Quem está na primeira posição. É lista porque o empate no topo é
  /// possível: dois associados podem terminar o ano como 1º.
  List<RankingEntry> get leaders => entries.where((entry) => entry.isFirstPlace).toList();

  /// Associado mais atuante — quem termina o ano com mais pontos. `null`
  /// quando ninguém pontuou ou quando há empate na liderança, caso em que a
  /// tela mostra [leaders].
  RankingEntry? get topMember {
    final first = leaders;
    if (first.length != 1) return null;
    return first.single.points > 0 ? first.single : null;
  }

  /// `true` se o associado aparece neste ranking.
  ///
  /// É a regra do extrato público: quem não está aqui — dirigente do ano, quem
  /// saiu do clube — não tem extrato aberto pelo link.
  bool includes(String memberId) => entries.any((entry) => entry.memberId == memberId);

  /// `true` quando o associado **não** disputa este ranking.
  ///
  /// Existe para a tela não ter de negar `includes` por conta própria: quem
  /// está logado é sempre presidente ou secretário, e a ausência dele na lista
  /// é a regra do ano do mandato se aplicando — não um dado faltando. A tela
  /// pergunta e mostra a faixa; não deduz nada.
  bool excludes(String memberId) => !includes(memberId);

  /// Os associados das [count] primeiras **posições**, para a mensagem
  /// compartilhada no WhatsApp. A tela mostra todos; a mensagem, não.
  ///
  /// **O corte é por posição, não por quantidade de nomes.** Como empatados
  /// compartilham posição, três associados na 5ª posição entram todos numa
  /// lista de cinco posições — que sai com sete nomes. Cortar por quantidade
  /// deixaria de fora alguém empatado com quem entrou, o que o clube leria
  /// como erro de apuração.
  List<RankingEntry> topPositions(int count) => entries.where((entry) => entry.position <= count).toList();
}
