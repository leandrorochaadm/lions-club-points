import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/whatsapp_chat.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/my_attendances_page.dart';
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

final _joaoAccess = MemberAccess(
  id: 'access-joao',
  clubId: 'club-1',
  memberId: 'joao',
  whatsApp: '69999990004',
  createdAt: DateTime.utc(2026, 1, 10),
  memberName: 'João Silva',
);

Attendance _attendance(String id, AttendanceStatus status) => Attendance(
  id: id,
  activityId: 'act-$id',
  memberId: 'joao',
  day: DateTime(2026, 8, 5),
  status: status,
  activityName: 'Reunião ordinária',
  points: 10,
  createdAt: _markedOnAugust5th,
);

Future<List<Uri>> _pumpPage(
  WidgetTester tester, {
  required List<Attendance> attendances,
  required DateTime now,
  List<BoardContact> contacts = const [_carlos, _ana],
}) async {
  final opened = <Uri>[];
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      memberAttendanceRepositoryProvider.overrideWithValue(FakeMemberAttendanceRepository()..attendances = attendances),
      memberActivityRepositoryProvider.overrideWithValue(FakeMemberActivityRepository()),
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
    const MyAttendancesPage(),
    container: container,
    size: const Size(360, 1200),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
  return opened;
}

void main() {
  // REQ-086: João's attendance pending for 2 days (marked on 05/08, today 07/08): 0 notices — in my attendances
  testWidgets('should not show the wait notice after 2 days', (tester) async {
    await _pumpPage(tester, attendances: [_attendance('a1', AttendanceStatus.pending)], now: _onAugust7th);

    expect(find.byKey(MyAttendancesKeys.item('a1')), findsOneWidget);
    expect(find.byKey(GamificationKeys.pendingWait('a1')), findsNothing);
    expect(find.textContaining('espera a aprovação'), findsNothing);
  });

  // REQ-086: João's attendance pending for 3 days (marked on 05/08, today 08/08): 1 notice "Sua presença espera a
  // aprovação há 3 dias", 1 button — in my attendances
  testWidgets('should show the wait notice and the button next to the pending attendance', (tester) async {
    await _pumpPage(tester, attendances: [_attendance('a1', AttendanceStatus.pending)], now: _onAugust8th);

    expect(find.byKey(MyAttendancesKeys.item('a1')), findsOneWidget);
    expect(find.byKey(GamificationKeys.pendingWait('a1')), findsOneWidget);
    expect(find.text('Sua presença espera a aprovação há 3 dias'), findsOneWidget);
    expect(find.byKey(GamificationKeys.talkToBoard('a1')), findsOneWidget);
    expect(find.text('Falar com a Diretoria'), findsOneWidget);
  });

  // REQ-086: João's attendance pending for 4 days (marked on 05/08, today 09/08): "Sua presença espera a aprovação
  // há 4 dias" — in my attendances
  testWidgets('should count 4 days of wait on 08/09', (tester) async {
    await _pumpPage(tester, attendances: [_attendance('a1', AttendanceStatus.pending)], now: _onAugust9th);

    expect(find.text('Sua presença espera a aprovação há 4 dias'), findsOneWidget);
  });

  // REQ-086: approved attendance, marked 10 days ago: 0 notices — in my attendances
  testWidgets('should show the notice only next to the pending attendance', (tester) async {
    await _pumpPage(
      tester,
      attendances: [_attendance('a1', AttendanceStatus.approved), _attendance('a2', AttendanceStatus.pending)],
      now: _onAugust15th,
    );

    expect(find.byKey(GamificationKeys.pendingWait('a1')), findsNothing);
    expect(find.byKey(GamificationKeys.talkToBoard('a1')), findsNothing);
    expect(find.byKey(GamificationKeys.pendingWait('a2')), findsOneWidget);
    expect(find.textContaining('espera a aprovação'), findsOneWidget);
  });

  // REQ-086: João taps "Falar com a Diretoria", president Carlos and secretary Ana with WhatsApp: 2 options; he picks
  // Carlos and the chat opens with "Oi, Carlos! Aqui é o João Silva. Marquei presença em Reunião ordinária de 05/08 e
  // ela ainda está esperando aprovação. Quando puder, dá uma olhadinha? Obrigado!" — from my attendances
  testWidgets('should open the chat with Carlos with the ready message', (tester) async {
    final opened = await _pumpPage(
      tester,
      attendances: [_attendance('a1', AttendanceStatus.pending)],
      now: _onAugust8th,
    );

    await tester.tap(find.byKey(GamificationKeys.talkToBoard('a1')));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byKey(GamificationKeys.boardContactOption('ana')), findsOneWidget);

    await tester.tap(find.byKey(GamificationKeys.boardContactOption('carlos')));
    await tester.pumpAndSettle();

    expect(opened, [WhatsAppChat.uriFor('69955594001', text: _messageToCarlos)]);
  });

  // REQ-086: only president Carlos with WhatsApp: 0 options, chat with Carlos opened right away — from my attendances
  testWidgets('should open the chat with Carlos right away when only he has WhatsApp', (tester) async {
    final opened = await _pumpPage(
      tester,
      attendances: [_attendance('a1', AttendanceStatus.pending)],
      now: _onAugust8th,
      contacts: const [_carlos],
    );

    await tester.tap(find.byKey(GamificationKeys.talkToBoard('a1')));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(opened, [WhatsAppChat.uriFor('69955594001', text: _messageToCarlos)]);
  });
}
