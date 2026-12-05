import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/gamification/data/datasources/board_contact_remote_data_source.dart';
import 'package:lions_club_points/features/gamification/data/repositories/board_contact_repository_impl.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/board_contact_fakes.dart';

class _MockDataSource extends Mock implements BoardContactRemoteDataSource {}

void main() {
  group('BoardContactRepositoryImpl', () {
    late _MockDataSource remote;
    late BoardContactRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = BoardContactRepositoryImpl(remote);
    });

    void answer(Future<List<BoardContact>> Function() body) => when(() => remote.ofMyClub()).thenAnswer((_) => body());

    // REQ-087: João, of the same club, taps "Falar com a Diretoria": 2 WhatsApp, of the president and of the secretary
    test('should return the contacts of the data source', () async {
      answer(() async => [presidentContact, secretaryContact]);

      final result = await repository.ofMyClub();

      expect(result.valueOrNull, [presidentContact, secretaryContact]);
      verify(() => remote.ofMyClub()).called(1);
    });

    // REQ-087: a member of another club: 0 WhatsApp of the board of João's club
    test('should return an empty list when the server gives no contact', () async {
      answer(() async => []);

      final result = await repository.ofMyClub();

      expect(result.valueOrNull, isEmpty);
    });

    // REQ-087: without connection the list fails instead of showing no board
    test('should fail with NetworkFailure when offline', () async {
      answer(() async => throw const NetworkException());

      final result = await repository.ofMyClub();

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.valueOrNull, isNull);
    });

    // REQ-087: a person without sign in: 0 WhatsApp; the refusal of the server is a failure, never a list
    test('should fail when the server refuses or answers with an error', () async {
      answer(() async => throw const PermissionDeniedException());
      final denied = await repository.ofMyClub();
      expect(denied.failureOrNull, isA<PermissionDenied>());
      expect(denied.valueOrNull, isNull);

      answer(() async => throw const UnexpectedException());
      final serverError = await repository.ofMyClub();
      expect(serverError.failureOrNull, isA<UnexpectedFailure>());
      expect(serverError.valueOrNull, isNull);
    });
  });
}
