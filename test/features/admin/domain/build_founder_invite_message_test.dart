import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/admin/domain/usecases/build_founder_invite_message.dart';

/// A mensagem que o administrador cola no WhatsApp.
///
/// É conteúdo de negócio, não de tela: o clube leria a mesma coisa impressa.
/// Por isso tem teste próprio, sem widget e sem Supabase.
void main() {
  // A mensagem traz a data do prazo, e `Fmt` usa locale fixo `pt_BR` — que o
  // `intl` só conhece depois de carregado. Fora do aplicativo isso não acontece
  // sozinho: `main.dart` faz a mesma chamada na inicialização.
  setUpAll(() => initializeDateFormatting(Fmt.locale));

  const usecase = BuildFounderInviteMessage();
  const link = 'https://pontos.exemplo.app/criar-conta?convite=LIONS-ABC234';

  test('o link fica sozinho na linha e sem ponto final', () {
    // É o que garante que o WhatsApp o transforme em algo tocável. Pontuação
    // colada no fim entra no endereço e quebra o link.
    final linhas = usecase.call(link: link, expiresAt: DateTime(2026, 9)).split('\n');

    expect(linhas, contains(link));
  });

  test('não menciona cargo nenhum', () {
    // Quem aceita um convite de fundação **escolhe** se é presidente ou
    // secretário. Antecipar o cargo aqui pediria à pessoa um dado que ela
    // ainda não deu, e que o convite não carrega.
    final mensagem = usecase.call(link: link, expiresAt: DateTime(2026, 9)).toLowerCase();

    expect(mensagem, isNot(contains('presidente')));
    expect(mensagem, isNot(contains('secretári')));
  });

  test('avisa que são duas etapas', () {
    // Sem isto, quem termina de criar a conta acha que acabou — e o clube
    // nunca é cadastrado.
    expect(
      usecase.call(link: link, expiresAt: DateTime(2026, 9)),
      contains('duas etapas'),
    );
  });

  test('diz que só duas pessoas entram com senha', () {
    // Sem esta frase, quem recebe imagina que precisa arranjar senha para os
    // 50 associados — e é aí que um leigo desiste antes de começar.
    expect(
      usecase.call(link: link, expiresAt: DateTime(2026, 9)),
      contains('Só duas pessoas do clube entram com senha'),
    );
  });

  test('avisa que quem está no cargo fica fora do ranking, e por quê', () {
    // Sem o aviso, a pessoa procura o próprio nome no ranking, não acha, e lê
    // como defeito do sistema. Sem o motivo junto, lê como desconfiança.
    final mensagem = usecase.call(link: link, expiresAt: DateTime(2026, 9));

    expect(mensagem, contains('não aparece no ranking e não soma pontos'));
    expect(mensagem, contains('Não é desconfiança'));
    expect(mensagem, contains('volta a pontuar'));
  });

  group('o prazo', () {
    test('vai como data, e não como "30 dias"', () {
      // **A razão de a data estar aqui.** A mensagem é lida no WhatsApp
      // semanas depois, longe de qualquer tela: "vale por 30 dias" não diz a
      // partir de quando conta, e quem abre no dia 20 não tem como saber.
      final mensagem = usecase.call(link: link, expiresAt: DateTime(2026, 9));

      expect(mensagem, contains('01/09/2026'));
      expect(mensagem, isNot(contains('30 dias')));
    });

    test('sem prazo, diz que não há prazo', () {
      // `expires_at` é anulável. Omitir a linha deixaria a mensagem terminar
      // no ar; inventar uma data seria pior.
      final mensagem = usecase.call(link: link, expiresAt: null);

      expect(mensagem, contains('não tem prazo'));
      // Nenhuma data inventada. A busca é por `dd/MM/yyyy`, e não por barra
      // solta: o próprio link tem barras.
      expect(mensagem, isNot(matches(RegExp(r'\d{2}/\d{2}/\d{4}'))));
    });
  });
}
