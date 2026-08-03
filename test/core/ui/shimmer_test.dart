import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/shimmer.dart';
import 'package:lions_club_points/core/ui/state_views.dart';

import '../../helpers/pump_app.dart';

/// O brilho do esqueleto de carregamento.
///
/// O que se protege aqui não é o efeito: é a **percepção**. Esqueleto parado
/// passa por tela travada, e o reflexo do usuário é recarregar a página no meio
/// da busca. Os três casos abaixo são, em ordem: o brilho existe, ele se move,
/// e ele desaparece para quem pediu menos movimento.
void main() {
  testWidgets('o esqueleto de lista vem com o brilho por cima', (tester) async {
    await pumpApp(
      tester,
      const Scaffold(body: ListSkeleton()),
      container: ProviderContainer(),
    );

    expect(find.byKey(StateViewsKeys.shimmer), findsOneWidget);
  });

  testWidgets('o brilho se move — o gradiente não é o mesmo dois frames depois', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const Scaffold(body: Shimmer(child: SizedBox(width: 100, height: 20))),
      container: ProviderContainer(),
    );

    ShaderMask mask() => tester.widget<ShaderMask>(find.byKey(StateViewsKeys.shimmer));

    final antes = mask().shaderCallback;
    await tester.pump(const Duration(milliseconds: 350));

    // O callback é reconstruído a cada tique com um `progress` novo. Comparar
    // a identidade da closure é o que se consegue verificar de fora: o shader
    // em si não expõe a matriz de transformação.
    expect(mask().shaderCallback, isNot(same(antes)));
  });

  testWidgets('com "reduzir movimento" ligado, não há brilho — só o esqueleto', (
    tester,
  ) async {
    await pumpApp(
      tester,
      // `copyWith` sobre o MediaQuery real, e não um `MediaQueryData()` novo:
      // trocar a instância inteira zera tamanho de tela e recortes, e o
      // Scaffold vai atrás deles.
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: const Scaffold(body: ListSkeleton()),
        ),
      ),
      container: ProviderContainer(),
    );

    expect(find.byKey(StateViewsKeys.shimmer), findsNothing);
    expect(find.byKey(StateViewsKeys.listSkeleton), findsOneWidget);
  });
}
