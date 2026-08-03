import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activities_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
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

final _activities = [
  Activity(
    id: 'a1',
    clubId: 'c1',
    activityTypeId: 't1',
    typeName: 'Reunião ordinária',
    name: 'Reunião ordinária',
    date: DateTime(2026, 9, 10),
    points: 10,
    attendanceCount: 38,
  ),
  Activity(
    id: 'a2',
    clubId: 'c1',
    activityTypeId: 't2',
    typeName: 'Evento',
    name: 'Jantar beneficente',
    date: DateTime(2026, 8, 12),
    points: 20,
    attendanceCount: 22,
    canceledAt: DateTime(2026, 8, 20),
  ),
];

/// Repositório que registra o cancelamento e pode ser mandado a falhar.
class _SpyActivityRepository implements ActivityRepository {
  _SpyActivityRepository({this.failure});

  final Failure? failure;
  int cancelCount = 0;

  @override
  Future<Result<Activity>> byId(String id) async =>
      Result.success(_activities.firstWhere((activity) => activity.id == id));

  @override
  Future<Result<void>> cancel(String id) async {
    cancelCount++;
    if (failure != null) return Result<void>.failure(failure!);
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(
  _SpyActivityRepository repository, {
  Object? clubError,
  Object? activitiesError,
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
    clubActivitiesProvider('c1', _year).overrideWith((ref) async {
      if (activitiesError != null) throw activitiesError;
      return _activities;
    }),
    activityRepositoryProvider.overrideWithValue(repository),
  ],
);

void main() {
  testWidgets('lista as participações do ano com participantes e pontos', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(ActivitiesKeys.list), findsOneWidget);
    expect(find.text('2026-2027 · 2 no ano'), findsOneWidget);
    expect(find.text('10/09 · 38 participantes · 10 pts'), findsOneWidget);
  });

  testWidgets('a atividade cancelada aparece com a palavra CANCELADA', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('CANCELADA'), findsOneWidget);
  });

  testWidgets(
    'cancelar mostra quantos perdem pontos e espera o segundo toque',
    (tester) async {
      final repository = _SpyActivityRepository();
      await pumpApp(
        tester,
        const ActivitiesPage(),
        container: _container(repository),
      );
      await tester.pumpAndSettle();

      // Menu da atividade que ainda vale.
      await tester.tap(find.byKey(ActivitiesKeys.menu('a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ActivitiesKeys.menuCancel('a1')));
      await tester.pumpAndSettle();

      expect(find.text('Cancelar "Reunião ordinária"?'), findsOneWidget);
      expect(
        find.textContaining('38 associados vão perder 10 pontos cada'),
        findsOneWidget,
      );
      expect(find.text('A atividade continua no histórico.'), findsNothing);
      expect(find.textContaining('continua no histórico'), findsOneWidget);

      // Nada acontece sem o segundo toque.
      expect(repository.cancelCount, 0);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(repository.cancelCount, 0);
    },
  );

  testWidgets('o segundo toque cancela de fato', (tester) async {
    final repository = _SpyActivityRepository();
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ActivitiesKeys.menu('a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ActivitiesKeys.menuCancel('a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sim, cancelar'));
    await tester.pumpAndSettle();

    expect(repository.cancelCount, 1);
  });

  testWidgets('cancelamento que falha mostra a mensagem, sem derrubar a tela', (
    tester,
  ) async {
    // A atividade continua listada — o erro aparece ao lado da ação que
    // falhou, não em tela cheia.
    final repository = _SpyActivityRepository(failure: const NetworkFailure());
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ActivitiesKeys.menu('a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ActivitiesKeys.menuCancel('a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sim, cancelar'));
    await tester.pumpAndSettle();

    expect(repository.cancelCount, 1);
    expect(find.textContaining('Verifique sua internet'), findsOneWidget);
    // A lista continua na tela, com a participação ainda visível.
    expect(find.byKey(ActivitiesKeys.list), findsOneWidget);
  });

  testWidgets('a participação já cancelada não oferece cancelar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ActivitiesKeys.menu('a2')));
    await tester.pumpAndSettle();

    expect(find.byKey(ActivitiesKeys.menuCancel('a2')), findsNothing);
    // Editar continua oferecido: cancelada continua no histórico, e corrigir a
    // data ou o nome dela é legítimo.
    expect(find.byKey(ActivitiesKeys.menuEdit('a2')), findsOneWidget);
  });

  testWidgets('ano sem participação explica e oferece a ação seguinte', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubActivitiesProvider('c1', _year).overrideWith((ref) async => []),
      ],
    );

    await pumpApp(tester, const ActivitiesPage(), container: container);
    await tester.pumpAndSettle();

    expect(find.text('Nenhuma participação neste ano'), findsOneWidget);
    expect(find.byKey(ActivitiesKeys.emptyAddAction), findsOneWidget);
  });

  testWidgets(
    'o botão de nova participação, na barra superior, leva ao formulário',
    (tester) async {
      final container = _container(_SpyActivityRepository());

      await pumpAppWithRouter(
        tester,
        const ActivitiesPage(),
        container: container,
        destinations: const ['/clube/participacoes/nova'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ActivitiesKeys.addButton));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/participacoes/nova'), findsOneWidget);
    },
  );

  testWidgets('a ação do estado vazio também leva ao formulário', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubActivitiesProvider('c1', _year).overrideWith((ref) async => []),
      ],
    );

    await pumpAppWithRouter(
      tester,
      const ActivitiesPage(),
      container: container,
      destinations: const ['/clube/participacoes/nova'],
    );
    await tester.pumpAndSettle();

    expect(find.byKey(ActivitiesKeys.emptyAddAction), findsOneWidget);

    // O próprio `EmptyView` é compartilhado (`core/ui/`) e não expõe uma
    // chave no botão; a ação é localizada pelo rótulo, que é o texto exibido.
    await tester.tap(find.text('Nova participação'));
    await tester.pumpAndSettle();

    expect(find.text('destino: /clube/participacoes/nova'), findsOneWidget);
  });

  testWidgets('falha ao carregar o clube oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(
        _SpyActivityRepository(),
        clubError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    // Ao tentar de novo, o mesmo erro volta — a tela continua consistente.
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('falha ao carregar as atividades oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(
        _SpyActivityRepository(),
        activitiesError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });
}
