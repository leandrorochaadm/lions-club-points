import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/routing/route_guard.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session;

import '../../helpers/route_matches.dart';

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

String? _redirect({
  required bool signedIn,
  bool isMember = false,
  bool isPlatformAdmin = false,
  String path = Routes.myAccess,
}) => redirectFor(
  requested: Uri.parse(path),
  signedIn: signedIn,
  mustChangePassword: false,
  isMember: isMember,
  isPlatformAdmin: isPlatformAdmin,
);

void main() {
  group('my access route', () {
    // REQ-089: "Meu acesso" lives under the profile, so the back arrow returns there
    test('should declare the my access address under the member profile', () {
      expect(Routes.myAccess, '/associado/perfil/meu-acesso');
      expect(Routes.all, contains(Routes.myAccess));
      expect(Routes.parentOf(Routes.myAccess), Routes.memberProfile);
    });

    // REQ-089: opening "Meu acesso" stacks it over the profile
    test('should stack my access over the member profile', () {
      final container = ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth())]);
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      addTearDown(router.dispose);

      final matches = pageMatches(router, '/associado/perfil/meu-acesso');

      expect(matches.length, greaterThan(1));
      expect(matches[matches.length - 2].matchedLocation, '/associado/perfil');
    });

    // REQ-033: only the signed-in member opens "Meu acesso"
    test('should open my access only to the member', () {
      expect(_redirect(signedIn: true, isMember: true), isNull);
      expect(_redirect(signedIn: true), Routes.pendingApprovals);
      expect(_redirect(signedIn: true, isPlatformAdmin: true), Routes.admin);
      expect(_redirect(signedIn: false), '/?destino=%2Fassociado%2Fperfil%2Fmeu-acesso');
    });

    // REQ-089: only the signed-in member opens the profile
    test('should open the profile only to the member', () {
      const path = Routes.memberProfile;

      expect(_redirect(signedIn: true, isMember: true, path: path), isNull);
      expect(_redirect(signedIn: true, path: path), Routes.pendingApprovals);
      expect(_redirect(signedIn: true, isPlatformAdmin: true, path: path), Routes.admin);
      expect(_redirect(signedIn: false, path: path), '/?destino=%2Fassociado%2Fperfil');
    });
  });
}
