import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/public_snapshot_publisher_provider.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockAdmin extends Mock implements AdminRepository {}

class _MockClub extends Mock implements ClubRepository {}

class _MockRanking extends Mock implements RankingRepository {}

List<Override> _repositories() => [
  adminRepositoryProvider.overrideWithValue(_MockAdmin()),
  clubRepositoryProvider.overrideWithValue(_MockClub()),
  rankingRepositoryProvider.overrideWithValue(_MockRanking()),
];

class _Port implements PublicSnapshotPublisher, PublicSnapshotEnsurer {
  @override
  Future<Result<void>> call(Club club, LionsYear year) async => const Result.success(null);

  @override
  Future<Result<void>> ensure(Club club, LionsYear year) async => const Result.success(null);
}

void main() {
  test('ports should be null by default', () {
    final container = ProviderContainer(overrides: _repositories());
    addTearDown(container.dispose);

    expect(container.read(publicSnapshotPublisherProvider), isNull);
    expect(container.read(publicSnapshotEnsurerProvider), isNull);
    expect(container.read(closeYearProvider), isNotNull);
    expect(container.read(acceptInviteProvider), isNotNull);
    expect(container.read(manageAccessProvider), isNotNull);
    expect(container.read(adminActionsProvider), isNotNull);
    expect(container.read(getClubRankingProvider), isNotNull);
  });

  test('providers should deliver the ports', () {
    final port = _Port();
    final container = ProviderContainer(
      overrides: [
        ..._repositories(),
        publicSnapshotPublisherProvider.overrideWithValue(port),
        publicSnapshotEnsurerProvider.overrideWithValue(port),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(publicSnapshotPublisherProvider), same(port));
    expect(container.read(publicSnapshotEnsurerProvider), same(port));
    expect(container.read(closeYearProvider), isNotNull);
    expect(container.read(getClubRankingProvider), isNotNull);
  });
}
