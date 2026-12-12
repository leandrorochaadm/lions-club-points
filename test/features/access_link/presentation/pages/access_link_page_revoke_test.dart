import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_page.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../../helpers/button_label.dart';
import '../../../../helpers/access_link_fakes.dart';
import '../../../../helpers/access_link_revocation_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _club = Club(
  id: 'club-modelo',
  name: 'Lions Clube de Ji-Paraná',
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

/// Five minutes after João's link is issued (03/12 13:00 UTC).
final _now = DateTime.utc(2026, 12, 3, 13, 5);

IssuedAccessLink _issuedLink({String id = 'l1', DateTime? usedAt, String? usedWhatsApp}) => IssuedAccessLink(
  link: AccessLink(
    id: id,
    clubId: 'club-modelo',
    memberId: 'm-joao',
    createdAt: DateTime.utc(2026, 12, 3, 13),
    usedAt: usedAt,
    usedWhatsApp: usedWhatsApp,
  ),
  token: 'tok-$id',
);

Future<void> _pumpPage(
  WidgetTester tester,
  FakeAccessLinkRepository links,
  FakeAccessLinkRevocationRepository revocations, {
  DateTime? now,
}) async {
  await pumpApp(
    tester,
    const AccessLinkPage(memberId: 'm-joao'),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        currentClubProvider.overrideWith((ref) async => _club),
        clubMembersProvider('club-modelo').overrideWith((ref) => Future.value(const [_joao])),
        accessLinkRepositoryProvider.overrideWithValue(links),
        accessLinkRevocationRepositoryProvider.overrideWithValue(revocations),
        nowProvider.overrideWithValue(now ?? _now),
        // Never opens anything for real.
        urlOpenerProvider.overrideWithValue((url) async => true),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

ButtonStyleButton _button(WidgetTester tester, Key key) => tester.widget<ButtonStyleButton>(
  find.descendant(
    of: find.byKey(key),
    matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
    matchRoot: true,
  ),
);

Finder _inRevokeButton(String text) =>
    find.descendant(of: find.byKey(AccessLinkKeys.revokeButton), matching: findButtonLabel(text), matchRoot: true);

void main() {
  group('AccessLinkPage revoke', () {
    // REQ-049: João's link sent to the group by mistake, active, and the board cancels it: link canceled
    testWidgets('should revoke the issued link and remove the card', (tester) async {
      final revocations = FakeAccessLinkRevocationRepository();
      await _pumpPage(tester, FakeAccessLinkRepository(), revocations);
      await _tap(tester, AccessLinkKeys.issueButton);
      expect(
        find.descendant(of: find.byKey(AccessLinkKeys.card), matching: find.byKey(AccessLinkKeys.revokeButton)),
        findsOneWidget,
      );
      expect(_inRevokeButton('Cancelar link'), findsOneWidget);

      await _tap(tester, AccessLinkKeys.revokeButton);

      expect(revocations.revoked, ['l1']);
      expect(find.byKey(AccessLinkKeys.card), findsNothing);
      expect(find.text('Link cancelado. Ele não vale mais.'), findsOneWidget);
    });

    // REQ-049: the board generates another link only for João after canceling: 1 active link of João
    testWidgets('should issue another link after revoking', (tester) async {
      final links = FakeAccessLinkRepository();
      await _pumpPage(tester, links, FakeAccessLinkRevocationRepository());
      await _tap(tester, AccessLinkKeys.issueButton);
      await _tap(tester, AccessLinkKeys.revokeButton);

      links.issueResult = Result.success(_issuedLink(id: 'l2'));
      await _tap(tester, AccessLinkKeys.issueButton);

      expect(links.issued, ['m-joao', 'm-joao']);
      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.revokeButton), findsOneWidget);
    });

    // REQ-049: João's link already used: 0 "Cancelar link" buttons
    testWidgets('should not show the revoke button for a used link', (tester) async {
      final links = FakeAccessLinkRepository()
        ..issueResult = Result.success(
          _issuedLink(usedAt: DateTime.utc(2026, 12, 3, 13, 2), usedWhatsApp: '69977770009'),
        );
      await _pumpPage(tester, links, FakeAccessLinkRevocationRepository());

      await _tap(tester, AccessLinkKeys.issueButton);

      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.revokeButton), findsNothing);
      expect(findButtonLabel('Cancelar link'), findsNothing);
    });

    // REQ-049: an expired link is not active: 0 "Cancelar link" buttons
    testWidgets('should not show the revoke button for an expired link', (tester) async {
      await _pumpPage(
        tester,
        FakeAccessLinkRepository(),
        FakeAccessLinkRevocationRepository(),
        now: DateTime.utc(2026, 12, 4, 13),
      );

      await _tap(tester, AccessLinkKeys.issueButton);

      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.revokeButton), findsNothing);
    });

    // REQ-049: before a link is generated there is nothing to cancel
    testWidgets('should not show the revoke button before issuing', (tester) async {
      await _pumpPage(tester, FakeAccessLinkRepository(), FakeAccessLinkRevocationRepository());

      expect(find.byKey(AccessLinkKeys.issueButton), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.revokeButton), findsNothing);
    });

    // REQ-049: the board taps "Cancelar link" twice: the link is canceled once
    testWidgets('should revoke once when tapped twice', (tester) async {
      final links = FakeAccessLinkRepository();
      final revocations = FakeAccessLinkRevocationRepository()..held = Completer<Result<AccessLinkRevokeOutcome>>();
      await _pumpPage(tester, links, revocations);
      await _tap(tester, AccessLinkKeys.issueButton);

      await tester.ensureVisible(find.byKey(AccessLinkKeys.revokeButton));
      await tester.tap(find.byKey(AccessLinkKeys.revokeButton));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(AccessLinkKeys.revokeButton), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));

      expect(revocations.revoked, ['l1']);
      expect(_inRevokeButton('Cancelando...'), findsOneWidget);
      expect(_button(tester, AccessLinkKeys.revokeButton).enabled, isFalse);
      expect(_button(tester, AccessLinkKeys.issueButton).enabled, isFalse);

      revocations.held!.complete(const Result.success(AccessLinkRevokeOutcome.revoked));
      await tester.pumpAndSettle();

      expect(find.byKey(AccessLinkKeys.card), findsNothing);
      expect(_button(tester, AccessLinkKeys.issueButton).enabled, isTrue);
    });

    // REQ-049: tapping "Cancelar link" while another link is being generated does nothing
    testWidgets('should not revoke while another link is being issued', (tester) async {
      final links = FakeAccessLinkRepository();
      final revocations = FakeAccessLinkRevocationRepository();
      await _pumpPage(tester, links, revocations);
      await _tap(tester, AccessLinkKeys.issueButton);
      links.held = Completer<Result<IssuedAccessLink>>();
      await tester.ensureVisible(find.byKey(AccessLinkKeys.issueButton));
      await tester.tap(find.byKey(AccessLinkKeys.issueButton));
      await tester.pump(const Duration(seconds: 1));

      await tester.ensureVisible(find.byKey(AccessLinkKeys.revokeButton));
      await tester.tap(find.byKey(AccessLinkKeys.revokeButton), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));

      expect(revocations.revoked, isEmpty);

      links.held!.complete(Result.success(_issuedLink(id: 'l2')));
      await tester.pumpAndSettle();
    });

    // REQ-049: the link was used or expired in the meantime: the card leaves and the board is told
    testWidgets('should show that the link is no longer active', (tester) async {
      final revocations = FakeAccessLinkRevocationRepository()
        ..result = const Result.success(AccessLinkRevokeOutcome.notActive);
      await _pumpPage(tester, FakeAccessLinkRepository(), revocations);
      await _tap(tester, AccessLinkKeys.issueButton);

      await _tap(tester, AccessLinkKeys.revokeButton);

      expect(find.byKey(AccessLinkKeys.card), findsNothing);
      expect(find.text(S.accessLinkNotActive), findsOneWidget);
      expect(find.text('Este link já foi usado ou venceu. Não dá mais para cancelar.'), findsOneWidget);
    });

    // REQ-049: without internet the link is not canceled and the board can try again
    testWidgets('should keep the card when revoking fails', (tester) async {
      final revocations = FakeAccessLinkRevocationRepository()..result = const Result.failure(NetworkFailure());
      await _pumpPage(tester, FakeAccessLinkRepository(), revocations);
      await _tap(tester, AccessLinkKeys.issueButton);

      await _tap(tester, AccessLinkKeys.revokeButton);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
      expect(_button(tester, AccessLinkKeys.revokeButton).enabled, isTrue);

      revocations.result = const Result.success(AccessLinkRevokeOutcome.revoked);
      await _tap(tester, AccessLinkKeys.revokeButton);

      expect(revocations.revoked, ['l1', 'l1']);
      expect(find.byKey(AccessLinkKeys.card), findsNothing);
    });

    // REQ-049: an account that cannot cancel the link sees the refusal and the card stays
    testWidgets('should show the refusal when the board cannot revoke', (tester) async {
      final revocations = FakeAccessLinkRevocationRepository()..result = const Result.failure(PermissionDenied());
      await _pumpPage(tester, FakeAccessLinkRepository(), revocations);
      await _tap(tester, AccessLinkKeys.issueButton);

      await _tap(tester, AccessLinkKeys.revokeButton);

      expect(find.text('Você não tem permissão para fazer isso.'), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
    });
  });
}
