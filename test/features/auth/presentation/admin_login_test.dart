import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';

import '../../../helpers/pump_app.dart';

class _FakeAuth implements AuthRepository {
  String? username;

  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<Result<void>> signInWithPassword({required String username, required String password}) async {
    this.username = username;
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Future<String?> _submit(WidgetTester tester, String login) async {
  final auth = _FakeAuth();
  await pumpAppWithRouter(
    tester,
    const LoginPage(),
    container: ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(auth)]),
    destinations: const ['/clube'],
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(LoginKeys.username), login);
  await tester.enterText(find.byKey(LoginKeys.password), 'reuniao2026');
  await tester.tap(find.byKey(SubmitBarKeys.submit));
  await tester.pump();
  return auth.username;
}

void main() {
  testWidgets('the administrator e-mail reaches the repository intact', (tester) async {
    expect(await _submit(tester, 'admin@exemplo.com'), 'admin@exemplo.com');
  });

  testWidgets('the officer login keeps the phone mask', (tester) async {
    expect(await _submit(tester, '69999990001'), '(69) 99999-0001');
  });
}
