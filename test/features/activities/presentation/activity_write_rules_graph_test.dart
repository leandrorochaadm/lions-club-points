import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activities/domain/usecases/update_activity_type.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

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

class _Clubs implements ClubRepository {
  @override
  Future<Result<Club>> currentClub() async => Result.success(_club.copyWith(blockedAt: DateTime(2026)));

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Activities implements ActivityRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

class _Types implements ActivityTypeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        clubRepositoryProvider.overrideWithValue(_Clubs()),
        activityRepositoryProvider.overrideWithValue(_Activities()),
        activityTypeRepositoryProvider.overrideWithValue(_Types()),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('saveActivityProvider wires clubs and refuses blocked club', () async {
    final result = await container().read(saveActivityProvider)(
      ActivityDraft(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'X',
        date: DateTime(2026, 9, 10),
        points: 10,
        participantIds: const {},
      ),
    );
    expect((result as Failed<String>).failure, isA<ClubBlocked>());
  });

  test('updateActivityTypeProvider is UpdateActivityType', () {
    expect(container().read(updateActivityTypeProvider), isA<UpdateActivityType>());
  });
}
