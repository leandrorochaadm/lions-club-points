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
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_page.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../../helpers/button_label.dart';
import '../../../../helpers/access_link_fakes.dart';
import '../../../../helpers/access_link_history_fakes.dart';
import '../../../../helpers/feedback_finders.dart';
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

/// 04/12 15:00 UTC: after João used the link on 03/12.
final _now = DateTime.utc(2026, 12, 4, 15);

AccessLinkHistoryEntry _entry({
  required String id,
  required DateTime createdAt,
  DateTime? usedAt,
  String? usedWhatsApp,
  DateTime? revokedAt,
  bool holdsAccess = false,
}) => AccessLinkHistoryEntry(
  link: AccessLink(
    id: id,
    clubId: 'club-modelo',
    memberId: 'm-joao',
    createdAt: createdAt,
    usedAt: usedAt,
    usedWhatsApp: usedWhatsApp,
    revokedAt: revokedAt,
  ),
  holdsAccess: holdsAccess,
);

/// João's link used at 9h00 of 03/12 (local time) with (69) 97777-0009.
AccessLinkHistoryEntry _usedEntry({bool holdsAccess = true}) => _entry(
  id: 'l-used',
  createdAt: DateTime(2026, 12, 3, 8),
  usedAt: DateTime(2026, 12, 3, 9),
  usedWhatsApp: '69977770009',
  holdsAccess: holdsAccess,
);

FakeAccessLinkHistoryRepository _historyWithUsedLink() =>
    FakeAccessLinkHistoryRepository()..historyResult = Result.success([_usedEntry()]);

/// Never answers the list, to look at the screen while it loads.
class _PendingHistoryRepository extends FakeAccessLinkHistoryRepository {
  @override
  Future<Result<List<AccessLinkHistoryEntry>>> ofMember(String memberId) {
    requested.add(memberId);
    return Completer<Result<List<AccessLinkHistoryEntry>>>().future;
  }
}

final Key _removeKey = AccessLinkKeys.removeAccessButton('l-used');

Future<void> _pumpPage(
  WidgetTester tester,
  FakeAccessLinkHistoryRepository history, {
  FakeAccessLinkRepository? links,
  bool reduceMotion = false,
}) async {
  const page = AccessLinkPage(memberId: 'm-joao');
  await pumpApp(
    tester,
    reduceMotion
        ? Builder(
            builder: (context) =>
                MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: page),
          )
        : page,
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        currentClubProvider.overrideWith((ref) async => _club),
        clubMembersProvider('club-modelo').overrideWith((ref) => Future.value(const [_joao])),
        accessLinkRepositoryProvider.overrideWithValue(links ?? FakeAccessLinkRepository()),
        accessLinkHistoryRepositoryProvider.overrideWithValue(history),
        nowProvider.overrideWithValue(_now),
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

Finder _inDialog(Finder matching) => inConfirmDialog(matching);

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(_inDialog(find.text(S.removeAccess)));
  await tester.pumpAndSettle();
}

Finder _inItem(String linkId, String text) =>
    find.descendant(of: find.byKey(AccessLinkKeys.historyItem(linkId)), matching: find.text(text));

ButtonStyleButton _button(WidgetTester tester, Key key) => tester.widget<ButtonStyleButton>(
  find.descendant(
    of: find.byKey(key),
    matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
    matchRoot: true,
  ),
);

void main() {
  group('AccessLinkPage history', () {
    // REQ-050: João's link used at 9h00 of 03/12 with (69) 97777-0009: the board sees 03/12 and (69) 97777-0009
    testWidgets('should show the day and the WhatsApp of a used link', (tester) async {
      final history = _historyWithUsedLink();

      await _pumpPage(tester, history);

      expect(history.requested, ['m-joao']);
      expect(find.byKey(AccessLinkKeys.historySection), findsOneWidget);
      expect(find.text('Links anteriores'), findsOneWidget);
      expect(_inItem('l-used', S.accessLinkUsedOn(Fmt.dateTime(DateTime(2026, 12, 3, 9)))), findsOneWidget);
      expect(_inItem('l-used', 'Usado em 03/12 às 09h00'), findsOneWidget);
      expect(_inItem('l-used', S.accessLinkUsedWhatsApp('(69) 97777-0009')), findsOneWidget);
      expect(_inItem('l-used', 'WhatsApp: (69) 97777-0009'), findsOneWidget);
      expect(find.byKey(_removeKey), findsOneWidget);
    });

    // REQ-050: canceled, expired and still active links show when they were generated and their status, newest first
    testWidgets('should show the status of the other links', (tester) async {
      final active = _now.subtract(const Duration(hours: 1));
      final revoked = DateTime(2026, 12, 2, 10);
      final expired = DateTime(2026, 12, 1, 10);
      final history = FakeAccessLinkHistoryRepository()
        ..historyResult = Result.success([
          _entry(id: 'l-active', createdAt: active),
          _entry(id: 'l-revoked', createdAt: revoked, revokedAt: DateTime(2026, 12, 2, 11)),
          _entry(id: 'l-expired', createdAt: expired),
        ]);

      await _pumpPage(tester, history);

      final expected = {
        'l-revoked': (revoked, S.accessLinkStatusRevoked),
        'l-expired': (expired, S.accessLinkStatusExpired),
        'l-active': (active, S.accessLinkStatusActive),
      };
      for (final MapEntry(key: id, value: (createdAt, status)) in expected.entries) {
        await tester.ensureVisible(find.byKey(AccessLinkKeys.historyItem(id)));
        expect(_inItem(id, S.accessLinkIssuedOn(Fmt.dateTime(createdAt.toLocal()))), findsOneWidget);
        expect(_inItem(id, status), findsOneWidget);
        expect(find.byKey(AccessLinkKeys.removeAccessButton(id)), findsNothing);
      }
      double top(String id) => tester.getTopLeft(find.byKey(AccessLinkKeys.historyItem(id))).dy;
      expect(top('l-active'), lessThan(top('l-revoked')));
      expect(top('l-revoked'), lessThan(top('l-expired')));
      expect(findButtonLabel('Tirar acesso'), findsNothing);
    });

    // REQ-050: a used link that no longer holds the access shows the use without "Tirar acesso"
    testWidgets('should not offer to remove an access the link no longer holds', (tester) async {
      final history = FakeAccessLinkHistoryRepository()
        ..historyResult = Result.success([_usedEntry(holdsAccess: false)]);

      await _pumpPage(tester, history);

      expect(find.byKey(AccessLinkKeys.historyItem('l-used')), findsOneWidget);
      expect(find.byKey(_removeKey), findsNothing);
    });

    // REQ-050: a member without previous links has no section
    testWidgets('should hide the section when there are no links', (tester) async {
      await _pumpPage(tester, FakeAccessLinkHistoryRepository());

      expect(find.byKey(AccessLinkKeys.historySection), findsNothing);
      expect(find.text('Links anteriores'), findsNothing);
    });

    // REQ-050: the link just generated stays only in its card, not in the previous links
    testWidgets('should not repeat the issued link in the section', (tester) async {
      final history = FakeAccessLinkHistoryRepository();
      await _pumpPage(tester, history);
      history.historyResult = Result.success([
        _entry(id: 'l1', createdAt: DateTime.utc(2026, 12, 3, 13)),
        _usedEntry(),
      ]);

      await _tap(tester, AccessLinkKeys.issueButton);

      expect(history.requested, ['m-joao', 'm-joao']);
      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.historyItem('l-used')), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.historyItem('l1')), findsNothing);
    });

    // REQ-050: the board removes this access and confirms: 0 sign-ins with (69) 97777-0009
    testWidgets('should remove the access after confirming', (tester) async {
      final history = _historyWithUsedLink();
      await _pumpPage(tester, history);
      expect(
        find.descendant(of: find.byKey(_removeKey), matching: findButtonLabel('Tirar acesso'), matchRoot: true),
        findsOneWidget,
      );

      await _tap(tester, _removeKey);

      expect(_inDialog(find.text(S.removeAccessConfirmTitle)), findsOneWidget);
      expect(_inDialog(find.text(S.removeAccessConfirmMessage('(69) 97777-0009'))), findsOneWidget);
      expect(history.removed, isEmpty);

      history.historyResult = Result.success([_usedEntry(holdsAccess: false)]);
      await _confirm(tester);

      expect(history.removed, ['l-used']);
      expect(history.requested, ['m-joao', 'm-joao']);
      expect(find.text(S.accessRemoved), findsOneWidget);
      expect(find.byKey(_removeKey), findsNothing);
      expect(find.byKey(AccessLinkKeys.historyItem('l-used')), findsOneWidget);
    });

    // REQ-050: the board does not confirm: the access is kept
    testWidgets('should keep the access when not confirmed', (tester) async {
      final history = _historyWithUsedLink();
      await _pumpPage(tester, history);
      await _tap(tester, _removeKey);

      await tester.tap(_inDialog(find.text(S.back)));
      await tester.pumpAndSettle();

      expect(history.removed, isEmpty);
      expect(find.byKey(_removeKey), findsOneWidget);
    });

    // REQ-050: the board taps "Tirar acesso" twice: the access is removed once
    testWidgets('should remove once when tapped twice', (tester) async {
      final history = _historyWithUsedLink()..held = Completer<Result<AccessRemovalOutcome>>();
      await _pumpPage(tester, history);
      await _tap(tester, _removeKey);
      await tester.tap(_inDialog(find.text(S.removeAccess)));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.byKey(_removeKey), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));

      expect(confirmDialogFinder, findsNothing);
      expect(history.removed, ['l-used']);
      expect(
        find.descendant(of: find.byKey(_removeKey), matching: findButtonLabel('Tirando...'), matchRoot: true),
        findsOneWidget,
      );
      expect(_button(tester, _removeKey).enabled, isFalse);
      expect(_button(tester, AccessLinkKeys.issueButton).enabled, isFalse);

      history.held!.complete(const Result.success(AccessRemovalOutcome.removed));
      await tester.pumpAndSettle();

      expect(_button(tester, AccessLinkKeys.issueButton).enabled, isTrue);
    });

    // REQ-050: the board sends João a new link after removing the access: 1 active link of João
    testWidgets('should issue a new link after removing the access', (tester) async {
      final history = _historyWithUsedLink();
      final links = FakeAccessLinkRepository();
      await _pumpPage(tester, history, links: links);
      await _tap(tester, _removeKey);
      history.historyResult = Result.success([_usedEntry(holdsAccess: false)]);
      await _confirm(tester);

      await _tap(tester, AccessLinkKeys.issueButton);

      expect(links.issued, ['m-joao']);
      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
    });

    // REQ-050: the access was removed or replaced in the meantime: the list is read again and the board is told
    testWidgets('should show that the access was already removed', (tester) async {
      final history = _historyWithUsedLink()..removeResult = const Result.success(AccessRemovalOutcome.noAccess);
      await _pumpPage(tester, history);
      await _tap(tester, _removeKey);
      history.historyResult = Result.success([_usedEntry(holdsAccess: false)]);

      await _confirm(tester);

      expect(find.text(S.accessAlreadyRemoved), findsOneWidget);
      expect(history.requested, ['m-joao', 'm-joao']);
      expect(find.byKey(_removeKey), findsNothing);
    });

    // REQ-050: without internet the access is not removed and the board can try again
    testWidgets('should keep the list when removing fails', (tester) async {
      final history = _historyWithUsedLink()..removeResult = const Result.failure(NetworkFailure());
      await _pumpPage(tester, history);
      await _tap(tester, _removeKey);

      await _confirm(tester);

      expect(history.removed, ['l-used']);
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.historyItem('l-used')), findsOneWidget);
      expect(_button(tester, _removeKey).enabled, isTrue);
    });

    // REQ-050: an account that cannot remove the access sees the refusal and the list stays
    testWidgets('should show the refusal when the board cannot remove', (tester) async {
      final history = _historyWithUsedLink()..removeResult = const Result.failure(PermissionDenied());
      await _pumpPage(tester, history);
      await _tap(tester, _removeKey);

      await _confirm(tester);

      expect(find.text(const PermissionDenied().message), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.historyItem('l-used')), findsOneWidget);
    });

    // REQ-050: when the previous links fail to load the board can try again
    testWidgets('should offer to try again when the list fails', (tester) async {
      final history = FakeAccessLinkHistoryRepository()..historyResult = const Result.failure(NetworkFailure());
      await _pumpPage(tester, history);

      expect(find.byKey(AccessLinkKeys.historyFailed), findsOneWidget);
      expect(find.text(S.accessLinkHistoryFailed), findsOneWidget);
      expect(find.text(const NetworkFailure().message), findsNothing);
      expect(
        find.descendant(of: find.byKey(AccessLinkKeys.historyRetry), matching: find.text(S.tryAgain)),
        findsOneWidget,
      );

      history.historyResult = Result.success([_usedEntry()]);
      await _tap(tester, AccessLinkKeys.historyRetry);

      expect(history.requested, ['m-joao', 'm-joao']);
      expect(find.byKey(AccessLinkKeys.historyFailed), findsNothing);
      expect(find.byKey(AccessLinkKeys.historyItem('l-used')), findsOneWidget);
    });

    // REQ-050: while the previous links are loading nothing is shown in their place
    testWidgets('should show nothing while the list is loading', (tester) async {
      final history = _PendingHistoryRepository();

      await _pumpPage(tester, history);

      expect(history.requested, ['m-joao']);
      expect(find.byKey(AccessLinkKeys.issueButton), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.historySection), findsNothing);
      expect(find.byKey(AccessLinkKeys.historyFailed), findsNothing);
    });

    // REQ-050: with reduced motion the used link is shown without animation
    testWidgets('should show the section without motion when reduced', (tester) async {
      await _pumpPage(tester, _historyWithUsedLink(), reduceMotion: true);

      expect(find.byKey(AccessLinkKeys.historySection), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.historyItem('l-used')).hitTestable(), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
