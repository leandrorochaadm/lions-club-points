import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/install_banner.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/utils/pwa_install.dart';

import '../../helpers/pump_app.dart';

/// Convite de instalação — a única peça da interface que o usuário leigo
/// encontra antes de saber o que o sistema faz.
///
/// A regra que se protege aqui é a de **não insistir**: dispensada, a faixa não
/// volta. Insistir com quem não entende o que é "instalar um site" é o oposto do
/// que o clube precisa, e é o tipo de coisa que ninguém confere à mão porque
/// exigiria abrir o app pelo celular repetidamente.
class _FakePwaInstall implements PwaInstall {
  _FakePwaInstall({this.available = true, this.aceita = true});

  bool available;
  final bool aceita;

  int convites = 0;
  int dispensas = 0;

  @override
  bool get isAvailable => available;

  @override
  Future<bool> prompt() async {
    convites++;
    return aceita;
  }

  @override
  void dismiss() => dispensas++;

  @override
  bool get wasDismissed => dispensas > 0;
}

/// A faixa vive dentro de uma `Column`, como no `ranking_page` — é de lá que
/// vem a largura. Solta no `body` do `Scaffold`, o `Row` interno recebe largura
/// infinita e o botão não tem como se dimensionar.
Future<void> _pump(
  WidgetTester tester,
  PwaInstall install, {
  Size size = const Size(360, 780),
}) => pumpApp(
  tester,
  Scaffold(
    body: SizedBox(
      width: size.width,
      child: Column(children: [InstallBanner(install: install)]),
    ),
  ),
  container: ProviderContainer(),
  size: size,
);

void main() {
  testWidgets('sem convite do navegador, a faixa não ocupa espaço', (
    tester,
  ) async {
    // É o caso de todo dia: já instalado, navegador sem suporte, ou fora da web.
    // A faixa não pode reservar espaço nem deslocar o ranking.
    await _pump(tester, _FakePwaInstall(available: false));

    expect(find.text(S.installTitle), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('com convite disponível, explica e oferece as duas saídas', (
    tester,
  ) async {
    await _pump(tester, _FakePwaInstall());

    expect(find.text(S.installTitle), findsOneWidget);
    expect(find.text(S.installHint), findsOneWidget);
    // As duas ações: instalar e deixar para depois. Sem a segunda, a faixa
    // vira um beco para quem não quer instalar.
    expect(find.text(S.install), findsOneWidget);
    expect(find.text(S.installLater), findsOneWidget);
    // O brasão do Lions — um dos três lugares em que ele aparece.
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('dispensar esconde a faixa e marca para não voltar', (
    tester,
  ) async {
    final install = _FakePwaInstall();
    await _pump(tester, install);

    await tester.tap(find.byKey(InstallBannerKeys.later));
    await tester.pumpAndSettle();

    expect(find.text(S.installTitle), findsNothing);
    // Some da tela **e** fica registrado: sem o `dismiss`, a faixa voltaria no
    // próximo carregamento e a promessa de não insistir não valeria nada.
    expect(install.dispensas, 1);
    expect(install.wasDismissed, isTrue);
  });

  testWidgets('instalar abre o convite do navegador e a faixa sai', (
    tester,
  ) async {
    final install = _FakePwaInstall();
    await _pump(tester, install);

    await tester.tap(find.byKey(InstallBannerKeys.install));
    await tester.pumpAndSettle();

    expect(install.convites, 1);
    expect(find.text(S.installTitle), findsNothing);
  });

  testWidgets('recusar no convite do navegador também tira a faixa', (
    tester,
  ) async {
    // O usuário pediu para instalar e desistiu no diálogo do navegador.
    // Reapresentar a faixa aqui seria insistir logo depois de um "não".
    final install = _FakePwaInstall(aceita: false);
    await _pump(tester, install);

    await tester.tap(find.byKey(InstallBannerKeys.install));
    await tester.pumpAndSettle();

    expect(install.convites, 1);
    expect(find.text(S.installTitle), findsNothing);
  });

  testWidgets('a faixa cabe em 320 px, largura de celular antigo', (
    tester,
  ) async {
    await _pump(tester, _FakePwaInstall(), size: const Size(320, 640));

    expect(tester.takeException(), isNull);
    expect(find.text(S.installTitle), findsOneWidget);
  });
}
