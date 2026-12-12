import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/core/ui/keys/activity_poll_keys.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/member_poll_status.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_deadline_label.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_status_banner.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:tekton_core/tekton_core.dart' show AppTone, AppToneContext, LivePulse, PressScale;

import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/pump_app.dart';

const _cardWidth = 328.0;

/// An instant of December 2026 on the São Paulo clock.
DateTime _december(int day, int hour, [int minute = 0]) =>
    ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, day, hour, minute));

Future<void> _pump(
  WidgetTester tester,
  MemberPollStatus status, {
  String deadlineLabel = '19/12 às 18h00',
  VoidCallback? onTap,
}) async {
  await pumpApp(
    tester,
    Scaffold(
      body: Center(
        child: SizedBox(
          width: _cardWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [PollStatusBanner(status: status, deadlineLabel: deadlineLabel, onTap: onTap ?? () {})],
          ),
        ),
      ),
    ),
    container: ProviderContainer(),
    // The dot of the unanswered banner pulses forever.
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

/// The banner as it shows for [item] at [now], with the deadline on the club clock.
Future<void> _pumpItem(WidgetTester tester, MemberActivity item, DateTime now) =>
    _pump(tester, item.pollStatusAt(now)!, deadlineLabel: item.poll!.deadlineLabel(ClubTimeZone.saoPaulo));

final _banner = find.byKey(PollStatusBannerKeys.banner);
final _label = find.byKey(PollStatusBannerKeys.label);
final _deadline = find.byKey(PollStatusBannerKeys.deadline);

String? _textOf(WidgetTester tester, Finder finder) => tester.widget<Text>(finder).data;

Finder get _icons => find.descendant(of: find.byType(PollStatusBanner), matching: find.byType(Icon));

Set<IconData?> _iconData(WidgetTester tester) => tester.widgetList<Icon>(_icons).map((icon) => icon.icon).toSet();

/// Whether some surface of the banner is painted with the soft background of [tone].
bool _isPaintedWith(WidgetTester tester, AppTone tone) {
  final expected = tester.element(find.byType(PollStatusBanner)).tone(tone).container;
  final surfaces = find.descendant(
    of: find.byType(PollStatusBanner),
    matching: find.byWidgetPredicate((widget) {
      final color = switch (widget) {
        Material(:final color) => color,
        Ink(decoration: BoxDecoration(:final color)) => color,
        DecoratedBox(decoration: BoxDecoration(:final color)) => color,
        DecoratedBox(decoration: ShapeDecoration(:final color)) => color,
        ColoredBox(:final color) => color,
        _ => null,
      };
      return color == expected;
    }),
  );
  return surfaces.evaluate().isNotEmpty;
}

List<Object?> _recordHaptics(WidgetTester tester) {
  final haptics = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return haptics;
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('PollStatusBanner', () {
    // REQ-090 C1: dinner of 12/20, deadline 12/19 at 18:00, no answer from João, at 17:59 of 12/19: 1 banner
    // "Falta responder a enquete", with "Responda até 19/12 às 18h00"
    testWidgets('should ask for the answer, with the deadline below, before the deadline', (tester) async {
      await _pumpItem(tester, dinnerWithPoll, _december(19, 17, 59));

      expect(_banner, findsOneWidget);
      expect(_textOf(tester, _label), 'Falta responder a enquete');
      expect(_textOf(tester, _deadline), 'Responda até 19/12 às 18h00');
      expect(tester.getTopLeft(_deadline).dy, greaterThanOrEqualTo(tester.getBottomLeft(_label).dy));
      expect(_icons, findsAtLeastNWidgets(1));
      expect(_isPaintedWith(tester, AppTone.warning), isTrue);
    });

    // REQ-090 C2: same dinner, no answer from João, at 18:00 of 12/19: 1 banner "Enquete encerrada"
    testWidgets('should show the poll closed, without deadline, at the deadline', (tester) async {
      await _pumpItem(tester, dinnerWithPoll, _december(19, 18));

      expect(_banner, findsOneWidget);
      expect(_textOf(tester, _label), 'Enquete encerrada');
      expect(_deadline, findsNothing);
      expect(find.textContaining('19/12'), findsNothing);
      expect(_icons, findsAtLeastNWidgets(1));
      expect(_isPaintedWith(tester, AppTone.neutral), isTrue);
    });

    // REQ-090 C3: same dinner, no answer from João, at 18:01 of 12/19: 1 banner "Enquete encerrada"
    testWidgets('should show the poll closed after the deadline', (tester) async {
      await _pumpItem(tester, dinnerWithPoll, _december(19, 18, 1));

      expect(_banner, findsOneWidget);
      expect(_textOf(tester, _label), 'Enquete encerrada');
      expect(_deadline, findsNothing);
    });

    // REQ-090 C4: João answered "Vou" on 12/10, at 18:01 of 12/19: 1 banner "Enquete respondida"
    testWidgets('should show the poll answered, without deadline, after the deadline', (tester) async {
      await _pumpItem(tester, answeredDinnerWithPoll, _december(19, 18, 1));

      expect(_banner, findsOneWidget);
      expect(_textOf(tester, _label), 'Enquete respondida');
      expect(_deadline, findsNothing);
      expect(_icons, findsAtLeastNWidgets(1));
      expect(_isPaintedWith(tester, AppTone.success), isTrue);
    });

    // REQ-090 C5: João taps the banner of the dinner of 12/20: opens 1 poll, the one of the dinner of 12/20
    testWidgets('should call onTap once when the banner is tapped', (tester) async {
      var taps = 0;
      await _pump(tester, MemberPollStatus.notAnswered, onTap: () => taps++);

      await tester.tap(_banner);
      await tester.pumpAndSettle();

      expect(taps, 1);
    });

    // REQ-090: the banner opens the poll in every situation
    testWidgets('should be tappable when answered and when closed', (tester) async {
      for (final status in [MemberPollStatus.answered, MemberPollStatus.closed]) {
        var taps = 0;
        await _pump(tester, status, onTap: () => taps++);

        await tester.tap(_banner);
        await tester.pumpAndSettle();

        expect(taps, 1, reason: '$status');
      }
    });

    // REQ-090: each situation has its own icon, so color is not the only sign
    testWidgets('should use a different icon for each situation', (tester) async {
      final icons = <Set<IconData?>>[];
      for (final status in [MemberPollStatus.notAnswered, MemberPollStatus.answered, MemberPollStatus.closed]) {
        await _pump(tester, status);
        icons.add(_iconData(tester));
      }

      expect(icons[0], isNot(equals(icons[1])));
      expect(icons[0], isNot(equals(icons[2])));
      expect(icons[1], isNot(equals(icons[2])));
    });

    // REQ-090: a wide banner, easy to read and to tap
    testWidgets('should fill the card width with a large touch area and readable text', (tester) async {
      for (final status in [MemberPollStatus.notAnswered, MemberPollStatus.answered, MemberPollStatus.closed]) {
        await _pump(tester, status);

        final size = tester.getSize(_banner);
        expect(size.width, _cardWidth, reason: '$status');
        expect(size.height, greaterThanOrEqualTo(48), reason: '$status');

        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: _label, matching: find.byType(RichText)),
        );
        final titleSmall = Theme.of(tester.element(_label)).textTheme.titleSmall!;
        expect(paragraph.text.style!.fontSize, greaterThanOrEqualTo(titleSmall.fontSize!), reason: '$status');
      }
    });

    // REQ-090: the banner answers the touch with a spring and a light vibration
    testWidgets('should give touch feedback', (tester) async {
      final haptics = _recordHaptics(tester);
      await _pump(tester, MemberPollStatus.notAnswered);

      expect(find.descendant(of: find.byType(PollStatusBanner), matching: find.byType(PressScale)), findsOneWidget);

      await tester.tap(_banner);
      await tester.pumpAndSettle();

      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });

    // REQ-090: only the poll that still waits for the answer pulses
    testWidgets('should pulse only while the answer is missing', (tester) async {
      for (final status in [MemberPollStatus.notAnswered, MemberPollStatus.answered, MemberPollStatus.closed]) {
        await _pump(tester, status);

        expect(
          find.byType(LivePulse),
          status == MemberPollStatus.notAnswered ? findsOneWidget : findsNothing,
          reason: '$status',
        );
      }
    });

    // REQ-090: screen readers announce the banner as a button
    testWidgets('should be announced as a button', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, MemberPollStatus.notAnswered);

      expect(
        find.descendant(
          of: find.byType(PollStatusBanner),
          matching: find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.button == true),
        ),
        findsAtLeastNWidgets(1),
      );
      expect(find.bySemanticsLabel(RegExp('Falta responder a enquete')), findsOneWidget);
      semantics.dispose();
    });

    // REQ-090: the change of situation is animated, then only the new sentence stays
    testWidgets('should switch to the answered situation with a transition', (tester) async {
      final status = ValueNotifier(MemberPollStatus.notAnswered);
      addTearDown(status.dispose);
      await pumpApp(
        tester,
        Scaffold(
          body: ValueListenableBuilder(
            valueListenable: status,
            builder: (context, value, _) =>
                PollStatusBanner(status: value, deadlineLabel: '19/12 às 18h00', onTap: () {}),
          ),
        ),
        container: ProviderContainer(),
      );
      // The live dot never settles.
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.descendant(of: find.byType(PollStatusBanner), matching: find.byType(AnimatedSwitcher)),
        findsOneWidget,
      );

      status.value = MemberPollStatus.answered;
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();

      expect(find.text('Enquete respondida'), findsOneWidget);
      expect(find.text('Falta responder a enquete'), findsNothing);
      expect(find.text('Responda até 19/12 às 18h00'), findsNothing);
    });

    // REQ-090: a canceled activity shows the "Cancelado" mark of the list instead of the banner
    testWidgets('should not draw a canceled poll', (tester) async {
      Object? error;
      try {
        await _pump(tester, MemberPollStatus.canceled);
        error = tester.takeException();
      } on AssertionError catch (assertion) {
        error = assertion;
      }

      expect(error, isA<AssertionError>());
    });
  });
}
