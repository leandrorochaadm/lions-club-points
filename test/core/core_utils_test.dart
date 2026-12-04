import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/utils/file_download.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/core/utils/pwa_install.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _Source with RemoteDataSource {}

void main() {
  // O `main.dart` faz isto na abertura; o teste precisa fazer o mesmo antes de
  // formatar qualquer data em pt-BR.
  setUpAll(() => initializeDateFormatting(Fmt.locale));

  group('endereços', () {
    test('o link público leva slug e ano', () {
      expect(
        Routes.toPublicRanking('modelo-7k2m', '2026-2027'),
        '/c/modelo-7k2m/2026-2027',
      );
      expect(
        Routes.toPublicPointsTable('modelo-7k2m', '2026-2027'),
        '/c/modelo-7k2m/2026-2027/pontos',
      );
      expect(
        Routes.toPublicStatement('modelo-7k2m', '2026-2027', 'm1'),
        '/c/modelo-7k2m/2026-2027/associado/m1',
      );
    });

    test('o link divulgável é curto e não leva o ano', () {
      // É o endereço que vai para o grupo do WhatsApp e **nunca muda**.
      expect(
        Routes.shareLink('lions-pontos.pages.dev', 'modelo-7k2m'),
        'lions-pontos.pages.dev/c/modelo-7k2m',
      );
    });

    test('o trecho logado não carrega slug', () {
      // O clube é resolvido pelo vínculo do usuário: ninguém troca o slug na
      // barra de endereço para alcançar outro clube.
      expect(Routes.toMemberStatement('m1'), '/clube/associados/m1');
      expect(Routes.toEditActivity('a1'), '/clube/participacoes/a1/editar');
      expect(Routes.club, isNot(contains(':slug')));
      expect(Routes.members, startsWith('/clube/'));
    });

    test('as rotas internas são em português', () {
      for (final route in [
        Routes.members,
        Routes.activities,
        Routes.activityTypes,
        Routes.accesses,
        Routes.closeYear,
      ]) {
        expect(route, startsWith('/clube/'));
      }
      expect(Routes.registerClub, '/cadastrar-clube');
    });
  });

  group('formatação', () {
    test('data e hora em pt-BR', () {
      expect(Fmt.date(DateTime(2026, 8, 5)), '05/08/2026');
      expect(Fmt.dayMonth(DateTime(2026, 8, 5)), '05/08');
      expect(Fmt.dateTime(DateTime(2026, 7, 28, 21, 14)), '28/07 às 21h14');
    });

    // REQ-058: the poll deadline time is shown as 18h00
    test('should format the time as 18h00', () {
      expect(Fmt.time(DateTime(2026, 12, 19, 18)), '18h00');
      expect(Fmt.time(DateTime(2026, 12, 21, 9, 5)), '09h05');
    });

    test('posição no ranking', () {
      expect(Fmt.ordinal(1), '1º');
      expect(Fmt.ordinal(48), '48º');
    });

    test('CNPJ e telefone recebem máscara', () {
      expect(Fmt.cnpj('12345678000195'), '12.345.678/0001-95');
      expect(Fmt.phone('69999990001'), '(69) 99999-0001');
      expect(Fmt.phone('6933330001'), '(69) 3333-0001');
    });

    test('valor fora do formato esperado volta como veio', () {
      expect(Fmt.cnpj('123'), '123');
      expect(Fmt.phone('123'), '123');
    });

    test('só dígitos, para comparar sem depender da máscara', () {
      expect(Fmt.digits('12.345.678/0001-95'), '12345678000195');
    });
  });

  group('textos da interface', () {
    test('pluraliza participações', () {
      expect(S.participations(1), '1 participação');
      expect(S.participations(12), '12 participações');
    });

    test('pluraliza pontos, participações, associados e clubes', () {
      expect(S.pointsLabel(1), '1 ponto');
      expect(S.pointsLabel(120), '120 pontos');
      expect(S.membersCount(5), '5 associados');
      expect(S.clubsCount(3), '3 clubes');
      expect(S.participantsCount(1), '1 participante');
      expect(S.participantsCount(38), '38 participantes');
      expect(S.namesRecognized(4), '4 nomes reconhecidos');
    });

    test('a contagem do ano omite o substantivo, e isso é deliberado', () {
      // '33 participações' ao lado do ano seria lido como a contagem de
      // presenças, que é outro número — o termo serve aos dois sentidos, e neste
      // ponto os dois cabem. Omitir resolve sem inventar palavra nova.
      expect(S.activitiesCount(1), '1 no ano');
      expect(S.activitiesCount(33), '33 no ano');
    });

    test('o contador de participantes marcados diz o total', () {
      expect(S.participantsCounter(38, 50), '38 de 50 marcados');
    });

    test('o aviso de cancelamento diz quem perde e quanto', () {
      expect(
        S.cancelActivityImpact(22, 20),
        '22 associados vão perder 20 pontos cada.',
      );
      expect(
        S.cancelActivityImpact(1, 10),
        '1 associado vai perder 10 pontos cada.',
      );
    });

    test('o aviso de concessão de acesso cita o associado', () {
      final warning = S.grantAccessWarning('Carlos Souza');
      expect(warning, contains('Carlos Souza'));
      expect(warning, contains('sai do ranking'));
      expect(warning, contains('continuam sendo registradas'));
    });

    test('nenhum texto usa emoji', () {
      // Emoji varia de aparência por sistema, não acompanha a cor do tema e
      // denuncia protótipo. A interface usa `Icons.*`.
      final textos = [
        S.appName,
        S.rankingTitle,
        S.saveActivity,
        S.activitySaved,
        S.closeYearWarning,
        S.errorHint,
        S.installHint,
      ];
      final emoji = RegExp(
        r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
        unicode: true,
      );
      for (final texto in textos) {
        expect(emoji.hasMatch(texto), isFalse, reason: texto);
      }
    });

    test('nenhum texto usa palavra proibida do glossário', () {
      final proibidas = [
        'sócio',
        'bônus',
        'campeão',
        'temporada',
        'regulamento',
      ];
      final textos = [
        S.membersTitle,
        S.activityTypesTitle,
        S.activitiesTitle,
        S.topMemberTitle,
        S.pointsTable,
        S.yearSelectorLabel,
      ];
      for (final texto in textos) {
        for (final palavra in proibidas) {
          expect(texto.toLowerCase(), isNot(contains(palavra)), reason: texto);
        }
      }
    });
  });

  group('fronteira do datasource', () {
    test('o valor passa quando não há erro', () async {
      expect(await _Source().run(() async => 7), 7);
    });

    test('o erro do SDK sai tipado', () async {
      expect(
        () => _Source().run<void>(
          () async => throw const sb.PostgrestException(
            message: 'no rows',
            code: 'PGRST116',
          ),
        ),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('exceção já tipada atravessa sem ser reclassificada', () async {
      expect(
        () => _Source().run<void>(() async => throw const YearClosedException()),
        throwsA(isA<YearClosedException>()),
      );
    });
  });

  group('fora da web', () {
    test('o download não faz nada, e não quebra', () {
      expect(
        () => downloadTextFile(fileName: 'x.csv', content: 'a;b'),
        returnsNormally,
      );
    });

    test('não há convite de instalação', () {
      const install = PwaInstall();
      expect(install.isAvailable, isFalse);
      expect(install.wasDismissed, isTrue);
    });
  });
}
