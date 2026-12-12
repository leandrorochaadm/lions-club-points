import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/membership_request/presentation/pages/membership_request_page.dart';

import '../../../../helpers/screen_guard.dart';

void main() {
  testWidgets('membership request screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const MembershipRequestPage(),
      container: () => ProviderContainer(retry: (_, _) => null),
    );
  });
}
