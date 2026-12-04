import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/my_access_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _formattedWhatsApp = '(69) 99999-0001';

final _access = MemberAccess(
  id: 'a1',
  clubId: 'club-modelo',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: DateTime.utc(2026, 12, 3, 23),
  memberName: 'João Silva',
);

Future<void> _pumpPage(WidgetTester tester, FakeMemberAccessRepository repository) => pumpApp(
  tester,
  const MyAccessPage(),
  container: ProviderContainer(
    retry: (_, _) => null,
    overrides: [memberAccessRepositoryProvider.overrideWithValue(repository)],
  ),
);

Finder _inWhatsAppSlot(String text) =>
    find.descendant(of: find.byKey(MyAccessKeys.whatsApp), matching: find.text(text));

void main() {
  late FakeMemberAccessRepository repository;

  setUp(() => repository = FakeMemberAccessRepository()..mineResult = Result.success(_access));

  group('MyAccessPage WhatsApp', () {
    // REQ-041: João opens "Meu acesso" and sees his own WhatsApp, (69) 99999-0001
    testWidgets('should show the own formatted WhatsApp', (tester) async {
      await _pumpPage(tester, repository);
      await tester.pumpAndSettle();

      expect(find.byKey(MemberWhatsAppKeys.tile), findsOneWidget);
      expect(_inWhatsAppSlot(S.whatsApp), findsOneWidget);
      expect(_inWhatsAppSlot(_formattedWhatsApp), findsOneWidget);
      expect(find.byKey(MyAccessKeys.delete), findsOneWidget);
      expect(find.byKey(MyAccessKeys.signOut), findsOneWidget);
    });

    // REQ-041: an account without a member access sees no WhatsApp line on "Meu acesso"
    testWidgets('should show no WhatsApp when there is no access', (tester) async {
      repository.mineResult = const Result.success(null);

      await _pumpPage(tester, repository);
      await tester.pumpAndSettle();

      expect(repository.calls, 1);
      expect(find.byKey(MemberWhatsAppKeys.tile), findsNothing);
      expect(find.text(S.whatsApp), findsNothing);
      expect(find.byKey(MyAccessKeys.delete), findsOneWidget);
      expect(find.byKey(MyAccessKeys.signOut), findsOneWidget);
    });

    // REQ-041: with reduced motion João sees his WhatsApp at once, with no animation
    testWidgets('should show the WhatsApp without motion when reduced', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

      await _pumpPage(tester, repository);
      await tester.pump();
      await tester.pump();

      expect(_inWhatsAppSlot(_formattedWhatsApp), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
