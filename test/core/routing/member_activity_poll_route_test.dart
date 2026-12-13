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

const _address = '/associado/eventos/a1/enquete';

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

String? _redirect({required bool signedIn, bool isMember = false}) => redirectFor(
  requested: Uri.parse(_address),
  signedIn: signedIn,
  mustChangePassword: false,
  isMember: isMember,
  isPlatformAdmin: false,
);

void main() {
  group('member activity poll route', () {
    // REQ-052: the poll lives under the member activities, so the back arrow returns to the list
    test('should declare the poll under the member activities', () {
      expect(Routes.memberActivityPoll, '/associado/eventos/:id/enquete');
      expect(Routes.toMemberActivityPoll('a1'), _address);
      expect(Routes.all, contains(Routes.memberActivityPoll));
      expect(Routes.parentOf(_address), Routes.memberActivities);
    });

    // REQ-052: opening the poll stacks it over the member activities
    test('should stack the poll over the member activities', () {
      final container = ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth())]);
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      addTearDown(router.dispose);

      final found = router.configuration.findMatch(Uri.parse(_address));

      expect(
        [for (final match in pageMatches(router, _address)) match.route.path],
        ['/associado/eventos', ':id/enquete'],
      );
      expect(found.pathParameters['id'], 'a1');
    });

    // REQ-052: only the signed-in member opens the poll
    test('should open the poll only to the member', () {
      expect(_redirect(signedIn: true, isMember: true), isNull);
      expect(_redirect(signedIn: true), Routes.pendingApprovals);
      expect(_redirect(signedIn: false), '/?destino=%2Fassociado%2Feventos%2Fa1%2Fenquete');
    });
  });
}
