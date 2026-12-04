import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_whatsapp_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements MemberAccessRemoteDataSource {}

void main() {
  group('MemberWhatsAppRepositoryImpl', () {
    late _MockDataSource remote;
    late MemberWhatsAppRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = MemberWhatsAppRepositoryImpl(remote);
    });

    // REQ-041: the board of the Club of João receives his WhatsApp, 69999990001
    test('should return the WhatsApp of the data source', () async {
      when(() => remote.whatsAppOf('m1')).thenAnswer((_) async => '69999990001');

      final result = await repository.ofMember('m1');

      expect(result.valueOrNull, '69999990001');
      verify(() => remote.whatsAppOf('m1')).called(1);
    });

    // REQ-041: the board of another Club receives no WhatsApp: success with null
    test('should return success with null when there is no row', () async {
      when(() => remote.whatsAppOf('m1')).thenAnswer((_) async => null);

      final result = await repository.ofMember('m1');

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
    });

    // REQ-041: without internet or with an unexpected error, reading the WhatsApp returns a failure
    test('should return a failure when the data source throws', () async {
      when(() => remote.whatsAppOf('m1')).thenAnswer((_) async => throw const NetworkException());
      expect((await repository.ofMember('m1')).failureOrNull, isA<NetworkFailure>());

      when(() => remote.whatsAppOf('m1')).thenAnswer((_) async => throw const UnexpectedException());
      expect((await repository.ofMember('m1')).failureOrNull, isA<UnexpectedFailure>());
    });
  });
}
