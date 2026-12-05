import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/whatsapp_share.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_result_page.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';

import '../../../../helpers/poll_response_fakes.dart';
import '../../../../helpers/poll_result_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _activityName = 'Jantar de confraternização';

final _pollLink = Routes.toMemberActivityPollLink(AppConfig.publicHost, 'a1');

final _pollMessage = S.pollShareMessage(_activityName, _pollLink);

ProviderContainer _container({UrlOpener? opener}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    pollResultRepositoryProvider.overrideWithValue(
      FakePollResultRepository()
        ..ofActivityResult = Result.success([
          PollResultEntry(
            memberId: 'joao',
            fullName: 'João Silva',
            response: PollResponse(memberId: 'joao', choices: {dinnerDay: PollChoice.going}, guestCount: 2),
          ),
        ]),
    ),
    activityByIdProvider('a1').overrideWith((ref) async => dinnerActivity()),
    // Never opens anything for real.
    urlOpenerProvider.overrideWithValue(opener ?? (url) async => true),
  ],
);

Future<void> _pumpPage(WidgetTester tester, {UrlOpener? opener}) async {
  await pumpApp(
    tester,
    const ActivityPollResultPage(activityId: 'a1'),
    container: _container(opener: opener),
  );
  await tester.pumpAndSettle();
}

Finder _inKey(Key key, String text) => find.descendant(of: find.byKey(key), matching: find.text(text), matchRoot: true);

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(find.byKey(key), 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Records what is written to the clipboard.
List<String> _interceptClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      copied.add((call.arguments as Map<Object?, Object?>)['text']! as String);
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return copied;
}

void main() {
  group('ActivityPollResultPage share link', () {
    // REQ-070: the board sees "Copiar link" and "Enviar link" on the poll result
    testWidgets('should show the buttons to copy and to send the poll link', (tester) async {
      await _pumpPage(tester);
      await tester.scrollUntilVisible(
        find.byKey(ActivityPollResultKeys.sendLink),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(S.copyLink, 'Copiar link');
      expect(S.sendLink, 'Enviar link');
      expect(_inKey(ActivityPollResultKeys.copyLink, S.copyLink), findsOneWidget);
      expect(_inKey(ActivityPollResultKeys.sendLink, S.sendLink), findsOneWidget);
    });

    // REQ-070: the board taps "Copiar link": 1 link of the poll copied
    testWidgets('should copy one message with the poll link when the board taps Copiar link', (tester) async {
      final copied = _interceptClipboard(tester);
      await _pumpPage(tester);

      await _tap(tester, ActivityPollResultKeys.copyLink);

      expect(copied, [_pollMessage]);
      expect(copied.single, contains(_pollLink));
      expect(copied.single, contains(_activityName));
      expect(find.text(S.pollLinkCopied), findsOneWidget);
    });

    // REQ-070: the board taps "Enviar link" and picks the group of the club: 1 link shared on WhatsApp
    testWidgets('should open WhatsApp once with the poll link when the board taps Enviar link', (tester) async {
      final opened = <Uri>[];
      await _pumpPage(
        tester,
        opener: (url) async {
          opened.add(url);
          return true;
        },
      );

      await _tap(tester, ActivityPollResultKeys.sendLink);

      expect(opened, [WhatsAppShare.uriFor(_pollMessage)]);
      expect(opened.single.queryParameters[WhatsAppShare.textParam], contains(_pollLink));
      expect(find.text(S.pollLinkSendFailed), findsNothing);
    });

    // REQ-070: the message names the event and carries the link the member opens
    test('should build the share message with the event name and the link', () {
      final message = S.pollShareMessage(_activityName, _pollLink);

      expect(message, contains(_activityName));
      expect(message, contains(_pollLink));
    });

    group('should warn when WhatsApp does not open', () {
      final openers = <String, UrlOpener>{
        'the opener answers false': (url) async => false,
        'the opener throws': (url) async => throw PlatformException(code: 'open_failed'),
      };

      for (final MapEntry(key: name, value: opener) in openers.entries) {
        testWidgets(name, (tester) async {
          await _pumpPage(tester, opener: opener);

          await _tap(tester, ActivityPollResultKeys.sendLink);

          expect(find.text(S.pollLinkSendFailed), findsOneWidget);
          expect(find.byKey(ActivityPollResultKeys.page), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    });

    testWidgets('should not open WhatsApp when the board only copies the link', (tester) async {
      _interceptClipboard(tester);
      final opened = <Uri>[];
      await _pumpPage(
        tester,
        opener: (url) async {
          opened.add(url);
          return true;
        },
      );

      await _tap(tester, ActivityPollResultKeys.copyLink);

      expect(opened, isEmpty);
    });
  });
}
