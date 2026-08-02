import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/presentation/pages/admin_page.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';

import '../../../helpers/pump_app.dart';
import '../admin_fakes.dart';

/// Emitir um convite de fundação.
///
/// É o que o administrador faz com frequência, e o fluxo termina **fora do
/// aplicativo**: o sistema não envia nada, quem manda a mensagem é ele, pelo
/// WhatsApp. Por isso o teste central aqui é o do texto que vai para a área de
/// transferência.

Duration? _semRepetir(int count, Object error) => null;

ProviderContainer _container(FakeAdminRepository repo) => ProviderContainer(
  retry: _semRepetir,
  overrides: [adminRepositoryProvider.overrideWithValue(repo)],
);

void main() {
  setUpAll(() => initializeDateFormatting(Fmt.locale));

  /// Intercepta a área de transferência e devolve o que foi copiado.
  String? Function() interceptaClipboard(WidgetTester tester) {
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiado = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    return () => copiado;
  }

  Future<void> abrirEEmitir(WidgetTester tester, String anotacao) async {
    await tester.tap(find.byKey(AdminKeys.issueInviteButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AdminKeys.inviteNoteField), anotacao);
    await tester.tap(find.byKey(AdminKeys.inviteConfirmButton));
    await tester.pumpAndSettle();
  }

  testWidgets('emitir pede a anotação e a envia ao repositório', (tester) async {
    final repo = FakeAdminRepository(clubs: [clubeModelo]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();
    interceptaClipboard(tester);

    await abrirEEmitir(tester, 'Lions Ji-Paraná — falei com o Carlos');

    expect(repo.issuedNote, 'Lions Ji-Paraná — falei com o Carlos');
  });

  testWidgets('anotação vazia não emite nada', (tester) async {
    // Validação de forma, e por isso mora na tela. Sem anotação, trinta
    // convites viram trinta códigos anônimos e ninguém sabe qual foi para quem.
    final repo = FakeAdminRepository(clubs: [clubeModelo]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.issueInviteButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AdminKeys.inviteConfirmButton));
    await tester.pumpAndSettle();

    expect(find.text(S.founderNoteRequired), findsOneWidget);
    expect(repo.issuedNote, isNull);
  });

  testWidgets('o convite emitido sai copiado, com o link e a data do prazo', (
    tester,
  ) async {
    final repo = FakeAdminRepository(clubs: [clubeModelo]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();
    final copiado = interceptaClipboard(tester);

    await abrirEEmitir(tester, 'Lions Cacoal');

    // O link, com o código que o banco devolveu.
    expect(copiado(), contains('/criar-conta?convite=LIONS-NOVO02'));
    // **A data, e não "30 dias"**: a mensagem é lida no WhatsApp semanas
    // depois, e um prazo relativo não diz a partir de quando conta.
    expect(copiado(), contains('01/09/2026'));
    expect(copiado(), isNot(contains('30 dias')));
    // E a confirmação diz o que fazer em seguida — o app não abre o WhatsApp.
    expect(find.text(S.founderInviteCopied), findsOneWidget);
  });

  testWidgets('a data copiada é a que o banco carimbou, não o relógio da tela', (
    tester,
  ) async {
    // Recalcular o prazo aqui produziria uma data que diverge da real assim que
    // os dois relógios discordarem — e o convite venceria antes do que a
    // mensagem prometeu.
    final repo = FakeAdminRepository(clubs: [clubeModelo])
      ..onIssueFounderInvite = () => Result<AdminInvite>.success(
        AdminInvite(code: 'LIONS-OUTRO1', expiresAt: DateTime(2027, 3, 15)),
      );
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();
    final copiado = interceptaClipboard(tester);

    await abrirEEmitir(tester, 'Lions Vilhena');

    expect(copiado(), contains('15/03/2027'));
  });

  testWidgets('falha ao emitir aparece na faixa, e nada é copiado', (tester) async {
    final repo = FakeAdminRepository(clubs: [clubeModelo])
      ..onIssueFounderInvite = () => const Result<AdminInvite>.failure(NetworkFailure());
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();
    final copiado = interceptaClipboard(tester);

    await abrirEEmitir(tester, 'Lions Rolim de Moura');

    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(copiado(), isNull);
  });

  testWidgets('navegador que recusa a cópia não faz o convite sumir', (tester) async {
    // **É o defeito que este bloco existe para travar.** O convite já está no
    // banco quando a cópia é tentada; a `PlatformException` escapava e levava
    // junto o `ref.invalidate` e a mensagem. O administrador via a tela igual
    // ao que estava antes e emitia de novo — e o código do primeiro convite,
    // que não aparece em lugar nenhum, ficava perdido para sempre.
    final repo = FakeAdminRepository(clubs: [clubeModelo]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'copy_fail');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final antes = repo.listInvitesCalls;

    await abrirEEmitir(tester, 'Lions Guajará-Mirim');

    // O código continua alcançável, e selecionável.
    final texto = tester.widget<SelectableText>(find.byKey(CopyKeys.manualText));
    expect(texto.data, contains('LIONS-NOVO02'));
    // E a lista foi recarregada apesar da recusa — é o que a ordem conserta.
    expect(repo.listInvitesCalls, greaterThan(antes));
  });

  testWidgets('desistir do diálogo não emite', (tester) async {
    final repo = FakeAdminRepository(clubs: [clubeModelo]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.issueInviteButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.cancel));
    await tester.pumpAndSettle();

    expect(repo.issuedNote, isNull);
  });
}
