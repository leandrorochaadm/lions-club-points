import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/device_environment_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/widgets/iphone_install_guide_card.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

import '../../../helpers/device_environment_fakes.dart';
import '../../../helpers/pump_app.dart';

const _below = Key('content-below-the-guide');

final _card = find.byKey(ApprovalNoticesKeys.installGuideCard);
final _dismiss = find.byKey(ApprovalNoticesKeys.installGuideDismiss);

ProviderContainer _container(FakeDeviceEnvironment device) =>
    ProviderContainer(overrides: [deviceEnvironmentProvider.overrideWithValue(device)]);

Future<void> _pumpCard(WidgetTester tester, ProviderContainer container, {bool reduceMotion = false}) async {
  await pumpApp(
    tester,
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: const Scaffold(
          body: Column(
            children: [
              IphoneInstallGuideCard(),
              SizedBox(key: _below, height: 10, width: 10),
            ],
          ),
        ),
      ),
    ),
    container: container,
  );
  await tester.pumpAndSettle();
}

double _contentTop(WidgetTester tester) => tester.getTopLeft(find.byKey(_below)).dy;

void main() {
  group('IphoneInstallGuideCard', () {
    // REQ-040: the president enters for the first time on an iPhone: 1 install guide shown, with 3 short steps
    testWidgets('should show the 3 steps on the first entry on an iPhone', (tester) async {
      final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone);

      await _pumpCard(tester, _container(device));

      expect(_card, findsOneWidget);
      for (final text in [
        S.installGuideTitle,
        S.installGuideStep1,
        S.installGuideStep2,
        S.installGuideStep3,
        S.installGuideWhy,
        S.understood,
      ]) {
        expect(find.descendant(of: _card, matching: find.text(text)), findsOneWidget);
      }
      expect(S.installGuideTitle, 'Coloque o aplicativo na tela inicial');
      expect(S.installGuideStep1, '1. Toque em Compartilhar, embaixo da tela.');
      expect(S.installGuideStep2, '2. Escolha "Adicionar à Tela de Início".');
      expect(S.installGuideStep3, '3. Abra o Lions Pontos pelo ícone novo.');
      expect(S.installGuideWhy, 'Só assim os avisos chegam no seu iPhone.');
      expect(device.markSeenCalls, 1);
    });

    // REQ-040: the president enters for the second time on the same iPhone: 0 install guides
    testWidgets('should not show when the guide was already seen', (tester) async {
      final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone, installGuideSeen: true);

      await _pumpCard(tester, _container(device));

      expect(_card, findsNothing);
      expect(device.markSeenCalls, 0);
    });

    // REQ-040: the app was opened from the iPhone home screen: no install guide
    testWidgets('should not show when the app was opened from the home screen', (tester) async {
      final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone, isStandalone: true);

      await _pumpCard(tester, _container(device));

      expect(_card, findsNothing);
      expect(device.markSeenCalls, 0);
    });

    // REQ-040: a computer or tablet shows no install guide
    testWidgets('should not show on other devices', (tester) async {
      final device = FakeDeviceEnvironment();

      await _pumpCard(tester, _container(device));

      expect(_card, findsNothing);
      expect(device.markSeenCalls, 0);
    });

    // REQ-040: outside the web, with the real provider, there is no install guide
    testWidgets('should not show with the default device outside the web', (tester) async {
      await _pumpCard(tester, ProviderContainer());

      expect(_card, findsNothing);
      expect(tester.takeException(), isNull);
    });

    // REQ-040: the board taps "Entendi": the guide closes and the content below moves up
    testWidgets('should hide the guide when the board taps Entendi', (tester) async {
      final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone);
      await _pumpCard(tester, _container(device));

      await tester.tap(_dismiss);
      await tester.pump();

      expect(_contentTop(tester), greaterThan(0));

      await tester.pumpAndSettle();

      expect(_card, findsNothing);
      expect(_contentTop(tester), 0);
      expect(device.markSeenCalls, 1);
    });

    // REQ-040: the screen rebuilds while the guide is open: it stays until "Entendi"
    testWidgets('should keep the guide visible after a rebuild in the same visit', (tester) async {
      final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone);
      await _pumpCard(tester, _container(device));
      expect(device.installGuideSeen, isTrue);

      tester.element(find.byType(IphoneInstallGuideCard)).markNeedsBuild();
      await tester.pump();

      expect(_card, findsOneWidget);
      expect(device.markSeenCalls, 1);
    });

    // REQ-040: with reduce motion on, the guide closes without animation
    testWidgets('should hide the guide without animation when reduce motion is on', (tester) async {
      final device = FakeDeviceEnvironment(kind: DeviceKind.iPhone);
      await _pumpCard(tester, _container(device), reduceMotion: true);

      await tester.tap(_dismiss);
      await tester.pump();

      expect(_card, findsNothing);
      expect(_contentTop(tester), 0);
    });

    // REQ-040: the install guide enters with an effect
    testWidgets('should animate the guide entrance', (tester) async {
      await _pumpCard(tester, _container(FakeDeviceEnvironment(kind: DeviceKind.iPhone)));

      expect(find.ancestor(of: _card, matching: find.byType(StaggeredEntrance)), findsOneWidget);
    });
  });
}
