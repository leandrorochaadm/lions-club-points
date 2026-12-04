import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_page.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../../helpers/access_link_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _clubName = 'Lions Clube de Ji-Paraná';

const _club = Club(
  id: 'club-modelo',
  name: _clubName,
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LA-4',
  cnpj: '00000000000000',
  address: 'Rua Um, 1',
  presidentName: 'Maria Souza',
  presidentWhatsApp: '69999990002',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990003',
  slug: 'modelo-7k2m',
);

const _joao = Member(id: 'm-joao', clubId: 'club-modelo', firstName: 'João', lastName: 'Silva', active: true);

ProviderContainer _container(FakeAccessLinkRepository repository) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    currentClubProvider.overrideWith((ref) async => _club),
    clubMembersProvider('club-modelo').overrideWith((ref) => Future.value(const [_joao])),
    accessLinkRepositoryProvider.overrideWithValue(repository),
    // Never opens anything for real.
    urlOpenerProvider.overrideWithValue((url) async => true),
  ],
);

Future<void> _pumpPage(WidgetTester tester, FakeAccessLinkRepository repository) async {
  await pumpApp(tester, const AccessLinkPage(memberId: 'm-joao'), container: _container(repository));
  await tester.pumpAndSettle();
}

Future<void> _issue(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(AccessLinkKeys.issueButton));
  await tester.tap(find.byKey(AccessLinkKeys.issueButton));
  await tester.pumpAndSettle();
}

String? _shownValidity(WidgetTester tester) => tester.widget<Text>(find.byKey(AccessLinkKeys.validUntil)).data;

/// The screen shows the phone's local time; the test machine may be in any time zone.
String _validUntil(DateTime expiresAt) => S.accessLinkValidUntil(Fmt.dateTime(expiresAt.toLocal()));

void main() {
  group('AccessLinkPage expiry', () {
    // REQ-048: the board generates João's link at 10:00 of 03/12: the card shows it is valid until 10:00 of 04/12
    testWidgets('should show until when the issued link is valid', (tester) async {
      await _pumpPage(tester, FakeAccessLinkRepository());

      await _issue(tester);

      expect(
        find.descendant(of: find.byKey(AccessLinkKeys.card), matching: find.byKey(AccessLinkKeys.validUntil)),
        findsOneWidget,
      );
      expect(_shownValidity(tester), _validUntil(DateTime.utc(2026, 12, 4, 13)));
    });

    // REQ-048: before the link is generated there is no validity on the screen
    testWidgets('should not show the expiry before issuing', (tester) async {
      await _pumpPage(tester, FakeAccessLinkRepository());

      expect(find.byKey(AccessLinkKeys.issueButton), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.validUntil), findsNothing);
    });

    // REQ-048: another link generated one hour later shows the validity of the new link
    testWidgets('should show the expiry of the new link when another one is issued', (tester) async {
      final repository = FakeAccessLinkRepository();
      await _pumpPage(tester, repository);
      await _issue(tester);

      repository.issueResult = Result.success(
        IssuedAccessLink(
          link: AccessLink(
            id: 'l2',
            clubId: 'club-modelo',
            memberId: 'm-joao',
            createdAt: DateTime.utc(2026, 12, 3, 14),
          ),
          token: 'tok-joao-2',
        ),
      );
      await _issue(tester);

      expect(find.byKey(AccessLinkKeys.validUntil), findsOneWidget);
      expect(_shownValidity(tester), _validUntil(DateTime.utc(2026, 12, 4, 14)));
    });
  });
}
