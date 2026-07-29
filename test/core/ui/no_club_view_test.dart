import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/core/ui/no_club_view.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../helpers/pump_app.dart';

/// O Riverpod 3 reagenda sozinho um provider que falhou. Aqui a falha é o
/// próprio objeto de teste — sem desligar a repetição, o teste termina com um
/// temporizador pendente e o `pumpAndSettle` nunca assenta.
Duration? _semRepetir(int count, Object error) => null;

ProviderContainer _container(Object erro) => ProviderContainer(
  retry: _semRepetir,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async => throw erro),
  ],
);

void main() {
  testWidgets('conta sem clube não vira tela de erro genérica', (tester) async {
    // O caso é a pessoa ter entrado pelo Google antes de ligar o Google ao
    // acesso dela. "Não foi possível carregar" e um "tentar de novo" que
    // repete o mesmo caminho não ajudariam em nada.
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NoClubForAccount()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsOneWidget);
    // O `ErrorView` está na árvore — é ele que desvia —, mas nada do erro
    // comum aparece: nem o título, nem o "Tentar de novo" que repetiria o
    // mesmo caminho.
    expect(find.text(S.errorTitle), findsNothing);
    expect(find.text(S.tryAgain), findsNothing);
  });

  testWidgets('explica o que houve e o que fazer', (tester) async {
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NoClubForAccount()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Esta conta não está ligada a um clube'),
      findsOneWidget,
    );
    expect(
      find.textContaining('entre com o seu número de WhatsApp'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Usar a minha conta Google'),
      findsOneWidget,
    );
  });

  testWidgets('a ação oferecida é a que resolve', (tester) async {
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NoClubForAccount()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sair e entrar com o meu WhatsApp'), findsOneWidget);
  });

  testWidgets('quem não lança presença sabe que nem precisa entrar', (
    tester,
  ) async {
    // Associado comum não tem conta nenhuma: ele só abre o endereço do
    // ranking. Sem esta linha, ele ficaria tentando entrar.
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NoClubForAccount()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Se você não lança presença, não precisa entrar'),
      findsOneWidget,
    );
  });

  testWidgets('falha de rede continua sendo tela de erro, com tentar de novo', (
    tester,
  ) async {
    // A distinção importa: rede é falha passageira, e repetir resolve.
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NetworkFailure()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsNothing);
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text(S.errorTitle), findsOneWidget);
    expect(find.text(S.tryAgain), findsOneWidget);
  });

  testWidgets('clube encontrado não mostra nada disso', (tester) async {
    final container = ProviderContainer(
      retry: _semRepetir,
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        currentClubProvider.overrideWith(
          (ref) async => const Club(
            id: 'c1',
            name: 'Lions Clube Modelo',
            city: 'Cidade Exemplo',
            state: 'RO',
            division: 'A',
            district: 'LD-4',
            cnpj: '11222333000181',
            address: 'Rua X',
            presidentName: 'Maria Silva',
            presidentWhatsApp: '69999990001',
            secretaryName: 'Carlos Souza',
            secretaryWhatsApp: '69999990002',
            slug: 'lions-clube-modelo-7k2m',
          ),
        ),
        clubYearsProvider('c1').overrideWith((ref) async => const [
          LionsYear(2026),
        ]),
        clubRankingProvider('c1', const LionsYear(2026)).overrideWith(
          (ref) async => throw const NetworkFailure(),
        ),
      ],
    );

    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: container,
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsNothing);
    expect(find.text('Lions Clube Modelo'), findsOneWidget);
  });

  testWidgets('o desvio vale para qualquer tela, não só o ranking', (
    tester,
  ) async {
    // A garantia do refactor: quem exibe é o `ErrorView`, então as doze telas
    // que dependem do clube atual acertam sem repetir nada — e a décima
    // terceira também.
    await pumpApp(
      tester,
      const Scaffold(body: ErrorView(failure: NoClubForAccount())),
      container: ProviderContainer(retry: _semRepetir),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsOneWidget);
    expect(find.text(S.errorTitle), findsNothing);
  });
}
