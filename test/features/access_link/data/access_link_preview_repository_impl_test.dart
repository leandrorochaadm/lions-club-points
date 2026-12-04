import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_preview_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements AccessLinkRemoteDataSource {}

void main() {
  group('AccessLinkPreviewRepositoryImpl', () {
    late _MockDataSource remote;
    late AccessLinkPreviewRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = AccessLinkPreviewRepositoryImpl(remote);
    });

    void answer(Future<AccessLinkStatus?> Function() body) =>
        when(() => remote.preview('tok')).thenAnswer((_) => body());

    // REQ-017: the status of a used link comes from the data source, asked once
    test('should return the status of the data source', () async {
      answer(() async => AccessLinkStatus.used);

      expect(await repository.preview('tok'), const Success<AccessLinkStatus?>(AccessLinkStatus.used));
      verify(() => remote.preview('tok')).called(1);
    });

    // REQ-017: an unknown link has no status
    test('should return null for an unknown link', () async {
      answer(() async => null);

      expect(await repository.preview('tok'), const Success<AccessLinkStatus?>(null));
    });

    // REQ-017: no internet or a server error while checking the link become a failure
    test('should return a failure when the data source throws', () async {
      answer(() async => throw const NetworkException());
      expect(await repository.preview('tok'), const Failed<AccessLinkStatus?>(NetworkFailure()));

      answer(() async => throw const UnexpectedException());
      expect(await repository.preview('tok'), const Failed<AccessLinkStatus?>(UnexpectedFailure()));
    });
  });
}
