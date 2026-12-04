import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/routing/route_guard.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session;

/// No session: only the shape of the route tree is measured.
class _FakeAuth implements AuthRepository {
  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  bool get mustChangePassword => false;

  @override
  bool get isPlatformAdmin => false;

  @override
  Session? get currentSession => null;

  @override
  Future<Result<void>> signOut() async => const Result<void>.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

String? _redirect({required bool signedIn, bool isMember = false, bool isPlatformAdmin = false}) => redirectFor(
  requested: Uri.parse(Routes.myAccess),
  signedIn: signedIn,
  mustChangePassword: false,
  isMember: isMember,
  isPlatformAdmin: isPlatformAdmin,
);

void main() {
  group('my access route', () {
    // REQ-033: "Meu acesso" lives under the member home, so the back arrow returns there
    test('should declare the my access address under the member home', () {
      expect(Routes.myAccess, '/associado/meu-acesso');
      expect(Routes.all, contains(Routes.myAccess));
      expect(Routes.parentOf(Routes.myAccess), Routes.memberHome);
    });

    // REQ-033: opening "Meu acesso" stacks it over the member home
    test('should stack my access over the member home', () {
      final container = ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth())]);
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      addTearDown(router.dispose);

      final matches = router.configuration.findMatch(Uri.parse('/associado/meu-acesso')).matches;

      expect(matches.length, greaterThan(1));
    });

    // REQ-033: only the signed-in member opens "Meu acesso"
    test('should open my access only to the member', () {
      expect(_redirect(signedIn: true, isMember: true), isNull);
      expect(_redirect(signedIn: true), Routes.club);
      expect(_redirect(signedIn: true, isPlatformAdmin: true), Routes.admin);
      expect(_redirect(signedIn: false), '/?destino=%2Fassociado%2Fmeu-acesso');
    });
  });
}
