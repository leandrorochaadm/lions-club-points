import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';

void main() {
  group('Routes.memberAccessLink', () {
    test('should build the access link page address of a member', () {
      expect(Routes.toMemberAccessLink('m-joao'), '/clube/associados/m-joao/link-de-acesso');
    });

    test('should be listed among all the addresses', () {
      expect(Routes.all, contains(Routes.memberAccessLink));
    });
  });
}
