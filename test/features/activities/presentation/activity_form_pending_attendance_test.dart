import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_form_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';

import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/pending_attendance_fixtures.dart';
import '../../../helpers/pump_app.dart';

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: 'modelo-7k2m',
);

const _type = ActivityType(id: 't1', clubId: 'c1', name: 'Reunião ordinária', defaultPoints: 10);

final _activity = Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião ordinária',
  name: 'Reunião de 5 de agosto',
  date: DateTime(2026, 8, 5),
  points: 10,
);

/// Records the members sent when the form saves the attendance list.
class _SpyActivityRepository implements ActivityRepository {
  Set<String>? lastParticipants;

  @override
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async => Result<Activity>.success(_activity);

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async {
    lastParticipants = presentMemberIds;
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used here');
}

ProviderContainer _container(
  _SpyActivityRepository activities,
  FakeAttendanceApprovalRepository attendances, {
  bool withMaria = false,
}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    activityPollProvider.overrideWith((ref, _) async => null),
    pollResultProvider.overrideWith((ref, _) async => const PollResult(days: [], entries: [])),
    currentClubProvider.overrideWith((ref) async => _club),
    offeredActivityTypesProvider('c1').overrideWith((ref) async => const [_type]),
    activeMembersProvider('c1').overrideWith(
      (ref) async => [memberNamed('m-joao', 'João'), if (withMaria) memberNamed('m-maria', 'Maria', 'Souza')],
    ),
    globalCausesProvider.overrideWith((ref) async => const <GlobalCause>[]),
    activityByIdProvider('a1').overrideWith((ref) async => _activity),
    activityAttendanceProvider('a1').overrideWith((ref) async => const <String>{}),
    yearStatusProvider('c1', const LionsYear(2026)).overrideWith(
      (ref) async => YearStatus.open(const LionsYear(2026)),
    ),
    activityRepositoryProvider.overrideWithValue(activities),
    saveActivityProvider.overrideWithValue(SaveActivity(activities)),
    attendanceApprovalRepositoryProvider.overrideWithValue(attendances),
  ],
);

/// The whole form scrolls, so the target has to be brought into view first.
Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

void main() {
  group('ActivityFormPage pending attendance', () {
    // REQ-044: list of the meeting of 05/08 with "João Silva — pendente" and the board approves: 1 approved attendance,
    // 10 points in the ranking
    testWidgets('should send the approved member when the form is saved after approving', (tester) async {
      final activities = _SpyActivityRepository();
      Attendance joao(AttendanceStatus status) =>
          Attendance(id: 'att-joao', activityId: 'a1', memberId: 'm-joao', day: DateTime(2026, 8, 5), status: status);
      final attendances = FakeAttendanceApprovalRepository()..activityAttendances = [joao(AttendanceStatus.pending)];
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(activities, attendances),
        reduceMotion: true,
      );
      await tester.pumpAndSettle();

      attendances.activityAttendances = [joao(AttendanceStatus.approved)];
      await _tap(tester, ActivityFormKeys.participantApprove('att-joao'));
      await _tap(tester, ActivityFormKeys.saveButton);

      expect(attendances.approvedIds, ['att-joao']);
      expect(activities.lastParticipants, {'m-joao'});
    });

    // REQ-045: João with a pending attendance on 05/08, the board marks all and saves: 1 attendance of João on 05/08
    testWidgets('should not send the pending member when marking all and saving', (tester) async {
      final activities = _SpyActivityRepository();
      final attendances = FakeAttendanceApprovalRepository()
        ..activityAttendances = [
          Attendance(
            id: 'att-joao',
            activityId: 'a1',
            memberId: 'm-joao',
            day: DateTime(2026, 8, 5),
            status: AttendanceStatus.pending,
          ),
        ];
      await pumpApp(
        tester,
        const ActivityFormPage(activityId: 'a1'),
        container: _container(activities, attendances, withMaria: true),
        reduceMotion: true,
      );
      await tester.pumpAndSettle();

      await _tap(tester, ActivityFormKeys.markAllButton);
      expect(find.text(S.participantsCounter(1, 2)), findsOneWidget);
      await _tap(tester, ActivityFormKeys.saveButton);

      expect(activities.lastParticipants, {'m-maria'});
    });
  });
}
