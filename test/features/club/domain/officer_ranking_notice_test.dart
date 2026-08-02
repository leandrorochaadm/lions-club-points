import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/officer_ranking_notice.dart';

/// A explicação de por que o dirigente não pontua no ano do mandato.
///
/// É conteúdo de negócio — o clube leria a mesma coisa impressa — e o mesmo em
/// quatro lugares: os três convites e a faixa do ranking. Por isso tem teste
/// próprio, sem widget e sem Supabase.
void main() {
  test('nomeia o cargo quando ele já é conhecido', () {
    expect(
      OfficerRankingNotice.paragraphs(role: ClubRole.president).first,
      contains('no cargo de presidente'),
    );
    expect(
      OfficerRankingNotice.paragraphs(role: ClubRole.secretary).first,
      contains('no cargo de secretário'),
    );
  });

  test('sem cargo, diz apenas "no cargo"', () {
    // É o convite de fundação: quem aceita ainda vai escolher entre
    // presidência e secretaria. Antecipar o cargo pediria um dado que o
    // convite não carrega.
    final texto = OfficerRankingNotice.paragraphs().join('\n');

    expect(texto, contains('estiver no cargo,'));
    expect(texto, isNot(contains('cargo de presidente')));
    expect(texto, isNot(contains('cargo de secretário')));
  });

  test('diz o motivo, e não só a regra', () {
    // Sem isto a mensagem se lê como desconfiança — logo com quem vai fazer o
    // trabalho.
    final texto = OfficerRankingNotice.paragraphs().join('\n');

    expect(texto, contains('Não é desconfiança'));
    expect(texto, contains('leva vantagem'));
  });

  test('promete a volta ao ranking nos anos fora do cargo', () {
    // É a parte que evita a leitura de que a pessoa foi punida por aceitar.
    expect(
      OfficerRankingNotice.paragraphs().last,
      contains('volta a pontuar'),
    );
  });

  test('a versão da faixa fala com quem já está no cargo', () {
    // No ranking não cabe "você foi convidado": a pessoa já entrou, já está
    // trabalhando, e só quer saber por que não se acha na lista.
    final texto = OfficerRankingNotice.paragraphsForCurrentOfficer(ClubRole.secretary);

    expect(texto.first, startsWith('Neste ano leonístico você está'));
    expect(texto.first, contains('no cargo de secretário'));
    // O porquê e a promessa são os mesmos, palavra por palavra.
    expect(texto.skip(1), OfficerRankingNotice.paragraphs(role: ClubRole.secretary).skip(1));
  });
}
