import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/routing/route_guard.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session;

const _address = '/clube/participacoes/a1/enquete';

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
  group('activity poll result route', () {
    // REQ-067: the result lives under the activities of the board, so the back arrow returns to the list
    test('should declare the poll result under the activities', () {
      expect(Routes.activityPollResult, '/clube/participacoes/:id/enquete');
      expect(Routes.toActivityPollResult('a1'), _address);
      expect(Routes.all, contains(Routes.activityPollResult));
      expect(Routes.parentOf(_address), Routes.activities);
    });

    // REQ-067: opening the result stacks it over the activities of the board
    test('should stack the poll result over the activities', () {
      final container = ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth())]);
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      addTearDown(router.dispose);

      final found = router.configuration.findMatch(Uri.parse(_address));

      expect(
        [for (final match in found.matches) (match.route as GoRoute).path],
        ['/clube', 'participacoes', ':id/enquete'],
      );
      expect(found.pathParameters['id'], 'a1');
    });

    // REQ-067: only the signed-in board opens the poll result
    test('should open the poll result only to the board', () {
      expect(_redirect(signedIn: true), isNull);
      expect(_redirect(signedIn: true, isMember: true), Routes.memberActivities);
      expect(_redirect(signedIn: false), '/?destino=%2Fclube%2Fparticipacoes%2Fa1%2Fenquete');
    });
  });
}
