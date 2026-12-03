import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club_lookup/data/datasources/club_lookup_remote_data_source.dart';
import 'package:lions_club_points/features/club_lookup/data/models/city_club_model.dart';
import 'package:lions_club_points/features/club_lookup/data/repositories/club_lookup_repository_impl.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements ClubLookupRemoteDataSource {}

void main() {
  group('ClubLookupRepositoryImpl', () {
    late _MockDataSource remote;
    late ClubLookupRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = ClubLookupRepositoryImpl(remote);
    });

    // REQ-008: the clubs of the city come back as received from the database
    test('should map models to entities', () async {
      when(() => remote.clubsInCity('1100122')).thenAnswer(
        (_) async => const [
          CityClubModel(id: 'c1', name: 'Lions Clube Ji-Paraná Centro'),
          CityClubModel(id: 'c2', name: 'Lions Clube de Ji-Paraná'),
        ],
      );

      final result = await repository.clubsInCity('1100122');

      expect(result, isA<Success<List<CityClub>>>());
      expect(result.valueOrNull, const [
        CityClub(id: 'c1', name: 'Lions Clube Ji-Paraná Centro'),
        CityClub(id: 'c2', name: 'Lions Clube de Ji-Paraná'),
      ]);
    });

    // REQ-008: without internet the club lookup returns a network failure
    test('should return a failure when the data source throws', () async {
      when(() => remote.clubsInCity('1100122')).thenAnswer((_) async => throw const NetworkException());

      final result = await repository.clubsInCity('1100122');

      expect(result, const Failed<List<CityClub>>(NetworkFailure()));
    });
  });
}
