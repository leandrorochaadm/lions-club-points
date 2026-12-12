import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/whatsapp_chat.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/board_contact_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/board_contact_fakes.dart';
import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _attendanceId = 'att-1';

const _carlos = BoardContact(memberId: 'carlos', fullName: 'Carlos', role: ClubRole.president, whatsApp: '69955594001');
const _ana = BoardContact(memberId: 'ana', fullName: 'Ana', role: ClubRole.secretary, whatsApp: '69955594002');

const _messageToCarlos =
    'Oi, Carlos! Aqui é o João Silva. Marquei presença em Reunião ordinária de 05/08 e ela ainda está esperando '
    'aprovação. Quando puder, dá uma olhadinha? Obrigado!';

final _august5th = DateTime(2026, 8, 5);

// Marked on 05/08 at 10h on the São Paulo clock (UTC-3).
final _markedOnAugust5th = DateTime.utc(2026, 8, 5, 13);

// Noon on the São Paulo clock (UTC-3).
final _onAugust8th = DateTime.utc(2026, 8, 8, 15);
final _onAugust15th = DateTime.utc(2026, 8, 15, 15);

final _joaoAccess = MemberAccess(
  id: 'access-joao',
  clubId: 'club-1',
  memberId: 'joao',
  whatsApp: '69999990004',
  createdAt: DateTime.utc(2026, 1, 10),
  memberName: 'João Silva',
);

MemberActivity _meeting(AttendanceStatus status) => MemberActivity(
  activity: Activity(
    id: 'a1',
    clubId: 'club-1',
    activityTypeId: '',
    typeName: 'Reunião',
    name: 'Reunião ordinária',
    startDate: _august5th,
    endDate: _august5th,
    points: 10,
  ),
  attendances: [
    Attendance(
      id: _attendanceId,
      activityId: 'a1',
      memberId: 'joao',
      day: _august5th,
      status: status,
      createdAt: _markedOnAugust5th,
    ),
  ],
);

Future<List<Uri>> _pumpPage(
  WidgetTester tester, {
  required AttendanceStatus status,
  required DateTime now,
  List<BoardContact> contacts = const [_carlos, _ana],
}) async {
  final opened = <Uri>[];
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      memberActivityRepositoryProvider.overrideWithValue(
        FakeMemberActivityRepository()..activities = [_meeting(status)],
      ),
      memberAttendanceRepositoryProvider.overrideWithValue(FakeMemberAttendanceRepository()),
      boardContactRepositoryProvider.overrideWithValue(FakeBoardContactRepository()..contacts = contacts),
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
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: container,
    size: const Size(360, 1200),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
  return opened;
}

Finder _inStatus(Finder finder) =>
    find.descendant(of: find.byKey(MemberActivitiesKeys.status('a1', _august5th)), matching: finder);

void main() {
  // REQ-086: João's attendance pending for 3 days (marked on 05/08, today 08/08): 1 notice "Sua presença espera a
  // aprovação há 3 dias", 1 button — on the activity
  testWidgets('should show the wait notice and the button next to the pending day of the activity', (tester) async {
    await _pumpPage(tester, status: AttendanceStatus.pending, now: _onAugust8th);

    expect(_inStatus(find.byKey(GamificationKeys.pendingWait(_attendanceId))), findsOneWidget);
    expect(_inStatus(find.text('Sua presença espera a aprovação há 3 dias')), findsOneWidget);
    expect(_inStatus(find.byKey(GamificationKeys.talkToBoard(_attendanceId))), findsOneWidget);
    expect(find.text('Falar com a Diretoria'), findsOneWidget);
    // The pending day keeps its status and its undo button.
    expect(_inStatus(find.text('pendente')), findsOneWidget);
    expect(find.byKey(MemberActivitiesKeys.undoButton('a1', _august5th)), findsOneWidget);
  });

  // REQ-086: approved attendance, marked 10 days ago: 0 notices — on the activity
  testWidgets('should not show the wait notice next to an approved day', (tester) async {
    await _pumpPage(tester, status: AttendanceStatus.approved, now: _onAugust15th);

    expect(find.byKey(GamificationKeys.pendingWait(_attendanceId)), findsNothing);
    expect(find.textContaining('espera a aprovação'), findsNothing);
    expect(find.text('Falar com a Diretoria'), findsNothing);
  });

  // REQ-086: João taps "Falar com a Diretoria", president Carlos and secretary Ana with WhatsApp: 2 options; he picks
  // Carlos and the chat opens with "Oi, Carlos! Aqui é o João Silva. Marquei presença em Reunião ordinária de 05/08 e
  // ela ainda está esperando aprovação. Quando puder, dá uma olhadinha? Obrigado!" — from the activity
  testWidgets('should open the chat with Carlos with the name of the activity', (tester) async {
    final opened = await _pumpPage(tester, status: AttendanceStatus.pending, now: _onAugust8th);

    await tester.tap(find.byKey(GamificationKeys.talkToBoard(_attendanceId)));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byKey(GamificationKeys.boardContactOption('ana')), findsOneWidget);

    await tester.tap(find.byKey(GamificationKeys.boardContactOption('carlos')));
    await tester.pumpAndSettle();

    expect(opened, [WhatsAppChat.uriFor('69955594001', text: _messageToCarlos)]);
  });

  // REQ-086: nobody of the board with WhatsApp: 1 notice, 0 buttons — on the activity
  testWidgets('should show only the notice on the activity when nobody of the board has WhatsApp', (tester) async {
    await _pumpPage(tester, status: AttendanceStatus.pending, now: _onAugust8th, contacts: const []);

    expect(find.text('Sua presença espera a aprovação há 3 dias'), findsOneWidget);
    expect(find.byKey(GamificationKeys.talkToBoard(_attendanceId)), findsNothing);
    expect(find.text('Falar com a Diretoria'), findsNothing);
  });
}
