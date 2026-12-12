import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/phone_call.dart';
import 'package:lions_club_points/core/utils/whatsapp_chat.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_result_page.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/poll_response_fakes.dart';
import '../../../../helpers/poll_result_fakes.dart';
import '../../../../helpers/pump_app.dart';

final DateTime _day21 = DateTime(2026, 12, 21);
final DateTime _day22 = DateTime(2026, 12, 22);

PollResultEntry _entry(String memberId, String fullName, Map<DateTime, PollChoice> choices, {int guestCount = 0}) =>
    PollResultEntry(
      memberId: memberId,
      fullName: fullName,
      response: PollResponse(memberId: memberId, choices: choices, guestCount: guestCount),
    );

/// A member who has not answered yet; [whatsApp] is `null` when the member has no Access.
PollResultEntry _pending(String memberId, String fullName, {String? whatsApp}) =>
    PollResultEntry(memberId: memberId, fullName: fullName, response: null, whatsApp: whatsApp);

ProviderContainer _container(
  FakePollResultRepository results, {
  Future<Activity> Function()? activity,
  UrlOpener? opener,
}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    pollResultRepositoryProvider.overrideWithValue(results),
    activityByIdProvider('a1').overrideWith((ref) => activity?.call() ?? Future.value(dinnerActivity())),
    urlOpenerProvider.overrideWithValue(opener ?? (url) async => true),
  ],
);

FakePollResultRepository _answers(List<PollResultEntry> entries) =>
    FakePollResultRepository()..ofActivityResult = Result.success(entries);

Future<void> _pumpPage(WidgetTester tester, ProviderContainer container) async {
  await pumpApp(tester, const ActivityPollResultPage(activityId: 'a1'), container: container);
  await tester.pumpAndSettle();
}

/// The key may sit on the text itself or on a widget around it.
Finder _inKey(Key key, String text) => find.descendant(of: find.byKey(key), matching: find.text(text), matchRoot: true);

Finder _onDay(DateTime day, String text) => _inKey(ActivityPollResultKeys.day(day), text);

/// The result is a scrolling list: brings [finder] into view before checking or tapping it.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
}

Future<void> _tapButton(WidgetTester tester, Key key) async {
  await _scrollTo(tester, find.byKey(key));
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Carlos has not answered and has an Access with (69) 99999-0004; João has answered.
FakePollResultRepository _carlosPending() => _answers([
  _entry('joao', 'João Silva', {dinnerDay: PollChoice.going}),
  _pending('carlos', 'Carlos Menezes', whatsApp: '69999990004'),
]);

void main() {
  // REQ-067: at the dinner of 20/12, João goes and brings 2 guests: total of people is 3
  testWidgets('should show the total of people of a single-day dinner', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
        ]),
      ),
    );

    expect(find.byKey(ActivityPollResultKeys.page), findsOneWidget);
    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
    expect(_onDay(dinnerDay, 'João Silva — vai'), findsOneWidget);
  });

  // REQ-067: in the campaign of 20 to 22/12, João brings 2 and marks "going" on 21 and 22: total 3,
  // days 21 and 22 show "João Silva — vai" and day 20 shows "João Silva — não vai"
  testWidgets('should count the campaign people once and list João on each day', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {
            dinnerDay: PollChoice.notGoing,
            _day21: PollChoice.going,
            _day22: PollChoice.going,
          }, guestCount: 2),
        ]),
        activity: () async => dinnerActivity(endDate: _day22),
      ),
    );

    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
    expect(_onDay(dinnerDay, 'João Silva — não vai'), findsOneWidget);
    expect(_onDay(dinnerDay, 'João Silva — vai'), findsNothing);
    expect(_onDay(_day21, 'João Silva — vai'), findsOneWidget);
    expect(_onDay(_day22, 'João Silva — vai'), findsOneWidget);
    expect(_onDay(_day21, 'João Silva — não vai'), findsNothing);
    expect(_onDay(_day22, 'João Silva — não vai'), findsNothing);
  });

  // REQ-067: at the dinner of 20/12, João goes and brings 2 and Maria does not go: total 3
  testWidgets('should not count who is not going in the total', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
          _entry('m2', 'Maria Souza', {dinnerDay: PollChoice.notGoing}),
        ]),
      ),
    );

    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
    expect(_onDay(dinnerDay, 'João Silva — vai'), findsOneWidget);
    expect(_onDay(dinnerDay, 'Maria Souza — não vai'), findsOneWidget);
  });

  // REQ-067: the lists of each day are in alphabetical order
  testWidgets('should list the members of a day in alphabetical order', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m3', 'Pedro Alves', {dinnerDay: PollChoice.going}),
          _entry('m1', 'Ana Lima', {dinnerDay: PollChoice.going}),
          _entry('m4', 'Zélia Rocha', {dinnerDay: PollChoice.notGoing}),
          _entry('m2', 'Bruno Costa', {dinnerDay: PollChoice.notGoing}),
        ]),
      ),
    );

    double top(String text) => tester.getTopLeft(_onDay(dinnerDay, text)).dy;
    expect(top('Ana Lima — vai'), lessThan(top('Pedro Alves — vai')));
    expect(top('Bruno Costa — não vai'), lessThan(top('Zélia Rocha — não vai')));
  });

  // REQ-067: the campaign shows one section per day, from the first to the last day
  testWidgets('should show one section per day of the campaign in order', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {_day21: PollChoice.going}),
        ]),
        activity: () async => dinnerActivity(endDate: _day22),
      ),
    );

    final days = [dinnerDay, _day21, _day22];
    for (final day in days) {
      expect(find.byKey(ActivityPollResultKeys.day(day)), findsOneWidget);
    }
    double top(DateTime day) => tester.getTopLeft(find.byKey(ActivityPollResultKeys.day(day))).dy;
    expect(top(dinnerDay), lessThan(top(_day21)));
    expect(top(_day21), lessThan(top(_day22)));
  });

  // REQ-067: there is no count of people per day, only the total of the whole event
  testWidgets('should not show a count of people per day', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.notGoing, _day21: PollChoice.going}, guestCount: 2),
        ]),
        activity: () async => dinnerActivity(endDate: _day22),
      ),
    );

    expect(find.textContaining('Total'), findsOneWidget);
    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
  });

  // REQ-067: while the result loads there is neither a total nor a day section
  testWidgets('should show loading while the activity is held', (tester) async {
    final held = Completer<Activity>();
    await pumpApp(
      tester,
      const ActivityPollResultPage(activityId: 'a1'),
      container: _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
        ]),
        activity: () => held.future,
      ),
    );
    await tester.pump();

    expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
    expect(find.byKey(ActivityPollResultKeys.total), findsNothing);
    expect(find.byKey(ActivityPollResultKeys.day(dinnerDay)), findsNothing);

    held.complete(dinnerActivity());
    await tester.pumpAndSettle();

    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
  });

  // REQ-067: the answers fail to load without internet: the error is shown and trying again asks for them again
  testWidgets('should retry loading the result after a failure', (tester) async {
    final results = FakePollResultRepository()..ofActivityResult = const Result.failure(NetworkFailure());
    await _pumpPage(tester, _container(results));

    expect(find.byKey(AsyncViewKeys.error), findsOneWidget);
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(find.byKey(ActivityPollResultKeys.total), findsNothing);
    expect(results.lookedUp, ['a1']);

    results.ofActivityResult = Result.success([
      _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
    ]);
    await tester.tap(find.byKey(StateViewsKeys.retry));
    await tester.pumpAndSettle();

    expect(results.lookedUp, ['a1', 'a1']);
    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
  });

  // REQ-067: the total enters with the staggered effect
  testWidgets('should stagger the entrance of the total', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
        ]),
      ),
    );

    expect(
      find.ancestor(
        of: find.byKey(ActivityPollResultKeys.total),
        matching: find.byType(StaggeredEntrance),
        matchRoot: true,
      ),
      findsOneWidget,
    );
  });

  // REQ-067: with reduced motion the total shows without entrance animations
  testWidgets('should show the total with animations disabled', (tester) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: const ActivityPollResultPage(activityId: 'a1'),
        ),
      ),
      container: _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
        ]),
      ),
    );
    // One frame delivers the data: nothing may still be moving after it.
    await tester.pump();

    expect(find.text('Total de pessoas: 3'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  group('without response', () {
    // REQ-068: on 19/12, Carlos has not answered and has an Access with (69) 99999-0004: 1 name with 2 buttons
    testWidgets('should list Carlos with the buttons to call and to open WhatsApp', (tester) async {
      await _pumpPage(tester, _container(_carlosPending()));
      await _scrollTo(tester, find.byKey(ActivityPollResultKeys.noResponse('carlos')));

      expect(find.text(S.pollNoResponse), findsOneWidget);
      expect(_inKey(ActivityPollResultKeys.noResponse('carlos'), 'Carlos Menezes'), findsOneWidget);
      expect(find.byKey(ActivityPollResultKeys.noResponse('joao')), findsNothing);
      expect(_inKey(ActivityPollResultKeys.call('carlos'), S.callMember), findsOneWidget);
      expect(_inKey(ActivityPollResultKeys.whatsApp('carlos'), S.whatsApp), findsOneWidget);
      expect(find.byKey(ActivityPollResultKeys.allResponded), findsNothing);
      expect(find.text(S.pollAllResponded), findsNothing);
    });

    // REQ-068: Carlos has an Access with (69) 99999-0004: "Ligar" opens the call to his number
    testWidgets('should open the call to Carlos', (tester) async {
      final opened = <Uri>[];
      await _pumpPage(
        tester,
        _container(
          _carlosPending(),
          opener: (url) async {
            opened.add(url);
            return true;
          },
        ),
      );

      await _tapButton(tester, ActivityPollResultKeys.call('carlos'));

      expect(opened, [PhoneCall.uriFor('69999990004')]);
      expect(opened.single.toString(), 'tel:+5569999990004');
      expect(toastFinder, findsNothing);
    });

    // REQ-068: Carlos has an Access with (69) 99999-0004: "WhatsApp" opens the chat with his number
    testWidgets('should open the WhatsApp chat with Carlos', (tester) async {
      final opened = <Uri>[];
      await _pumpPage(
        tester,
        _container(
          _carlosPending(),
          opener: (url) async {
            opened.add(url);
            return true;
          },
        ),
      );

      await _tapButton(tester, ActivityPollResultKeys.whatsApp('carlos'));

      expect(opened, [WhatsAppChat.uriFor('69999990004')]);
      expect(opened.single.toString(), 'https://wa.me/5569999990004');
      expect(toastFinder, findsNothing);
    });

    // REQ-068: Antônio has no phone and no Access: 1 name with 0 buttons
    testWidgets('should list Antônio only by name, without buttons', (tester) async {
      await _pumpPage(
        tester,
        _container(
          _answers([
            _entry('joao', 'João Silva', {dinnerDay: PollChoice.going}),
            _pending('antonio', 'Antônio Pereira'),
          ]),
        ),
      );
      await _scrollTo(tester, find.byKey(ActivityPollResultKeys.noResponse('antonio')));

      expect(_inKey(ActivityPollResultKeys.noResponse('antonio'), 'Antônio Pereira'), findsOneWidget);
      expect(find.byKey(ActivityPollResultKeys.call('antonio')), findsNothing);
      expect(find.byKey(ActivityPollResultKeys.whatsApp('antonio')), findsNothing);
      expect(find.text(S.callMember), findsNothing);
      expect(find.byKey(ActivityPollResultKeys.allResponded), findsNothing);
    });

    // REQ-068: all 30 members answered: 0 names, "Todos responderam."
    testWidgets('should say that everybody answered when all 30 members answered', (tester) async {
      final ids = [for (var i = 1; i <= 30; i++) 'm${i.toString().padLeft(2, '0')}'];
      await _pumpPage(
        tester,
        _container(
          _answers([
            for (final id in ids) _entry(id, 'Associado $id', {dinnerDay: PollChoice.notGoing}),
          ]),
        ),
      );
      await _scrollTo(tester, find.byKey(ActivityPollResultKeys.allResponded));

      expect(_inKey(ActivityPollResultKeys.allResponded, S.pollAllResponded), findsOneWidget);
      expect(S.pollAllResponded, 'Todos responderam.');
      for (final id in ids) {
        expect(find.byKey(ActivityPollResultKeys.noResponse(id)), findsNothing);
        expect(find.byKey(ActivityPollResultKeys.call(id)), findsNothing);
        expect(find.byKey(ActivityPollResultKeys.whatsApp(id)), findsNothing);
      }
    });

    // REQ-068: the members without response are in alphabetical order
    testWidgets('should list the members without response in alphabetical order', (tester) async {
      await _pumpPage(
        tester,
        _container(
          _answers([
            _pending('carlos', 'Carlos Menezes', whatsApp: '69999990004'),
            _pending('antonio', 'Antônio Pereira'),
          ]),
        ),
      );
      await _scrollTo(tester, find.byKey(ActivityPollResultKeys.noResponse('carlos')));

      double top(String memberId) => tester.getTopLeft(find.byKey(ActivityPollResultKeys.noResponse(memberId))).dy;
      expect(top('antonio'), lessThan(top('carlos')));
    });

    group('should warn when the call does not open', () {
      final openers = <String, UrlOpener>{
        'the opener answers false': (url) async => false,
        'the opener throws': (url) async => throw PlatformException(code: 'open_failed'),
      };

      for (final MapEntry(key: name, value: opener) in openers.entries) {
        testWidgets(name, (tester) async {
          await _pumpPage(tester, _container(_carlosPending(), opener: opener));

          await _tapButton(tester, ActivityPollResultKeys.call('carlos'));

          expect(find.text(S.pollCallFailed), findsOneWidget);
          expect(find.byKey(ActivityPollResultKeys.noResponse('carlos')), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    });

    group('should warn when WhatsApp does not open', () {
      final openers = <String, UrlOpener>{
        'the opener answers false': (url) async => false,
        'the opener throws': (url) async => throw PlatformException(code: 'open_failed'),
      };

      for (final MapEntry(key: name, value: opener) in openers.entries) {
        testWidgets(name, (tester) async {
          await _pumpPage(tester, _container(_carlosPending(), opener: opener));

          await _tapButton(tester, ActivityPollResultKeys.whatsApp('carlos'));

          expect(find.text(S.pollWhatsAppFailed), findsOneWidget);
          expect(find.byKey(ActivityPollResultKeys.noResponse('carlos')), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}
