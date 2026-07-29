import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_reason.dart';
import 'package:lions_club_points/features/bonus/domain/repositories/bonus_repository.dart';
import 'package:lions_club_points/features/bonus/presentation/pages/bonus_entry_form_page.dart';
import 'package:lions_club_points/features/bonus/presentation/providers/bonus_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: 'lions-ji-parana-7k2m',
);

const _reasons = [
  BonusReason(
    id: 'r1',
    clubId: 'c1',
    name: 'Trazer associado novo',
    defaultPoints: 20,
  ),
  BonusReason(
    id: 'r2',
    clubId: 'c1',
    name: 'Participar de comissão',
    defaultPoints: 15,
  ),
];

const _members = [
  Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa'),
  Member(id: 'm2', clubId: 'c1', firstName: 'Maria', lastName: 'Silva'),
];

class _SpyBonusEntryRepository implements BonusEntryRepository {
  BonusEntryDraft? created;

  @override
  Future<Result<void>> create(BonusEntryDraft draft) async {
    created = draft;
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(_SpyBonusEntryRepository repository) =>
    ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 3)),
        currentClubProvider.overrideWith((ref) async => _club),
        offeredBonusReasonsProvider('c1').overrideWith((ref) async => _reasons),
        activeMembersProvider('c1').overrideWith((ref) async => _members),
        yearStatusProvider(
          'c1',
          _year,
        ).overrideWith((ref) async => YearStatus.open(_year)),
        bonusEntryRepositoryProvider.overrideWithValue(repository),
      ],
    );

void main() {
  testWidgets('o valor vem do motivo e não é editável', (tester) async {
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(_SpyBonusEntryRepository()),
    );
    await tester.pumpAndSettle();

    // O valor aparece como texto, não como campo: não há onde digitar outro.
    expect(find.text('Vale 20 pontos (fixo)'), findsOneWidget);
    expect(find.widgetWithText(TextField, '20'), findsNothing);
  });

  testWidgets('sem associado escolhido, o botão fica desabilitado', (
    tester,
  ) async {
    final repository = _SpyBonusEntryRepository();
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'trouxe o João');
    await tester.pump();
    await tester.tap(find.text('Lançar'));
    await tester.pumpAndSettle();

    expect(repository.created, isNull);
  });

  testWidgets('observação em branco é recusada e o erro aparece no campo', (
    tester,
  ) async {
    final repository = _SpyBonusEntryRepository();
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ana Costa'));
    await tester.pump();
    await tester.tap(find.text('Lançar'));
    await tester.pumpAndSettle();

    expect(repository.created, isNull);
    // A mensagem aponta o campo, e não vira faixa genérica.
    expect(find.text('Escreva o que aconteceu.'), findsOneWidget);
  });

  testWidgets('lança para vários associados com a mesma observação', (
    tester,
  ) async {
    final repository = _SpyBonusEntryRepository();
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'comissão da campanha');
    await tester.tap(find.text('Ana Costa'));
    await tester.tap(find.text('Maria Silva'));
    await tester.pump();

    expect(find.text('2 selecionados'), findsOneWidget);

    await tester.tap(find.text('Lançar'));
    await tester.pumpAndSettle();

    expect(repository.created?.memberIds, ['m1', 'm2']);
    expect(repository.created?.note, 'comissão da campanha');
    expect(repository.created?.bonusReasonId, 'r1');
  });

  testWidgets('ano encerrado desabilita o lançamento antes do toque', (
    tester,
  ) async {
    final repository = _SpyBonusEntryRepository();
    final container = ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 3)),
        currentClubProvider.overrideWith((ref) async => _club),
        offeredBonusReasonsProvider('c1').overrideWith((ref) async => _reasons),
        activeMembersProvider('c1').overrideWith((ref) async => _members),
        yearStatusProvider('c1', _year).overrideWith(
          (ref) async =>
              YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
        ),
        bonusEntryRepositoryProvider.overrideWithValue(repository),
      ],
    );

    await pumpApp(tester, const BonusEntryFormPage(), container: container);
    await tester.pumpAndSettle();

    expect(find.textContaining('foi encerrado'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'comissão');
    await tester.tap(find.text('Ana Costa'));
    await tester.pump();
    await tester.tap(find.text('Lançar'));
    await tester.pumpAndSettle();

    expect(repository.created, isNull);
  });
}
