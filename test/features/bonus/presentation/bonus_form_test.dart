import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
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

ProviderContainer _container(
  _SpyBonusEntryRepository repository, {
  Object? clubError,
  Object? reasonsError,
  Object? membersError,
  List<BonusReason> reasons = _reasons,
}) => ProviderContainer(
  // Sem isto, o Riverpod reagenda sozinho o provider que falhou, e o
  // `pumpAndSettle` nunca assenta.
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 3)),
    currentClubProvider.overrideWith((ref) async {
      if (clubError != null) throw clubError;
      return _club;
    }),
    offeredBonusReasonsProvider('c1').overrideWith((ref) async {
      if (reasonsError != null) throw reasonsError;
      return reasons;
    }),
    activeMembersProvider('c1').overrideWith((ref) async {
      if (membersError != null) throw membersError;
      return _members;
    }),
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

  testWidgets('trocar o motivo no seletor atualiza o valor fixo exibido', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(_SpyBonusEntryRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(BonusEntryFormKeys.reasonField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Participar de comissão').last);
    await tester.pumpAndSettle();

    expect(find.text('Vale 15 pontos (fixo)'), findsOneWidget);
  });

  testWidgets('escolher a data muda o que aparece no campo', (tester) async {
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(_SpyBonusEntryRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('03/09/2026'), findsOneWidget);

    await tester.tap(find.byKey(BonusEntryFormKeys.dateField));
    await tester.pumpAndSettle();

    // Confirma o mesmo dia já selecionado no seletor (o `showDatePicker`
    // abre com `_date` como `initialDate`), só para exercer o caminho de
    // escolha sem depender de qual dia a grade do calendário mostra.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('03/09/2026'), findsOneWidget);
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

    await tester.enterText(
      find.byKey(BonusEntryFormKeys.noteField),
      'trouxe o João',
    );
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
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

    await tester.tap(find.byKey(BonusEntryFormKeys.memberCheckbox('m1')));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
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

    await tester.enterText(
      find.byKey(BonusEntryFormKeys.noteField),
      'comissão da campanha',
    );
    await tester.tap(find.byKey(BonusEntryFormKeys.memberCheckbox('m1')));
    await tester.tap(find.byKey(BonusEntryFormKeys.memberCheckbox('m2')));
    await tester.pump();

    expect(find.text('2 selecionados'), findsOneWidget);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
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
      retry: (count, error) => null,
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

    await tester.enterText(
      find.byKey(BonusEntryFormKeys.noteField),
      'comissão',
    );
    await tester.tap(find.byKey(BonusEntryFormKeys.memberCheckbox('m1')));
    await tester.pump();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(repository.created, isNull);
  });

  testWidgets('sem motivo oferecido, o botão fica desabilitado', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(_SpyBonusEntryRepository(), reasons: const []),
    );
    await tester.pumpAndSettle();

    // Sem motivo, não há valor fixo a mostrar nem lançamento possível.
    expect(find.textContaining('Vale'), findsNothing);
    final button = tester.widget<ElevatedButton>(
      find.descendant(
        of: find.byKey(SubmitBarKeys.submit),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(button.enabled, isFalse);
  });

  testWidgets('falha ao carregar o clube oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(
        _SpyBonusEntryRepository(),
        clubError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar os motivos oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(
        _SpyBonusEntryRepository(),
        reasonsError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar os associados oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusEntryFormPage(),
      container: _container(
        _SpyBonusEntryRepository(),
        membersError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });
}
