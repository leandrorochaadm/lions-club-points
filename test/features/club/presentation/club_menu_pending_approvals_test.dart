import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/presentation/widgets/club_menu.dart';

import '../../../helpers/pump_app.dart';

void main() {
  group('ClubMenu', () {
    testWidgets('should open pending approvals when menu item is tapped', (tester) async {
      final key = GlobalKey<ScaffoldState>();
      await pumpAppWithRouter(
        tester,
        Scaffold(key: key, drawer: const ClubMenu(), body: const SizedBox()),
        container: ProviderContainer(),
        destinations: const [Routes.pendingApprovals],
      );
      await tester.pumpAndSettle();
      key.currentState!.openDrawer();
      await tester.pumpAndSettle();

      expect(find.text(S.pendingApprovalsTitle), findsOneWidget);

      await tester.tap(find.byKey(ClubMenuKeys.pendingApprovalsItem));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/aprovacoes'), findsOneWidget);
    });
  });
}
