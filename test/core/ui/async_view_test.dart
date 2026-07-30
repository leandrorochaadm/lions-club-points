import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';

import '../../helpers/pump_app.dart';

/// Fronteira **notifier → widget, para leitura**.
///
/// A regra mais cara aqui é a de que uma atualização com valor em mãos
/// (`isRefreshing && hasValue`) não pode voltar a substituir a tela pelo
/// esqueleto de carregamento — foi o que impediu, no ranking, a lista de
/// sumir a cada atualização.
void main() {
  Future<void> pump(WidgetTester tester, AsyncView<String> view) =>
      pumpApp(tester, Scaffold(body: view), container: ProviderContainer());

  testWidgets('sem dado ainda, mostra o esqueleto padrão', (tester) async {
    await pump(
      tester,
      AsyncView<String>(
        value: const AsyncLoading<String>(),
        data: (value) => Text(value),
      ),
    );

    expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
    expect(find.byType(ListSkeleton), findsOneWidget);
  });

  testWidgets('esqueleto customizado substitui o padrão', (tester) async {
    await pump(
      tester,
      AsyncView<String>(
        value: const AsyncLoading<String>(),
        loading: const Text('carregando o meu jeito'),
        data: (value) => Text(value),
      ),
    );

    expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
    expect(find.text('carregando o meu jeito'), findsOneWidget);
    expect(find.byType(ListSkeleton), findsNothing);
  });

  testWidgets('com dado, renderiza o conteúdo', (tester) async {
    await pump(
      tester,
      AsyncView<String>(
        value: const AsyncData<String>('conteúdo'),
        data: (value) => Text(value),
      ),
    );

    expect(find.text('conteúdo'), findsOneWidget);
    expect(find.byKey(AsyncViewKeys.loading), findsNothing);
  });

  testWidgets('com erro tipado, mostra a faixa de erro com a mensagem', (
    tester,
  ) async {
    await pump(
      tester,
      AsyncView<String>(
        value: const AsyncError<String>(NetworkFailure(), StackTrace.empty),
        data: (value) => Text(value),
      ),
    );

    expect(find.byKey(AsyncViewKeys.error), findsOneWidget);
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text(const NetworkFailure().message), findsOneWidget);
  });

  testWidgets('erro que não é Failure vira falha inesperada, não quebra', (
    tester,
  ) async {
    // O único `throw` do aplicativo é `ResultX.unwrap()`, que só lança
    // `Failure`. Este ramo cobre o erro de programação que escaparia de
    // outro lugar — precisa de uma saída que não derrube a tela.
    await pump(
      tester,
      AsyncView<String>(
        value: AsyncError<String>(Exception('erro cru'), StackTrace.empty),
        data: (value) => Text(value),
      ),
    );

    expect(find.byKey(AsyncViewKeys.error), findsOneWidget);
    expect(find.text(const UnexpectedFailure().message), findsOneWidget);
  });

  testWidgets(
    'atualização com valor em mãos mantém o conteúdo, não volta a carregar',
    (tester) async {
      // Sem isto, o ranking sumiria a cada atualização e um formulário
      // semeado por `AsyncView` perderia o que já foi digitado. O jeito real
      // de produzir `isRefreshing` é o próprio Riverpod recarregando um
      // provider que já tem valor — por isso o teste usa um provider de
      // verdade, e não um `AsyncValue` montado à mão.
      final completers = <Completer<String>>[];
      final provider = FutureProvider.autoDispose<String>((ref) {
        final completer = Completer<String>();
        completers.add(completer);
        return completer.future;
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await pumpApp(
        tester,
        Consumer(
          builder: (context, ref, _) {
            final value = ref.watch(provider);
            return Scaffold(
              body: AsyncView<String>(value: value, data: (v) => Text(v)),
            );
          },
        ),
        container: container,
      );

      completers.single.complete('primeira leitura');
      await tester.pumpAndSettle();
      expect(find.text('primeira leitura'), findsOneWidget);

      // Recarrega mantendo o valor anterior em mãos.
      container.refresh(provider);
      await tester.pump();

      // Continua mostrando o conteúdo anterior — nunca o esqueleto.
      expect(find.text('primeira leitura'), findsOneWidget);
      expect(find.byKey(AsyncViewKeys.loading), findsNothing);

      completers.last.complete('primeira leitura');
      await tester.pumpAndSettle();
    },
  );
}
