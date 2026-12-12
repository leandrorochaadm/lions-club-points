import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/redeem_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_redeem_page.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';

import '../../../../helpers/access_link_redemption_fakes.dart';
import '../../../../helpers/screen_guard.dart';

ProviderContainer _container() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [redeemAccessLinkProvider.overrideWithValue(RedeemAccessLink(FakeAccessLinkRedemptionRepository()))],
);

void main() {
  testWidgets('access link redeem screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const AccessLinkRedeemPage(token: 'tok'),
      container: _container,
    );
  });
}
