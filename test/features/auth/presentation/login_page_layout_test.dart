import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tekton_core/tekton_core.dart' show AppAuthScaffold, AppOpacity, MeshGradient;

import '../../../helpers/pump_ambient.dart';
import '../../../helpers/pump_app.dart';

class _FakeAuth implements AuthRepository {
  @override
  Future<Result<void>> signInWithPassword({required String username, required String password}) =>
      Future.value(const Result<void>.success(null));

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Future<void> _pumpLogin(WidgetTester tester, {Size size = const Size(360, 780), bool reduceMotion = false}) async {
  await pumpApp(
    tester,
    const LoginPage(),
    container: ProviderContainer(overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth())]),
    size: size,
    reduceMotion: reduceMotion,
  );
  await pumpAmbient(tester);
}

void main() {
  testWidgets('should center the form vertically with the keyboard closed', (tester) async {
    // Taller than the content, so there is free space to split.
    await _pumpLogin(tester, size: const Size(360, 1200));

    final body = tester.getRect(
      find.descendant(of: find.byType(AppAuthScaffold), matching: find.byType(SingleChildScrollView)).first,
    );
    final above = tester.getRect(_logoBox()).top - body.top;
    final below = body.bottom - tester.getRect(find.byKey(LoginKeys.version)).bottom;

    expect(above, greaterThan(0));
    expect(above, closeTo(below, 8));
  });

  testWidgets('should keep the fields and Entrar above the keyboard', (tester) async {
    await _pumpLogin(tester);
    final closedLogo = tester.getSize(_logoBox()).height;

    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetViewInsets);
    await pumpAmbient(tester);

    for (final key in [LoginKeys.username, LoginKeys.password, SubmitBarKeys.submit]) {
      expect(tester.getRect(find.byKey(key)).bottom, lessThanOrEqualTo(780 - 320), reason: '$key');
    }
    expect(tester.getSize(_logoBox()).height, lessThan(closedLogo));
  });

  testWidgets('should draw the package veil over the living background', (tester) async {
    await _pumpLogin(tester);

    final mesh = find.byType(MeshGradient);
    expect(tester.widget<MeshGradient>(mesh).animate, isTrue);

    final stack = tester.widget<Stack>(find.ancestor(of: mesh, matching: find.byType(Stack)).first);
    int layerOf(Finder finder) => stack.children.indexWhere(
      (layer) => find.descendant(of: find.byWidget(layer), matching: finder, matchRoot: true).evaluate().isNotEmpty,
    );
    final veil = find.byWidgetPredicate(
      (widget) => widget is ColoredBox && (widget.color.a - AppOpacity.veil).abs() < 0.01,
    );
    expect(layerOf(veil), greaterThan(layerOf(mesh)));
  });

  testWidgets('should keep the background still with reduce motion', (tester) async {
    await _pumpLogin(tester, reduceMotion: true);

    expect(tester.widget<MeshGradient>(find.byType(MeshGradient)).animate, isFalse);
  });
}

// The box the scaffold gives to the logo: the image keeps its own size and is scaled to fit it.
Finder _logoBox() => find.ancestor(of: find.byType(SvgPicture), matching: find.byType(AnimatedContainer)).first;
