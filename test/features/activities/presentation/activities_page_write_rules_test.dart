import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activities_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);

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

final _activities = [
  Activity(
    id: 'a1',
    clubId: 'c1',
    activityTypeId: 't1',
    typeName: 'Reunião ordinária',
    name: 'Reunião ordinária',
    date: DateTime(2026, 9, 10),
    points: 10,
    attendanceCount: 38,
  ),
];

class _Members implements MemberRepository {
  const _Members();

  @override
  Future<Result<List<Member>>> list(String clubId) async => const Result.success([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Spy implements ActivityRepository {
  int cancelCount = 0;

  @override
  Future<Result<Activity>> byId(String id) async => Result.success(_activities.first);

  @override
  Future<Result<void>> cancel(String id) async {
    cancelCount++;
    return const Result<void>.success(null);
  }

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async => const Result.success({});

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

ProviderContainer _container(_Spy repo, {Club club = _club, YearStatus? status}) => ProviderContainer(
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async => club),
    clubActivitiesProvider('c1', _year).overrideWith((ref) async => _activities),
    yearStatusProvider('c1', _year).overrideWith((ref) async => status ?? YearStatus.open(_year)),
    activityRepositoryProvider.overrideWithValue(repo),
    memberRepositoryProvider.overrideWithValue(const _Members()),
  ],
);

Future<void> _cancel(WidgetTester tester, _Spy repo, {Club club = _club, YearStatus? status}) async {
  await pumpApp(
    tester,
    const ActivitiesPage(),
    container: _container(repo, club: club, status: status),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ActivitiesKeys.menu('a1')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ActivitiesKeys.menuCancel('a1')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sim, cancelar'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('should show year closed and not cancel', (tester) async {
    final repo = _Spy();
    await _cancel(
      tester,
      repo,
      status: YearStatus(year: _year, closedAt: DateTime(2026, 7, 2)),
    );

    expect(repo.cancelCount, 0);
    expect(find.text(const YearClosed('2026-2027').message), findsOneWidget);
    expect(find.byKey(ActivitiesKeys.list), findsOneWidget);
  });

  testWidgets('should show club blocked and not cancel', (tester) async {
    final repo = _Spy();
    await _cancel(tester, repo, club: _club.copyWith(blockedAt: DateTime(2026)));

    expect(repo.cancelCount, 0);
    expect(find.text(const ClubBlocked().message), findsOneWidget);
  });

  testWidgets('should cancel when year open', (tester) async {
    final repo = _Spy();
    await _cancel(tester, repo);

    expect(repo.cancelCount, 1);
  });
}
