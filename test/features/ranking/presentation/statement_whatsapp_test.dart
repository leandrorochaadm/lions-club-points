import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/statement_view.dart';

import '../../../helpers/member_whatsapp_fakes.dart';
import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);
const _slug = 'modelo-7k2m';
const _whatsApp = '69999990001';
const _formattedWhatsApp = '(69) 99999-0001';

const _statement = Statement(memberId: 'm1', memberName: 'João Silva', year: _year, position: null, entries: []);
const _boardStatement = Statement(memberId: 'p1', memberName: 'Rosa Dias', year: _year, position: null, entries: []);
const _boardWhatsApp = '69999990031';
const _formattedBoardWhatsApp = '(69) 99999-0031';

Future<void> _pumpPrivate(WidgetTester tester, ProviderContainer container) async {
  await pumpApp(
    tester,
    const StatementPage.private(memberId: 'm1', year: _year),
    container: container,
  );
  await tester.pumpAndSettle();
}

ProviderContainer _privateContainer(FakeMemberWhatsAppRepository repository) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    memberStatementProvider('m1', _year).overrideWith((ref) async => _statement),
    memberWhatsAppRepositoryProvider.overrideWithValue(repository),
  ],
);

void _expectStatementWithoutWhatsApp(WidgetTester tester) {
  expect(find.byType(StatementView), findsOneWidget);
  expect(find.descendant(of: find.byType(StatementView), matching: find.text('João Silva')), findsOneWidget);
  expect(find.byKey(MemberWhatsAppKeys.tile), findsNothing);
  expect(find.text(S.whatsApp), findsNothing);
  expect(find.text(_formattedWhatsApp), findsNothing);
}

void main() {
  late FakeMemberWhatsAppRepository repository;

  setUp(() => repository = FakeMemberWhatsAppRepository()..result = const Result.success(_whatsApp));

  group('StatementPage WhatsApp', () {
    // REQ-041: Maria, a member of the same Club, opens the ranking and the statement of João: 0 WhatsApp visible
    testWidgets('should not show nor read any WhatsApp on the public statement', (tester) async {
      await pumpApp(
        tester,
        const StatementPage.public(memberId: 'm1', year: _year, slug: _slug),
        container: ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            publicMemberStatementProvider(_slug, _year, 'm1').overrideWith((ref) async => _statement),
            memberWhatsAppRepositoryProvider.overrideWithValue(repository),
          ],
        ),
      );
      await tester.pumpAndSettle();

      _expectStatementWithoutWhatsApp(tester);
      expect(repository.calls, isEmpty);
    });

    // REQ-041: the public statement of the president of the Club shows 0 WhatsApp
    testWidgets('should not show the WhatsApp of a board member on the public statement', (tester) async {
      repository.result = const Result.success(_boardWhatsApp);

      await pumpApp(
        tester,
        const StatementPage.public(memberId: 'p1', year: _year, slug: _slug),
        container: ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            publicMemberStatementProvider(_slug, _year, 'p1').overrideWith((ref) async => _boardStatement),
            memberWhatsAppRepositoryProvider.overrideWithValue(repository),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StatementView), findsOneWidget);
      expect(find.descendant(of: find.byType(StatementView), matching: find.text('Rosa Dias')), findsOneWidget);
      expect(find.byKey(MemberWhatsAppKeys.tile), findsNothing);
      expect(find.text(S.whatsApp), findsNothing);
      expect(find.text(_formattedBoardWhatsApp), findsNothing);
      expect(repository.calls, isEmpty);
    });

    // REQ-041: the board of the Club of João opens his record: 1 WhatsApp visible, (69) 99999-0001
    testWidgets('should show the formatted WhatsApp on the private statement', (tester) async {
      await _pumpPrivate(tester, _privateContainer(repository));

      expect(find.byKey(MemberWhatsAppKeys.tile), findsOneWidget);
      expect(find.text(S.whatsApp), findsOneWidget);
      expect(find.text(_formattedWhatsApp), findsOneWidget);
      expect(find.byType(StatementView), findsOneWidget);
      expect(repository.calls, ['m1']);
    });

    // REQ-041: the board of another Club looks for João: 0 WhatsApp visible
    testWidgets('should show no WhatsApp when the server returns none', (tester) async {
      repository.result = const Result.success(null);

      await _pumpPrivate(tester, _privateContainer(repository));

      _expectStatementWithoutWhatsApp(tester);
      expect(repository.calls, ['m1']);
    });

    // REQ-041: without internet the board still reads the statement, with no WhatsApp line
    testWidgets('should keep the statement when the WhatsApp read fails', (tester) async {
      repository.result = const Result.failure(NetworkFailure());

      await _pumpPrivate(tester, _privateContainer(repository));

      _expectStatementWithoutWhatsApp(tester);
      expect(repository.calls, ['m1']);
    });

    // REQ-041: while the WhatsApp is loading the statement shows no WhatsApp line
    testWidgets('should show no WhatsApp while loading', (tester) async {
      final pending = Completer<String?>();
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          memberStatementProvider('m1', _year).overrideWith((ref) async => _statement),
          memberWhatsAppProvider('m1').overrideWith((ref) => pending.future),
        ],
      );

      await _pumpPrivate(tester, container);

      _expectStatementWithoutWhatsApp(tester);

      pending.complete(_whatsApp);
      await tester.pumpAndSettle();

      expect(find.text(_formattedWhatsApp), findsOneWidget);
    });
  });
}
