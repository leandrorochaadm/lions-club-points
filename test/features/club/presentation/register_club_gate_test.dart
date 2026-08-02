import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/presentation/pages/register_club_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

import '../../../helpers/pump_app.dart';

/// O Riverpod 3 reagenda sozinho um provider que falhou; sem desligar a
/// repetição o teste termina com um temporizador pendente.
Duration? _semRepetir(int count, Object error) => null;

ProviderContainer _container(FounderInvite invite) => ProviderContainer(
  retry: _semRepetir,
  overrides: [founderInviteProvider.overrideWith((ref) async => invite)],
);

void main() {
  group('o cadastro de clube é por convite', () {
    testWidgets('sem convite, nenhum campo é montado', (tester) async {
      // **A afirmação central.** O banco recusa desde a 0014, mas recusava
      // depois de sete campos preenchidos. O portão não é sobre segurança —
      // essa é do banco —, é sobre não convidar quem não pode entrar.
      await pumpApp(
        tester,
        const RegisterClubPage(),
        container: _container(const FounderInvite(pending: false)),
        size: const Size(360, 900),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(RegisterClubKeys.noInvite), findsOneWidget);
      expect(find.text(S.registerClubNeedsInviteTitle), findsOneWidget);

      // Nenhum campo, e nenhum botão de envio: um botão sozinho sobre a
      // mensagem seria a mesma promessa falsa, um andar acima.
      expect(find.byType(TextFormField), findsNothing);
      expect(find.byKey(RegisterClubKeys.submitBar), findsNothing);
    });

    testWidgets('com convite, o formulário inteiro aparece', (tester) async {
      // O portão não pode barrar quem tem direito — é o risco mais caro desta
      // mudança, e vale mais que o próprio bloqueio.
      await pumpApp(
        tester,
        const RegisterClubPage(),
        container: _container(const FounderInvite(pending: true)),
        size: const Size(360, 2400),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(RegisterClubKeys.noInvite), findsNothing);
      for (final field in [
        RegisterClubKeys.nameField,
        RegisterClubKeys.cnpjField,
        RegisterClubKeys.cityField,
        RegisterClubKeys.stateField,
        RegisterClubKeys.divisionField,
        RegisterClubKeys.districtField,
        RegisterClubKeys.addressField,
      ]) {
        expect(find.byKey(field), findsOneWidget);
      }
      expect(find.byKey(RegisterClubKeys.submitBar), findsOneWidget);
    });

    testWidgets('falha de rede não vira "você não tem convite"', (
      tester,
    ) async {
      // **A distinção que impede o portão de prender o fundador legítimo.**
      // Sem ela, uma queda de rede diria a quem tem convite que ele não
      // existe — e a pessoa iria procurar o administrador por um problema que
      // não é dela. Aqui a saída é repetir, e nada foi digitado ainda.
      await pumpApp(
        tester,
        const RegisterClubPage(),
        container: ProviderContainer(
          retry: _semRepetir,
          overrides: [
            founderInviteProvider.overrideWith(
              (ref) async => throw const NetworkFailure(),
            ),
          ],
        ),
        size: const Size(360, 900),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text(S.tryAgain), findsOneWidget);
      expect(find.byKey(RegisterClubKeys.noInvite), findsNothing);
      expect(find.text(S.registerClubNeedsInviteTitle), findsNothing);
    });
  });
}
