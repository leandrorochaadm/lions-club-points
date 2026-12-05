import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';

void main() {
  group('Routes.toMemberActivityPollLink', () {
    // REQ-070: the link of the poll is a public address that opens the answer page of the member
    test('should build the public address of the member poll', () {
      expect(
        Routes.toMemberActivityPollLink('https://lions-points.tektonsoftware.com.br', 'a1'),
        'https://lions-points.tektonsoftware.com.br/associado/eventos/a1/enquete',
      );
    });

    // REQ-070: the shared link points to the same poll route the member opens in the app
    test('should end with the member poll route of the activity', () {
      const host = 'https://lions-points.tektonsoftware.com.br';

      expect(Routes.toMemberActivityPollLink(host, 'a1'), '$host${Routes.toMemberActivityPoll('a1')}');
    });
  });
}
