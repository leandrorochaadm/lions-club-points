import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/access_link/presentation/widgets/admin_access_link_button.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

import '../../../../helpers/button_label.dart';
import '../../../../helpers/admin_access_link_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _copiedNotice = 'Mensagem copiada. Abra o WhatsApp e cole na conversa do associado.';

final _button = find.byKey(AdminKeys.issueAccessLinkButton('secretary'));

/// Texts sent to the clipboard.
List<String> _mockClipboard(WidgetTester tester) {
  final copies = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') copies.add((call.arguments as Map)['text'] as String);
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return copies;
}

Future<void> _pumpButton(WidgetTester tester, FakeAdminAccessLinkRepository repository) async {
  await pumpApp(
    tester,
    const Scaffold(
      body: Center(
        child: AdminAccessLinkButton(
          clubId: 'c1',
          role: ClubRole.secretary,
          memberId: 'm-sec',
          memberName: 'José Prado',
          clubName: 'Lions Clube Modelo',
        ),
      ),
    ),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [adminAccessLinkRepositoryProvider.overrideWithValue(repository)],
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AdminAccessLinkButton', () {
    // REQ-072: the platform admin generates the access link of the secretary: the ready message with the link is copied
    testWidgets('should issue and copy the message with the access link', (tester) async {
      final copies = _mockClipboard(tester);
      final repository = FakeAdminAccessLinkRepository();
      await _pumpButton(tester, repository);
      expect(findButtonLabel('Gerar link de acesso'), findsOneWidget);
      expect(repository.issued, isEmpty);

      await tester.tap(_button);
      await tester.pumpAndSettle();

      expect(repository.issued, [(clubId: 'c1', memberId: 'm-sec')]);
      expect(copies, [
        'José, a diretoria do Lions Clube Modelo gerou o seu link de acesso.\n'
            '\n'
            'Abra este endereço no celular e crie a sua senha:\n'
            '${Routes.toAccessLink(AppConfig.publicHost, 'tok-sec')}',
      ]);
      expect(find.text(_copiedNotice), findsOneWidget);
    });

    // REQ-072: issuing the link of the board member fails: the failure is shown and nothing is copied
    testWidgets('should show the failure and copy nothing when issuing fails', (tester) async {
      final copies = _mockClipboard(tester);
      const failure = NetworkFailure();
      final repository = FakeAdminAccessLinkRepository()..issueResult = const Result<IssuedAccessLink>.failure(failure);
      await _pumpButton(tester, repository);

      await tester.tap(_button);
      await tester.pumpAndSettle();

      expect(repository.issued, hasLength(1));
      expect(find.text(failure.message), findsOneWidget);
      expect(find.text(_copiedNotice), findsNothing);
      expect(copies, isEmpty);
      expect(findButtonLabel('Gerar link de acesso'), findsOneWidget);
    });

    // REQ-072: the button is tapped twice while the link is being issued: 1 link issued
    testWidgets('should issue once when tapped twice while issuing', (tester) async {
      final copies = _mockClipboard(tester);
      final repository = FakeAdminAccessLinkRepository()..held = Completer<Result<IssuedAccessLink>>();
      await _pumpButton(tester, repository);

      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(_button, warnIfMissed: false);
      await tester.pump();

      expect(repository.issued, hasLength(1));
      expect(findButtonLabel('Gerando...'), findsOneWidget);
      final pressable = find.descendant(
        of: _button,
        matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
        matchRoot: true,
      );
      expect(tester.widget<ButtonStyleButton>(pressable).onPressed, isNull);

      repository.held!.complete(Result.success(secretaryIssuedLink()));
      await tester.pumpAndSettle();

      expect(repository.issued, hasLength(1));
      expect(copies, hasLength(1));
    });
  });
}
