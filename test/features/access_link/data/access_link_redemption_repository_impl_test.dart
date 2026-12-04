import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_redemption_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements AccessLinkRemoteDataSource {}

void main() {
  group('AccessLinkRedemptionRepositoryImpl', () {
    late _MockDataSource remote;
    late AccessLinkRedemptionRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = AccessLinkRedemptionRepositoryImpl(remote);
    });

    Future<Result<AccessLinkRedeemOutcome>> redeem() =>
        repository.redeem(token: 'tok-joao', whatsApp: '69999990001', password: 'abcdefgh');

    void answer(Future<AccessLinkRedeemOutcome> Function() body) => when(
      () => remote.redeem(token: 'tok-joao', whatsApp: '69999990001', password: 'abcdefgh'),
    ).thenAnswer((_) => body());

    // REQ-015: link of João Silva saved with (69) 99999-0001: the data source is asked once
    test('should return the outcome of the data source', () async {
      answer(() async => AccessLinkRedeemOutcome.redeemed);

      expect(await redeem(), const Success(AccessLinkRedeemOutcome.redeemed));
      verify(() => remote.redeem(token: 'tok-joao', whatsApp: '69999990001', password: 'abcdefgh')).called(1);
    });

    // REQ-015: data refused by the database is a validation failure
    test('should return a ValidationFailure when the database refuses the data', () async {
      answer(() async => throw const ValidationException());

      expect((await redeem()).failureOrNull, isA<ValidationFailure>());
    });

    // REQ-015: without internet or with a server error the repository returns a failure
    test('should return a failure when the data source throws', () async {
      answer(() async => throw const NetworkException());
      expect(await redeem(), const Failed<AccessLinkRedeemOutcome>(NetworkFailure()));

      answer(() async => throw const UnexpectedException());
      expect(await redeem(), const Failed<AccessLinkRedeemOutcome>(UnexpectedFailure()));
    });
  });
}
