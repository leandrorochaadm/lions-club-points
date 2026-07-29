import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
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

/// Repositório que registra o cancelamento.
class _SpyActivityRepository implements ActivityRepository {
  int cancelCount = 0;

  @override
  Future<Result<Activity>> byId(String id) async =>
      Result.success(_activities.firstWhere((activity) => activity.id == id));

  @override
  Future<Result<void>> cancel(String id) async {
    cancelCount++;
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container(_SpyActivityRepository repository) =>
    ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubActivitiesProvider(
          'c1',
          _year,
        ).overrideWith((ref) async => _activities),
        activityRepositoryProvider.overrideWithValue(repository),
      ],
    );

void main() {
  testWidgets('lista as atividades do ano com pontos e presentes', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026-2027 · 2 atividades'), findsOneWidget);
    expect(find.text('10/09 · 10 pts · 38 presentes'), findsOneWidget);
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
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar atividade').last);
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

    await tester.tap(find.byIcon(Icons.more_vert).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar atividade').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sim, cancelar'));
    await tester.pumpAndSettle();

    expect(repository.cancelCount, 1);
  });

  testWidgets('a atividade já cancelada não oferece cancelar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivitiesPage(),
      container: _container(_SpyActivityRepository()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert).last);
    await tester.pumpAndSettle();

    expect(find.text('Cancelar atividade'), findsNothing);
    expect(find.text('Marcar presença'), findsOneWidget);
  });

  testWidgets('ano sem atividade explica e oferece a ação seguinte', (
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

    expect(find.text('Nenhuma atividade neste ano'), findsOneWidget);
    expect(find.text('Nova atividade'), findsWidgets);
  });
}
