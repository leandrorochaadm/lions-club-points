import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/presentation/pages/invite_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

import '../../../../helpers/screen_guard.dart';

const _code = 'LIONS-7K2MPX';

// Founder invite: the longest form, with the role question.
const _preview = InvitePreview(
  status: InviteStatus.valid,
  kind: InviteKind.founder,
  role: null,
  clubName: null,
  clubId: null,
);

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      invitePreviewProvider(_code).overrideWith((ref) async => _preview),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(invitePreviewProvider(_code), (_, _) {});
  return container;
}

void main() {
  testWidgets('invite screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const InvitePage(code: _code),
      container: _container,
    );
  });
}
