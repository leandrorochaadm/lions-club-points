import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/presentation/pages/bonus_entries_page.dart';
import 'package:lions_club_points/features/bonus/presentation/providers/bonus_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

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

final _entries = [
  BonusEntry(
    id: 'e1',
    clubId: 'c1',
    bonusReasonId: 'r1',
    reasonName: 'Trazer associado novo',
    memberId: 'm1',
    memberName: 'Ana Costa',
    date: DateTime(2026, 9, 10),
    points: 20,
    note: 'trouxe o João',
  ),
];

ProviderContainer _container({
  Object? clubError,
  Object? entriesError,
  List<BonusEntry> entries = const [],
}) => ProviderContainer(
  // Sem isto, o Riverpod reagenda sozinho o provider que falhou, e o
  // `pumpAndSettle` nunca assenta.
  retry: (count, error) => null,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async {
      if (clubError != null) throw clubError;
      return _club;
    }),
    clubBonusEntriesProvider('c1', _year).overrideWith((ref) async {
      if (entriesError != null) throw entriesError;
      return entries;
    }),
  ],
);

void main() {
  testWidgets('lista os lançamentos do ano com motivo, valor e observação', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusEntriesPage(),
      container: _container(entries: _entries),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(BonusEntriesKeys.list), findsOneWidget);
    expect(find.byKey(BonusEntriesKeys.row('e1')), findsOneWidget);
    expect(find.text('2026-2027 · 1 lançamento'), findsOneWidget);
    expect(find.text('Trazer associado novo'), findsOneWidget);
    expect(find.text('Ana Costa · 20 pts'), findsOneWidget);
    expect(find.text('"trouxe o João"'), findsOneWidget);
  });

  testWidgets('ano sem lançamento explica e oferece a ação seguinte', (
    tester,
  ) async {
    await pumpApp(tester, const BonusEntriesPage(), container: _container());
    await tester.pumpAndSettle();

    expect(find.text('Nenhum lançamento avulso neste ano'), findsOneWidget);
    expect(find.byKey(BonusEntriesKeys.emptyAddAction), findsOneWidget);
  });

  testWidgets(
    'o botão de novo lançamento, na barra superior, leva ao cadastro',
    (tester) async {
      await pumpAppWithRouter(
        tester,
        const BonusEntriesPage(),
        container: _container(entries: _entries),
        destinations: const ['/clube/avulsos/novo'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(BonusEntriesKeys.addButton));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/avulsos/novo'), findsOneWidget);
    },
  );

  testWidgets('a ação do estado vazio também leva ao cadastro de lançamento', (
    tester,
  ) async {
    await pumpAppWithRouter(
      tester,
      const BonusEntriesPage(),
      container: _container(),
      destinations: const ['/clube/avulsos/novo'],
    );
    await tester.pumpAndSettle();

    // O `EmptyView` é compartilhado (`core/ui/`) e não expõe chave no
    // botão; a ação é localizada pelo rótulo, que é o texto exibido.
    await tester.tap(find.text('Novo lançamento avulso'));
    await tester.pumpAndSettle();

    expect(find.text('destino: /clube/avulsos/novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar o clube oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusEntriesPage(),
      container: _container(clubError: const NetworkFailure()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar os lançamentos oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusEntriesPage(),
      container: _container(entriesError: const NetworkFailure()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });
}
