import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/publish_public_snapshot.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/public_snapshot_publisher_provider.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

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

class _Publisher implements PublicSnapshotPublisher {
  final List<(String, int)> calls = [];

  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    calls.add((club.id, year.startYear));
    return const Result<void>.success(null);
  }
}

class _Clubs implements ClubRepository {
  @override
  Future<Result<Club>> currentClub() async => const Result.success(_club);

  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) async => Result.success(YearStatus.open(year));

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Activity _activity(DateTime date) => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Evento',
  name: 'X',
  date: date,
  points: 10,
);

class _Activities implements ActivityRepository {
  @override
  Future<Result<Activity>> byId(String id) async => Result.success(_activity(DateTime(2026, 8, 5)));

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async => Result.success(_activity(date));

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async => const Result.success(null);

  @override
  Future<Result<void>> cancel(String id) async => const Result.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Types implements ActivityTypeRepository {
  @override
  Future<Result<List<ActivityType>>> list(String clubId, {bool onlyOffered = true}) async => const Result.success([]);

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => Result.success(ActivityType(id: 'n', clubId: clubId, name: name, defaultPoints: defaultPoints));

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => Result.success(ActivityType(id: id, clubId: 'c1', name: name, defaultPoints: defaultPoints));

  @override
  Future<Result<void>> restore(String id) async => const Result.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Members implements MemberRepository {
  @override
  Future<Result<List<Member>>> list(String clubId) async => const Result.success([]);

  @override
  Future<Result<Member>> add({required String clubId, required String firstName, required String lastName}) async =>
      Result.success(Member(id: 'n', clubId: clubId, firstName: firstName, lastName: lastName));

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  test('without override the port is null', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(publicSnapshotPublisherProvider), isNull);
  });

  test('the main override turns the port into PublishPublicSnapshot', () {
    final container = ProviderContainer(
      overrides: [
        supabaseClientProvider.overrideWithValue(_MockSupabaseClient()),
        publicSnapshotPublisherProvider.overrideWith((ref) => ref.watch(publishPublicSnapshotProvider)),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(publicSnapshotPublisherProvider), isA<PublishPublicSnapshot>());
  });

  test('the six write usecases hand the publisher the right year', () async {
    final publisher = _Publisher();
    final container = ProviderContainer(
      overrides: [
        publicSnapshotPublisherProvider.overrideWithValue(publisher),
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        clubRepositoryProvider.overrideWithValue(_Clubs()),
        activityRepositoryProvider.overrideWithValue(_Activities()),
        activityTypeRepositoryProvider.overrideWithValue(_Types()),
        memberRepositoryProvider.overrideWithValue(_Members()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(saveActivityProvider)(
      ActivityDraft(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'X',
        date: DateTime(2025, 8, 5),
        points: 10,
        participantIds: const {},
      ),
    );
    await container.read(cancelActivityProvider)('a1', club: _club);
    await container.read(createActivityTypeProvider)(clubId: 'c1', name: 'Novo', defaultPoints: 5, club: _club);
    await container.read(updateActivityTypeProvider)(clubId: 'c1', id: 't1', name: 'Ed', defaultPoints: 5, club: _club);
    await container.read(restoreActivityTypeProvider)(clubId: 'c1', id: 't1', club: _club);
    await container.read(manageMembersProvider).add(_club, 'João', 'Pereira');

    expect(publisher.calls, [
      ('c1', 2025),
      ('c1', 2026),
      ('c1', 2026),
      ('c1', 2026),
      ('c1', 2026),
      ('c1', 2026),
    ]);
  });
}
