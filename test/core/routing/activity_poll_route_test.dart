import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/routing/route_guard.dart';

const _pollLink = '/associado/eventos/a1/enquete';
const _signInKeepingPollLink = '/?destino=%2Fassociado%2Feventos%2Fa1%2Fenquete';

String? _redirect(String requested, {required bool signedIn}) => redirectFor(
  requested: Uri.parse(requested),
  signedIn: signedIn,
  mustChangePassword: false,
  isMember: signedIn,
  isPlatformAdmin: false,
);

void main() {
  group('activity poll link', () {
    // REQ-061: João, not signed in, opens the link of the dinner of 20/12 and signs in: the poll of the dinner of 20/12
    // opens (first half: sent to sign in, keeping the link)
    test('should send to sign in keeping the poll link when there is no session', () {
      final redirect = _redirect(_pollLink, signedIn: false);

      expect(redirect, _signInKeepingPollLink);
      expect(Uri.parse(redirect!).queryParameters[Routes.destinationParam], _pollLink);
    });

    // REQ-061: João, not signed in, opens the link of the dinner of 20/12 and signs in: the poll of the dinner of 20/12
    // opens (second half: after signing in, the kept link is where to go)
    test('should land on the poll link after signing in', () {
      final kept = Uri.parse(_signInKeepingPollLink).queryParameters[Routes.destinationParam];

      expect(signInLanding(kept), _pollLink);
    });

    // REQ-061: João, not signed in, opens the link of the dinner of 20/12 and signs in: the poll of the dinner of 20/12
    // opens (the sign-in address is evaluated again once the session starts)
    test('should resume the poll link when the session starts', () {
      expect(_redirect(_signInKeepingPollLink, signedIn: true), _pollLink);
    });

    // REQ-061: João is already signed in and opens the link: the poll of the dinner of 20/12 opens, 0 passes through
    // sign in
    test('should open the poll link directly when the member is signed in', () {
      expect(_redirect(_pollLink, signedIn: true), isNull);
    });

    // REQ-061, REQ-001: signing in without a kept link goes home, where the guard picks the first screen
    test('should land on the club when there is no destination', () {
      expect(signInLanding(null), Routes.home);
    });

    // REQ-061: an external or empty destination is ignored, and signing in goes to the usual first screen
    test('should ignore an external or empty destination', () {
      expect(signInLanding('https://golpe.com'), Routes.home);
      expect(signInLanding('//golpe.com/x'), Routes.home);
      expect(signInLanding('golpe.com/x'), Routes.home);
      expect(signInLanding(''), Routes.home);
    });
  });
}
