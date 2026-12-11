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
  requested: Uri.parse(Routes.memberActivities),
  signedIn: signedIn,
  mustChangePassword: false,
  isMember: isMember,
  isPlatformAdmin: isPlatformAdmin,
);

void main() {
  group('member activities route', () {
    // REQ-018: the activities screen lives under the member home, so the back arrow returns there
    test('should declare the activities address under the member home', () {
      expect(Routes.memberActivities, '/associado/eventos');
      expect(Routes.all, contains(Routes.memberActivities));
      expect(Routes.parentOf(Routes.memberActivities), Routes.memberHome);
    });

    // REQ-018: opening the activities stacks them over the member home
    test('should stack the activities over the member home', () {
      final container = ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth())]);
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      addTearDown(router.dispose);

      final matches = router.configuration.findMatch(Uri.parse('/associado/eventos')).matches;

      expect(matches.length, greaterThan(1));
    });

    // REQ-018: only the signed-in member opens the activities screen
    test('should open the activities only to the member', () {
      expect(_redirect(signedIn: true, isMember: true), isNull);
      expect(_redirect(signedIn: true), Routes.pendingApprovals);
      expect(_redirect(signedIn: true, isPlatformAdmin: true), Routes.admin);
      expect(_redirect(signedIn: false), '/?destino=%2Fassociado%2Feventos');
    });
  });
}
