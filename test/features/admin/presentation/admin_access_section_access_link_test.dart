import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/admin/presentation/widgets/admin_access_section.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

import '../../../helpers/admin_access_link_fakes.dart';
import '../../../helpers/pump_app.dart';
import '../admin_fakes.dart';

Future<void> _pumpSection(WidgetTester tester, ClubRole role, FakeAdminAccessLinkRepository repository) async {
  await pumpApp(
    tester,
    Scaffold(
      body: SingleChildScrollView(
        child: AdminAccessSection(role: role, detail: detalhePadrao(), clubId: 'c1'),
      ),
    ),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        adminAccessLinkRepositoryProvider.overrideWithValue(repository),
        nowProvider.overrideWithValue(DateTime(2026, 8, 2)),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AdminAccessSection access link', () {
    // REQ-072: the platform admin generates the link of a board member: the button exists only on an occupied role
    testWidgets('should show the access link button only for an occupied role', (tester) async {
      final repository = FakeAdminAccessLinkRepository();

      await _pumpSection(tester, ClubRole.secretary, repository);

      expect(find.byKey(AdminKeys.issueAccessLinkButton('secretary')), findsNothing);
      expect(find.text('Gerar link de acesso'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      final occupied = FakeAdminAccessLinkRepository();
      await _pumpSection(tester, ClubRole.president, occupied);
      final button = find.byKey(AdminKeys.issueAccessLinkButton('president'));

      expect(button, findsOneWidget);

      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(occupied.issued, [(clubId: 'c1', memberId: 'm9')]);
      expect(repository.issued, isEmpty);
    });
  });
}
