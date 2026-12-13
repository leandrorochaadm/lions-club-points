import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/usecases/accept_invite.dart';
import 'package:lions_club_points/features/club/presentation/pages/invite_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton, AppButtonVariant, ShakeOnError;

import '../../../helpers/pump_app.dart';

/// A tela do convite é o único lugar do sistema em que uma conta nasce, e o
/// único do trecho logado que abre sem sessão.
///
/// **Os cinco estados de `InviteStatus` são cinco casos aqui.** Achatá-los em
/// "válido" e "inválido" é exatamente o defeito que a entidade existe para
/// impedir: cada um tem uma saída diferente, e mandar quem abriu o próprio link
/// duas vezes procurar o administrador da plataforma é o erro mais provável.

const _code = 'LIONS-7K2MPX';

/// Rascunho que chegou ao caso de uso, para os casos que afirmam o que foi
/// enviado — e o que **não** foi.
class _SpyAccept {
  InviteSignUp? recebido;
  int chamadas = 0;
  Completer<Result<AcceptedInvite>>? pendente;
  Failure? falha;

  Future<Result<AcceptedInvite>> call(InviteSignUp draft) {
    chamadas++;
    recebido = draft;
    if (pendente != null) return pendente!.future;
    final falha = this.falha;
    if (falha != null) {
      return Future.value(Result<AcceptedInvite>.failure(falha));
    }
    return Future.value(
      Result<AcceptedInvite>.success(
        AcceptedInvite(needsClub: draft.kind == InviteKind.founder),
      ),
    );
  }
}

/// Repositório que só responde à prévia — o resto passa pelo caso de uso
/// sobrescrito.
class _PreviewRepository implements ClubRepository {
  _PreviewRepository(this.preview);

  final Result<InvitePreview> preview;

  @override
  Future<Result<InvitePreview>> invitePreview(String code) async => preview;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container({
  InviteStatus status = InviteStatus.valid,
  InviteKind kind = InviteKind.partner,
  ClubRole? role = ClubRole.secretary,
  String? clubName = 'Lions Clube de Ji-Paraná',
  String? clubId = 'c1',
  _SpyAccept? aceite,
  Failure? falhaDaPrevia,
}) => ProviderContainer(
  // O Riverpod 3 reagenda sozinho um provider que falhou. Sem desligar a
  // repetição, o teste termina com um temporizador pendente e o
  // `pumpAndSettle` nunca assenta.
  retry: (count, error) => null,
  overrides: [
    clubRepositoryProvider.overrideWithValue(
      _PreviewRepository(
        falhaDaPrevia != null
            ? Result<InvitePreview>.failure(falhaDaPrevia)
            : Result<InvitePreview>.success(
                InvitePreview(
                  status: status,
                  kind: kind,
                  role: role,
                  clubName: clubName,
                  clubId: clubId,
                ),
              ),
      ),
    ),
    if (aceite != null) acceptInviteProvider.overrideWithValue(_FakeUseCase(aceite)),
  ],
);

/// Casa a assinatura de `AcceptInvite` sem depender do repositório real.
class _FakeUseCase implements AcceptInvite {
  const _FakeUseCase(this._spy);

  final _SpyAccept _spy;

  @override
  Future<Result<AcceptedInvite>> call(InviteSignUp draft) => _spy(draft);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

Future<void> _pump(
  WidgetTester tester,
  ProviderContainer container, {
  String? code = _code,
  List<String> destinations = const [
    Routes.registerClub,
    Routes.club,
    Routes.home,
  ],
}) async {
  await pumpAppWithRouter(
    tester,
    InvitePage(code: code),
    container: container,
    destinations: destinations,
    size: const Size(360, 2400),
  );
  await tester.pumpAndSettle();
}

Future<void> _preencher(
  WidgetTester tester, {
  String nome = 'Carlos Souza',
  String telefone = '69999990002',
  String senha = 'reuniao2026',
  String? confirmacao,
}) async {
  Future<void> escrever(Key campo, String valor) async {
    await tester.ensureVisible(find.byKey(campo));
    await tester.enterText(find.byKey(campo), valor);
  }

  await escrever(InviteKeys.nameField, nome);
  await escrever(InviteKeys.phoneField, telefone);
  await escrever(InviteKeys.passwordField, senha);
  await escrever(InviteKeys.confirmationField, confirmacao ?? senha);
  await tester.pumpAndSettle();
}

Future<void> _enviar(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(SubmitBarKeys.submit));
  await tester.tap(find.byKey(SubmitBarKeys.submit));
  await tester.pumpAndSettle();
}

/// Counts only the error vibrations, leaving out the one of the button tap.
int Function() _recordErrorVibrations(WidgetTester tester) {
  var vibrations = 0;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate' && call.arguments == 'HapticFeedbackType.heavyImpact') vibrations++;
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return () => vibrations;
}

void main() {
  group('os cinco estados do convite', () {
    testWidgets('válido monta o formulário e mostra o clube', (tester) async {
      // O nome do clube é como a pessoa confirma que abriu o link certo, antes
      // de digitar qualquer coisa.
      await _pump(tester, _container());

      expect(find.byKey(InviteKeys.nameField), findsOneWidget);
      expect(find.textContaining('Lions Clube de Ji-Paraná'), findsOneWidget);
    });

    testWidgets('já usado atende o dono e quem recebeu link encaminhado', (
      tester,
    ) async {
      // **Não é "inválido".** Aquela mensagem mandaria a pessoa procurar o
      // administrador da plataforma por um problema que não existe: o acesso
      // pode ser dela mesma, criado dias atrás.
      //
      // **E não é só dela.** Este mesmo estado recebe quem ganhou o link
      // encaminhado por um dirigente distraído — que não tem conta nenhuma
      // para entrar. O caso aconteceu: um presidente reenviou o próprio
      // convite ao secretário. A tela tem de responder aos dois.
      await _pump(tester, _container(status: InviteStatus.claimed));

      expect(find.text(S.inviteAlreadyUsed), findsOneWidget);
      expect(find.text(S.inviteInvalid), findsNothing);
      expect(find.byKey(InviteKeys.nameField), findsNothing);
      // A saída continua existindo — tirá-la deixaria o dono deslogado sem
      // caminho nenhum. `Routes.home` não é verificado por navegação aqui
      // porque é a própria rota em que o roteador do teste monta esta tela.
      expect(find.text(S.goToSignIn), findsOneWidget);
      // Mas **secundária**: em destaque, ela era lida como a instrução da
      // tela, e quem não tem conta a seguia até um login impossível.
      expect(
        tester.widget(find.byKey(InviteKeys.wayOutButton)),
        isA<AppButton>().having((button) => button.variant, 'variant', AppButtonVariant.text),
      );
    });

    testWidgets('já usado por mim, sem clube, retoma no cadastro', (
      tester,
    ) async {
      // É a retomada de quem fechou a aba no meio: a conta existe, o convite é
      // dela, e falta só o clube.
      await _pump(
        tester,
        _container(
          status: InviteStatus.claimedByMe,
          kind: InviteKind.founder,
          role: null,
          clubId: null,
        ),
      );

      expect(find.text(S.inviteAlreadyYours), findsOneWidget);
      // **Aqui a saída continua em destaque**, e não pode ser rebaixada junto
      // com a de `claimed`: quem chega neste estado é sempre o dono do acesso,
      // logado, e "Continuar" é a única coisa que ele veio fazer. O par com o
      // `variant` do caso anterior é o que impede que um dos dois
      // arraste o outro numa próxima mudança.
      expect(
        tester.widget(find.byKey(InviteKeys.wayOutButton)),
        isA<AppButton>().having((button) => button.variant, 'variant', AppButtonVariant.primary),
      );

      await tester.tap(find.byKey(InviteKeys.wayOutButton));
      await tester.pumpAndSettle();
      expect(find.text('destino: ${Routes.registerClub}'), findsOneWidget);
    });

    testWidgets('já usado por mim, com clube, vai para o ranking', (
      tester,
    ) async {
      // Quem já tem vínculo nunca deve reaterrissar no cadastro do clube.
      await _pump(
        tester,
        _container(status: InviteStatus.claimedByMe, kind: InviteKind.founder),
      );

      await tester.tap(find.byKey(InviteKeys.wayOutButton));
      await tester.pumpAndSettle();
      expect(find.text('destino: ${Routes.club}'), findsOneWidget);
    });

    testWidgets('vencido é distinto de inválido', (tester) async {
      // A saída é outra: aqui se pede um novo, não se confere o link.
      await _pump(tester, _container(status: InviteStatus.expired));

      expect(find.text(S.inviteExpired), findsOneWidget);
      expect(find.text(S.inviteInvalid), findsNothing);
      expect(find.byKey(InviteKeys.nameField), findsNothing);
    });

    testWidgets('desconhecido mostra o caminho de pedir outro', (tester) async {
      await _pump(tester, _container(status: InviteStatus.unknown));

      expect(find.text(S.inviteInvalid), findsOneWidget);
      expect(find.text(S.inviteNoCode), findsOneWidget);
      expect(find.byKey(InviteKeys.nameField), findsNothing);
    });

    for (final status in [
      InviteStatus.claimed,
      InviteStatus.claimedByMe,
      InviteStatus.expired,
      InviteStatus.unknown,
    ]) {
      testWidgets('$status não oferece envio', (tester) async {
        // Impede que a pessoa preencha tudo para só então descobrir que não
        // podia. Um caso por estado: um laço dentro de um `testWidgets` só
        // deixa o primeiro estado protegido de fato.
        await _pump(tester, _container(status: status));

        expect(find.byKey(SubmitBarKeys.submit), findsNothing);
        expect(find.byKey(InviteKeys.nameField), findsNothing);
      });
    }

    testWidgets('endereço sem código não chama o banco nem monta formulário', (
      tester,
    ) async {
      await _pump(tester, _container(), code: null);

      expect(find.text(S.inviteInvalid), findsOneWidget);
      expect(find.byKey(InviteKeys.nameField), findsNothing);
    });

    testWidgets('falha de rede na prévia oferece tentar de novo', (
      tester,
    ) async {
      // Aqui `AsyncView` pode substituir a tela: formulário nenhum chegou a
      // ser mostrado, e não há o que perder.
      await _pump(tester, _container(falhaDaPrevia: const NetworkFailure()));

      expect(find.text(S.tryAgain), findsOneWidget);
    });
  });

  group('o cargo', () {
    testWidgets('convite de parceiro não pergunta o cargo', (tester) async {
      // Ele vem do convite; perguntar deixaria a pessoa escolher algo que o
      // banco vai ignorar.
      await _pump(tester, _container());

      expect(find.byKey(InviteKeys.presidentOption), findsNothing);
      expect(find.byKey(InviteKeys.secretaryOption), findsNothing);
    });

    testWidgets('convite de fundador pergunta, com presidente marcado', (
      tester,
    ) async {
      // Um seletor sem nada marcado faria a pessoa enviar e receber "preencha
      // este campo" por algo que ela nem viu que era pergunta.
      final aceite = _SpyAccept();
      await _pump(
        tester,
        _container(
          kind: InviteKind.founder,
          role: null,
          clubId: null,
          clubName: null,
          aceite: aceite,
        ),
      );

      expect(find.byKey(InviteKeys.presidentOption), findsOneWidget);
      expect(find.byKey(InviteKeys.secretaryOption), findsOneWidget);

      await _preencher(tester);
      await _enviar(tester);

      expect(aceite.recebido!.role, ClubRole.president);
    });

    testWidgets('o fundador pode escolher secretário', (tester) async {
      // Em clube pequeno é comum que quem opere o sistema seja o secretário, e
      // obrigá-lo a se cadastrar como presidente seria pedir um dado falso.
      final aceite = _SpyAccept();
      await _pump(
        tester,
        _container(
          kind: InviteKind.founder,
          role: null,
          clubId: null,
          clubName: null,
          aceite: aceite,
        ),
      );

      await tester.ensureVisible(find.byKey(InviteKeys.secretaryOption));
      await tester.tap(find.byKey(InviteKeys.secretaryOption));
      await tester.pumpAndSettle();

      await _preencher(tester);
      await _enviar(tester);

      expect(aceite.recebido!.role, ClubRole.secretary);
    });
  });

  group('as duas senhas', () {
    testWidgets('cada campo de senha tem o próprio olho', (tester) async {
      await _pump(tester, _container());

      List<TextField> campos() =>
          tester.widgetList<TextField>(find.byType(TextField)).where((campo) => campo.obscureText).toList();

      expect(campos(), hasLength(2));

      await tester.ensureVisible(find.byKey(InviteKeys.togglePassword));
      await tester.tap(find.byKey(InviteKeys.togglePassword));
      await tester.pumpAndSettle();

      expect(campos(), hasLength(1));

      await tester.ensureVisible(find.byKey(InviteKeys.toggleConfirmation));
      await tester.tap(find.byKey(InviteKeys.toggleConfirmation));
      await tester.pumpAndSettle();

      expect(campos(), isEmpty);
    });

    testWidgets('confirmação diferente não envia, e aponta o campo', (
      tester,
    ) async {
      final aceite = _SpyAccept();
      await _pump(tester, _container(aceite: aceite));

      await _preencher(tester, confirmacao: 'reuniao2025');
      await _enviar(tester);

      expect(find.text('As duas senhas não são iguais.'), findsOneWidget);
      expect(aceite.chamadas, 0);
    });

    testWidgets('senha que é o próprio número não envia', (tester) async {
      final aceite = _SpyAccept();
      await _pump(tester, _container(aceite: aceite));

      await _preencher(tester, senha: '69999990002');
      await _enviar(tester);

      expect(
        find.text('Escolha uma senha diferente do seu WhatsApp.'),
        findsOneWidget,
      );
      expect(aceite.chamadas, 0);
    });
  });

  group('o envio', () {
    testWidgets('a máscara formata o número, e só os dígitos são enviados', (
      tester,
    ) async {
      final aceite = _SpyAccept();
      await _pump(tester, _container(aceite: aceite));

      await _preencher(tester);
      expect(find.text('(69) 99999-0002'), findsOneWidget);

      await _enviar(tester);
      expect(aceite.recebido!.login, '69999990002');
    });

    testWidgets('convite de parceiro aceito vai para o ranking', (
      tester,
    ) async {
      await _pump(tester, _container(aceite: _SpyAccept()));

      await _preencher(tester);
      await _enviar(tester);

      expect(find.text('destino: ${Routes.club}'), findsOneWidget);
    });

    testWidgets('convite de fundador aceito vai para o cadastro do clube', (
      tester,
    ) async {
      await _pump(
        tester,
        _container(
          kind: InviteKind.founder,
          role: null,
          clubId: null,
          clubName: null,
          aceite: _SpyAccept(),
        ),
      );

      await _preencher(tester);
      await _enviar(tester);

      expect(find.text('destino: ${Routes.registerClub}'), findsOneWidget);
    });

    testWidgets('falha no envio mantém o que foi digitado', (tester) async {
      // O formulário permanece intacto do começo ao fim: a mensagem sai na
      // faixa do `SubmitBar`, e a pessoa corrige o que precisa em vez de
      // digitar tudo de novo.
      final aceite = _SpyAccept()..falha = const NetworkFailure();
      await _pump(tester, _container(aceite: aceite));

      await _preencher(tester);
      await _enviar(tester);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.byKey(InviteKeys.nameField), findsOneWidget);
      expect(find.text('Carlos Souza'), findsOneWidget);
      expect(find.text('(69) 99999-0002'), findsOneWidget);
    });

    testWidgets('nome já usado no clube aponta o campo do nome', (
      tester,
    ) async {
      // É ali que a pessoa corrige. E a mensagem não diz de quem é o nome que
      // já está lá: seria dado de terceiro.
      final aceite = _SpyAccept()
        ..falha = const Duplicate(
          S.inviteNameTaken,
          field: InviteSignUpFields.fullName,
        );
      await _pump(tester, _container(aceite: aceite));

      await _preencher(tester);
      await _enviar(tester);

      expect(find.text(S.inviteNameTaken), findsOneWidget);
      expect(find.text('Carlos Souza'), findsOneWidget);
    });

    testWidgets('duplo toque não envia duas vezes', (tester) async {
      final aceite = _SpyAccept()..pendente = Completer<Result<AcceptedInvite>>();
      await _pump(tester, _container(aceite: aceite));

      await _preencher(tester);
      await tester.ensureVisible(find.byKey(SubmitBarKeys.submit));
      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.pump();
      await tester.tap(find.byKey(SubmitBarKeys.submit), warnIfMissed: false);
      await tester.pump();

      expect(aceite.chamadas, 1);

      aceite.pendente!.complete(
        const Result<AcceptedInvite>.success(AcceptedInvite(needsClub: false)),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('nome já usado treme o campo e vibra uma vez', (tester) async {
      final aceite = _SpyAccept()..falha = const Duplicate(S.inviteNameTaken, field: InviteSignUpFields.fullName);
      await _pump(tester, _container(aceite: aceite));
      final errorVibrations = _recordErrorVibrations(tester);

      await _preencher(tester);
      await _enviar(tester);

      final shake = tester.widget<ShakeOnError>(
        find.ancestor(of: find.byKey(InviteKeys.nameField), matching: find.byType(ShakeOnError)).first,
      );
      expect(shake.trigger, S.inviteNameTaken);
      expect(shake.haptic, isNull);
      expect(errorVibrations(), 1);
      expect(find.text(S.inviteNameTaken), findsOneWidget);
    });
  });
}
