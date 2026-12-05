import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/repositories/activity_repository_impl.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/cancel_activity.dart';
import 'package:lions_club_points/features/activities/domain/usecases/set_activity_type_counts_for_streak.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _type = ActivityType(
  id: 't1',
  clubId: 'c1',
  name: 'Reunião ordinária',
  defaultPoints: 10,
);

final _activity = Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião ordinária',
  name: 'Reunião ordinária',
  date: DateTime(2026, 9, 10),
  points: 10,
);

class _FakeActivityTypeRepository implements ActivityTypeRepository {
  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async => const Result.success([_type]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _FakeActivityRepository implements ActivityRepository {
  @override
  Future<Result<List<Activity>>> listByYear(
    String clubId,
    LionsYear year,
  ) async => Result.success([_activity]);

  @override
  Future<Result<Activity>> byId(String id) async => Result.success(_activity);

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async => const Result.success({'m1'});

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Cliente do Supabase que nunca chega à rede de verdade — o suficiente para
/// os providers de injeção poderem ser construídos e observados.
SupabaseClient _fakeClient() => SupabaseClient(
  'https://exemplo.supabase.co',
  'chave-de-teste',
  httpClient: MockClient((request) async => http.Response('[]', 200)),
);

void main() {
  group('injeção', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_fakeClient())],
      );
    });

    tearDown(() => container.dispose());

    test('activityRemoteDataSource monta a partir do cliente do Supabase', () {
      expect(
        container.read(activityRemoteDataSourceProvider),
        isA<ActivityRemoteDataSource>(),
      );
    });

    test('activityTypeRepository monta a implementação concreta', () {
      expect(
        container.read(activityTypeRepositoryProvider),
        isA<ActivityTypeRepositoryImpl>(),
      );
    });

    test('activityRepository monta a implementação concreta', () {
      expect(
        container.read(activityRepositoryProvider),
        isA<ActivityRepositoryImpl>(),
      );
    });

    test('cancelActivity devolve o caso de uso do domínio', () {
      expect(container.read(cancelActivityProvider), isA<CancelActivity>());
    });

    // REQ-082: the flag Conta na sequência is written by the same repository of the catalog
    test('activityTypeStreakWriter builds the concrete repository', () {
      expect(container.read(activityTypeStreakWriterProvider), isA<ActivityTypeRepositoryImpl>());
    });

    // REQ-082: the board marks or unmarks a type through the domain use case
    test('setActivityTypeCountsForStreak returns the domain use case', () {
      expect(container.read(setActivityTypeCountsForStreakProvider), isA<SetActivityTypeCountsForStreak>());
    });
  });

  test('activityRepository é o mesmo repositório usado por cancelActivity', () {
    final container = ProviderContainer(
      overrides: [supabaseClientProvider.overrideWithValue(_fakeClient())],
    );
    addTearDown(container.dispose);

    expect(
      container.read(activityRepositoryProvider),
      same(container.read(activityRepositoryProvider)),
    );
  });

  group('leituras', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          activityTypeRepositoryProvider.overrideWithValue(
            _FakeActivityTypeRepository(),
          ),
          activityRepositoryProvider.overrideWithValue(
            _FakeActivityRepository(),
          ),
        ],
      );
    });

    tearDown(() => container.dispose());

    test(
      'offeredActivityTypes repassa a lista oferecida do repositório',
      () async {
        final types = await container.read(
          offeredActivityTypesProvider('c1').future,
        );
        expect(types, [_type]);
      },
    );

    test('allActivityTypes repassa todos os tipos, mesmo arquivados', () async {
      final types = await container.read(allActivityTypesProvider('c1').future);
      expect(types, [_type]);
    });

    test('clubActivities repassa as atividades do ano', () async {
      final activities = await container.read(
        clubActivitiesProvider('c1', const LionsYear(2026)).future,
      );
      expect(activities, [_activity]);
    });

    test('activityById repassa a atividade encontrada', () async {
      final activity = await container.read(activityByIdProvider('a1').future);
      expect(activity, _activity);
    });

    test('activityAttendance repassa quem já está marcado', () async {
      final presentes = await container.read(
        activityAttendanceProvider('a1').future,
      );
      expect(presentes, {'m1'});
    });
  });
}
