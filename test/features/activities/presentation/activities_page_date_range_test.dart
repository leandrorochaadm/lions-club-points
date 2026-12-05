import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activities_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../helpers/activity_poll_fakes.dart';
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

final _campaign = Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Campanha',
  name: 'Campanha do agasalho',
  startDate: DateTime(2026, 12, 20),
  endDate: DateTime(2026, 12, 22),
  points: 10,
  attendanceCount: 0,
);

final _meeting = Activity(
  id: 'a2',
  clubId: 'c1',
  activityTypeId: 't2',
  typeName: 'Reunião ordinária',
  name: 'Reunião de agosto',
  startDate: DateTime(2026, 8, 5),
  points: 10,
  attendanceCount: 0,
);

class _FakeMemberRepository implements MemberRepository {
  const _FakeMemberRepository();

  @override
  Future<Result<List<Member>>> list(String clubId) async => const Result.success(<Member>[]);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used');
}

class _FakeActivityRepository implements ActivityRepository {
  const _FakeActivityRepository(this.activities);

  final List<Activity> activities;

  @override
  Future<Result<Activity>> byId(String id) async =>
      Result.success(activities.firstWhere((activity) => activity.id == id));

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async => const Result.success(<String>{});

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used');
}

ProviderContainer _container(List<Activity> activities) => ProviderContainer(
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async => _club),
    clubActivitiesProvider('c1', const LionsYear(2026)).overrideWith((ref) async => activities),
    activityRepositoryProvider.overrideWithValue(_FakeActivityRepository(activities)),
    memberRepositoryProvider.overrideWithValue(const _FakeMemberRepository()),
    // The details sheet asks whether the activity has a poll (REQ-067).
    activityPollRepositoryProvider.overrideWithValue(FakeActivityPollRepository()),
  ],
);

Future<void> _pumpList(WidgetTester tester, List<Activity> activities) async {
  await pumpApp(tester, const ActivitiesPage(), container: _container(activities));
  await tester.pumpAndSettle();
}

void main() {
  // REQ-051: campaign from 20/12 to 22/12 shows the range in the list
  testWidgets('should show 20/12 a 22/12 in the row when the activity spans three days', (tester) async {
    await _pumpList(tester, [_campaign]);

    expect(find.text('20/12 a 22/12 · ${S.activitySubtitle(10, 0)}'), findsOneWidget);
  });

  // REQ-051: the campaign details show the full date range
  testWidgets('should show the full date range in the details sheet', (tester) async {
    await _pumpList(tester, [_campaign]);

    await tester.tap(find.text('Campanha do agasalho'));
    await tester.pumpAndSettle();

    expect(find.byKey(ActivitiesKeys.detailsSheet), findsOneWidget);
    expect(find.text('20/12/2026 a 22/12/2026'), findsOneWidget);
  });

  // REQ-051: meeting with start and end on 05/08 is a single day in the list
  testWidgets('should show only 05/08 in the row when the activity has one day', (tester) async {
    await _pumpList(tester, [_meeting]);

    expect(find.text('05/08 · ${S.activitySubtitle(10, 0)}'), findsOneWidget);
    expect(find.textContaining('05/08 a '), findsNothing);
  });
}
