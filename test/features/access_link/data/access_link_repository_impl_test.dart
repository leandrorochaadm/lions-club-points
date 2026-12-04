import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/access_link_fakes.dart';

class _MockDataSource extends Mock implements AccessLinkRemoteDataSource {}

void main() {
  group('AccessLinkRepositoryImpl', () {
    late _MockDataSource remote;
    late AccessLinkRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = AccessLinkRepositoryImpl(remote);
    });

    // REQ-047: the board issues the link of João and gets it from the data source once
    test('should return the issued link of the data source', () async {
      when(() => remote.issue('m-joao')).thenAnswer((_) async => joaoIssuedLink());

      expect(await repository.issue('m-joao'), Success(joaoIssuedLink()));
      verify(() => remote.issue('m-joao')).called(1);
    });

    // REQ-047: the board of Club A asks for the link of a Member of Club B: no permission
    test('should return PermissionDenied when the server refuses with 42501', () async {
      when(() => remote.issue('m-bruno')).thenAnswer((_) async => throw const PermissionDeniedException());

      final result = await repository.issue('m-bruno');

      expect(result, const Failed<IssuedAccessLink>(PermissionDenied()));
      expect(result.failureOrNull!.message, 'Você não tem permissão para fazer isso.');
    });

    // REQ-047: with a server error the repository returns a failure
    test('should return a failure when the data source throws', () async {
      when(() => remote.issue('m-joao')).thenAnswer((_) async => throw const UnexpectedException());

      final result = await repository.issue('m-joao');

      expect(result, const Failed<IssuedAccessLink>(UnexpectedFailure()));
      expect(result.failureOrNull!.message, 'Não foi possível concluir. Tente de novo.');
    });
  });
}
