import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/screen_guard.dart';

class _FakeAuth implements AuthRepository {
  @override
  Future<Result<void>> signInWithPassword({required String username, required String password}) =>
      Future.value(const Result<void>.success(null));

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  testWidgets(
    'screen guards',
    (tester) => expectScreenGuards(
      tester,
      build: () => const LoginPage(),
      container: () => ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth())]),
      hasAmbientLoop: true,
    ),
  );
}
