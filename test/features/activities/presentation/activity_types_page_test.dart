import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/pages/activity_types_page.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

import '../../../helpers/pump_app.dart';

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

const _types = [
  ActivityType(
    id: 't1',
    clubId: 'c1',
    name: 'Reunião ordinária',
    defaultPoints: 10,
  ),
];

/// Repositório de tipos que registra o que foi criado/alterado/arquivado.
class _SpyActivityTypeRepository implements ActivityTypeRepository {
  ({String? id, String name, int points})? saved;
  String? archivedId;

  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async => const Result.success(_types);

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
  }) async {
    saved = (id: null, name: name, points: defaultPoints);
    return Result.success(
      ActivityType(
        id: 't2',
        clubId: clubId,
        name: name,
        defaultPoints: defaultPoints,
      ),
    );
  }

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
  }) async {
    saved = (id: id, name: name, points: defaultPoints);
    return Result.success(
      ActivityType(
        id: id,
        clubId: 'c1',
        name: name,
        defaultPoints: defaultPoints,
      ),
    );
  }

  @override
  Future<Result<void>> archive(String id) async {
    archivedId = id;
    return const Result<void>.success(null);
  }
}

ProviderContainer _container(
  _SpyActivityTypeRepository repository, {
  Object? clubError,
}) => ProviderContainer(
  // Sem isto, o Riverpod reagenda sozinho o provider que falhou, e o
  // `pumpAndSettle` nunca assenta.
  retry: (count, error) => null,
  overrides: [
    currentClubProvider.overrideWith((ref) async {
      if (clubError != null) throw clubError;
      return _club;
    }),
    allActivityTypesProvider('c1').overrideWith((ref) async => _types),
    activityTypeRepositoryProvider.overrideWithValue(repository),
  ],
);

void main() {
  testWidgets('lista os tipos cadastrados com o valor padrão', (tester) async {
    await pumpApp(
      tester,
      const ActivityTypesPage(),
      container: _container(_SpyActivityTypeRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(ActivityTypesKeys.page), findsOneWidget);
    expect(find.text('Reunião ordinária'), findsOneWidget);
  });

  testWidgets('editar um tipo existente chama o repositório com o id', (
    tester,
  ) async {
    final repository = _SpyActivityTypeRepository();
    await pumpApp(
      tester,
      const ActivityTypesPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Reunião ordinária'),
      'Reunião extraordinária',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(repository.saved?.id, 't1');
    expect(repository.saved?.name, 'Reunião extraordinária');
  });

  testWidgets('cadastrar um tipo novo chama o repositório sem id', (
    tester,
  ) async {
    final repository = _SpyActivityTypeRepository();
    await pumpApp(
      tester,
      const ActivityTypesPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Campanha');
    await tester.enterText(find.byType(TextFormField).last, '5');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(repository.saved?.id, isNull);
    expect(repository.saved?.name, 'Campanha');
    expect(repository.saved?.points, 5);
  });

  testWidgets('arquivar um tipo chama o repositório com o id', (tester) async {
    final repository = _SpyActivityTypeRepository();
    await pumpApp(
      tester,
      const ActivityTypesPage(),
      container: _container(repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deixar de oferecer'));
    await tester.pumpAndSettle();

    expect(repository.archivedId, 't1');
  });

  testWidgets('falha ao carregar o clube oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const ActivityTypesPage(),
      container: _container(
        _SpyActivityTypeRepository(),
        clubError: const NetworkFailure(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });
}
