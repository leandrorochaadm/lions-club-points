import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_whatsapp_tile.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppListTile;

import '../../../../helpers/pump_app.dart';

Future<void> _pumpTile(WidgetTester tester, String? whatsApp) async {
  await pumpApp(
    tester,
    Scaffold(body: MemberWhatsAppTile(whatsApp: whatsApp)),
    container: ProviderContainer(),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('MemberWhatsAppTile', () {
    // REQ-041: a 10-digit number is shown formatted, (69) 3421-0001
    testWidgets('should format a 10-digit number', (tester) async {
      await _pumpTile(tester, '6934210001');

      expect(find.byKey(MemberWhatsAppKeys.tile), findsOneWidget);
      expect(find.byIcon(AppIcons.whatsapp.regular), findsOneWidget);
      expect(find.text(S.whatsApp), findsOneWidget);
      expect(find.text('(69) 3421-0001'), findsOneWidget);
    });

    // REQ-041: without a WhatsApp there is no empty line
    testWidgets('should show nothing when there is no WhatsApp', (tester) async {
      await _pumpTile(tester, null);

      expect(find.byKey(MemberWhatsAppKeys.tile), findsNothing);
      expect(find.byType(AppListTile), findsNothing);
      expect(find.text(S.whatsApp), findsNothing);
    });
  });
}
