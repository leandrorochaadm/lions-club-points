import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/whatsapp_chat.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/board_contact_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/pending_wait_notice.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton;

import '../../../../helpers/board_contact_fakes.dart';
import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _activityName = 'Reunião ordinária';
const _talkToBoard = 'Falar com a Diretoria';

const _carlos = BoardContact(memberId: 'carlos', fullName: 'Carlos', role: ClubRole.president, whatsApp: '69955594001');
const _ana = BoardContact(memberId: 'ana', fullName: 'Ana', role: ClubRole.secretary, whatsApp: '69955594002');

const _messageToCarlos =
    'Oi, Carlos! Aqui é o João Silva. Marquei presença em Reunião ordinária de 05/08 e ela ainda está esperando '
    'aprovação. Quando puder, dá uma olhadinha? Obrigado!';

// Marked on 05/08 at 10h on the São Paulo clock (UTC-3).
final _markedOnAugust5th = DateTime.utc(2026, 8, 5, 13);

// Noon on the São Paulo clock (UTC-3).
final _onAugust7th = DateTime.utc(2026, 8, 7, 15);
final _onAugust8th = DateTime.utc(2026, 8, 8, 15);
final _onAugust9th = DateTime.utc(2026, 8, 9, 15);
final _onAugust15th = DateTime.utc(2026, 8, 15, 15);

Attendance _joaoAttendance({AttendanceStatus status = AttendanceStatus.pending}) => Attendance(
  id: 'att-1',
  activityId: 'act-1',
  memberId: 'joao',
  day: DateTime(2026, 8, 5),
  status: status,
  activityName: _activityName,
  createdAt: _markedOnAugust5th,
);

final _joaoAccess = MemberAccess(
  id: 'access-joao',
  clubId: 'club-1',
  memberId: 'joao',
  whatsApp: '69999990004',
  createdAt: DateTime.utc(2026, 1, 10),
  memberName: 'João Silva',
);

class _Harness {
  _Harness({List<BoardContact> contacts = const []}) {
    board.contacts = contacts;
  }

  final FakeBoardContactRepository board = FakeBoardContactRepository();
  final List<Uri> opened = [];

  ProviderContainer container(DateTime now) => ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      boardContactRepositoryProvider.overrideWithValue(board),
      memberAccessRepositoryProvider.overrideWithValue(
        FakeMemberAccessRepository()..mineResult = Result.success(_joaoAccess),
      ),
      nowProvider.overrideWithValue(now),
      urlOpenerProvider.overrideWithValue((url) async {
        opened.add(url);
        return true;
      }),
    ],
  );
}

Future<void> _pump(WidgetTester tester, _Harness harness, {required DateTime now, Attendance? attendance}) async {
  await pumpApp(
    tester,
    Scaffold(
      body: PendingWaitNotice(attendance: attendance ?? _joaoAttendance(), activityName: _activityName),
    ),
    container: harness.container(now),
  );
  await tester.pumpAndSettle();
}

Finder get _notice => find.byKey(GamificationKeys.pendingWait('att-1'));
Finder get _button => find.byKey(GamificationKeys.talkToBoard('att-1'));
Finder get _sheet => find.byType(BottomSheet);

Future<void> _tapTalkToBoard(WidgetTester tester) async {
  await tester.tap(_button);
  await tester.pumpAndSettle();
}

void main() {
  group('PendingWaitNotice', () {
    // REQ-086: João's attendance pending for 2 days (marked on 05/08, today 07/08): 0 notices
    testWidgets('should not show the notice after 2 days of wait', (tester) async {
      final harness = _Harness(contacts: [_carlos, _ana]);
      await _pump(tester, harness, now: _onAugust7th);

      expect(_notice, findsNothing);
      expect(find.textContaining('espera a aprovação'), findsNothing);
      expect(_button, findsNothing);
    });

    // REQ-086: João's attendance pending for 3 days (marked on 05/08, today 08/08): 1 notice "Sua presença espera a
    // aprovação há 3 dias", 1 button
    testWidgets('should show the notice and the button after 3 days of wait', (tester) async {
      final harness = _Harness(contacts: [_carlos, _ana]);
      await _pump(tester, harness, now: _onAugust8th);

      expect(_notice, findsOneWidget);
      expect(find.text('Sua presença espera a aprovação há 3 dias'), findsOneWidget);
      expect(find.text(S.pendingWait(3)), findsOneWidget);
      expect(_button, findsOneWidget);
      expect(find.widgetWithText(AppButton, _talkToBoard), findsOneWidget);
      expect(S.talkToBoard, _talkToBoard);
    });

    // REQ-086: João's attendance pending for 4 days (marked on 05/08, today 09/08): "Sua presença espera a aprovação
    // há 4 dias"
    testWidgets('should count 4 days of wait on 08/09', (tester) async {
      final harness = _Harness(contacts: [_carlos, _ana]);
      await _pump(tester, harness, now: _onAugust9th);

      expect(find.text('Sua presença espera a aprovação há 4 dias'), findsOneWidget);
      expect(_button, findsOneWidget);
    });

    // REQ-086: approved attendance, marked 10 days ago: 0 notices
    testWidgets('should not show the notice for an approved attendance', (tester) async {
      final harness = _Harness(contacts: [_carlos, _ana]);
      await _pump(
        tester,
        harness,
        now: _onAugust15th,
        attendance: _joaoAttendance(status: AttendanceStatus.approved),
      );

      expect(_notice, findsNothing);
      expect(find.textContaining('espera a aprovação'), findsNothing);
      expect(_button, findsNothing);
      // Without the notice, the board is not even asked for.
      expect(harness.board.calls, 0);
    });

    // REQ-086: the notice is part of the card, so opening the screen does not read it out loud
    testWidgets('should not be a live region', (tester) async {
      final harness = _Harness(contacts: [_carlos, _ana]);
      await _pump(tester, harness, now: _onAugust8th);

      expect(_notice, findsOneWidget);
      expect(
        find.descendant(
          of: _notice,
          matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.liveRegion == true),
          matchRoot: true,
        ),
        findsNothing,
      );
    });

    // REQ-086: João taps "Falar com a Diretoria", president Carlos and secretary Ana with WhatsApp: 2 options; he picks
    // Carlos and the chat opens with "Oi, Carlos! Aqui é o João Silva. Marquei presença em Reunião ordinária de 05/08 e
    // ela ainda está esperando aprovação. Quando puder, dá uma olhadinha? Obrigado!"
    testWidgets('should offer 2 options and open the chat with Carlos with the ready message', (tester) async {
      final harness = _Harness(contacts: [_carlos, _ana]);
      await _pump(tester, harness, now: _onAugust8th);

      await _tapTalkToBoard(tester);

      expect(find.byKey(GamificationKeys.boardContactOption('carlos')), findsOneWidget);
      expect(find.byKey(GamificationKeys.boardContactOption('ana')), findsOneWidget);
      expect(harness.opened, isEmpty);

      await tester.tap(find.byKey(GamificationKeys.boardContactOption('carlos')));
      await tester.pumpAndSettle();

      expect(harness.opened, [WhatsAppChat.uriFor('69955594001', text: _messageToCarlos)]);
      expect(_sheet, findsNothing);
    });

    // REQ-086: only president Carlos with WhatsApp: 0 options, chat with Carlos opened right away
    testWidgets('should open the chat with Carlos right away when only he has WhatsApp', (tester) async {
      final harness = _Harness(contacts: [_carlos]);
      await _pump(tester, harness, now: _onAugust8th);

      await _tapTalkToBoard(tester);

      expect(find.byKey(GamificationKeys.boardContactOption('carlos')), findsNothing);
      expect(harness.opened, [WhatsAppChat.uriFor('69955594001', text: _messageToCarlos)]);
    });

    // REQ-086: nobody of the board with WhatsApp: 1 notice, 0 buttons
    testWidgets('should show only the notice when nobody of the board has WhatsApp', (tester) async {
      final harness = _Harness();
      await _pump(tester, harness, now: _onAugust8th);

      expect(_notice, findsOneWidget);
      expect(find.text('Sua presença espera a aprovação há 3 dias'), findsOneWidget);
      expect(_button, findsNothing);
      expect(find.text(_talkToBoard), findsNothing);
      expect(find.byType(AppButton), findsNothing);
    });

    // REQ-086: João taps "Falar com a Diretoria", president and secretary with WhatsApp: 1 bottom sheet with 2 options
    testWidgets('should show the choice in 1 bottom sheet with 2 options', (tester) async {
      final harness = _Harness(contacts: [presidentContact, secretaryContact]);
      await _pump(tester, harness, now: _onAugust8th);

      await _tapTalkToBoard(tester);

      expect(_sheet, findsOneWidget);
      final options = find.descendant(
        of: _sheet,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget.key == GamificationKeys.boardContactOption(presidentContact.memberId) ||
              widget.key == GamificationKeys.boardContactOption(secretaryContact.memberId),
        ),
      );
      expect(options, findsNWidgets(2));
    });

    // REQ-086: only the president with WhatsApp: 0 bottom sheets
    testWidgets('should not show a bottom sheet when only the president has WhatsApp', (tester) async {
      final harness = _Harness(contacts: [presidentContact]);
      await _pump(tester, harness, now: _onAugust8th);

      await _tapTalkToBoard(tester);

      expect(_sheet, findsNothing);
      expect(harness.opened, hasLength(1));
      expect(harness.opened.single.path, '/55${presidentContact.whatsApp}');
    });

    // REQ-086: the chat cannot open: the member sees a simple notice instead of an error
    group('should tell the member when WhatsApp does not open', () {
      final cases = <String, bool Function()>{
        'the opener answers false': () => false,
        'the opener throws': () => throw PlatformException(code: 'open_failed'),
      };

      for (final MapEntry(key: name, value: answer) in cases.entries) {
        testWidgets(name, (tester) async {
          final harness = _Harness(contacts: [_carlos]);
          final container = ProviderContainer(
            retry: (_, _) => null,
            overrides: [
              boardContactRepositoryProvider.overrideWithValue(harness.board),
              memberAccessRepositoryProvider.overrideWithValue(
                FakeMemberAccessRepository()..mineResult = Result.success(_joaoAccess),
              ),
              nowProvider.overrideWithValue(_onAugust8th),
              urlOpenerProvider.overrideWithValue((url) async => answer()),
            ],
          );
          await pumpApp(
            tester,
            Scaffold(
              body: PendingWaitNotice(attendance: _joaoAttendance(), activityName: _activityName),
            ),
            container: container,
          );
          await tester.pumpAndSettle();

          await _tapTalkToBoard(tester);

          expect(inToast(find.text(S.talkToBoardFailed)), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}
