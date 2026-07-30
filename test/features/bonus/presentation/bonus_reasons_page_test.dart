import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_reason.dart';
import 'package:lions_club_points/features/bonus/domain/repositories/bonus_repository.dart';
import 'package:lions_club_points/features/bonus/presentation/pages/bonus_reasons_page.dart';
import 'package:lions_club_points/features/bonus/presentation/providers/bonus_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/pump_app.dart';

class _MockBonusReasonRepository extends Mock
    implements BonusReasonRepository {}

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

const _reason = BonusReason(
  id: 'r1',
  clubId: 'c1',
  name: 'Trazer associado novo',
  defaultPoints: 20,
);

const _archivedReason = BonusReason(
  id: 'r2',
  clubId: 'c1',
  name: 'Campanha antiga',
  defaultPoints: 5,
  archivedAt: null,
);

final _archived = _archivedReason.copyWith(archivedAt: DateTime(2025, 1, 1));

ProviderContainer _container({
  Object? clubError,
  Object? reasonsError,
  List<BonusReason> reasons = const [],
  required _MockBonusReasonRepository repository,
}) => ProviderContainer(
  // Sem isto, o Riverpod reagenda sozinho o provider que falhou, e o
  // `pumpAndSettle` nunca assenta.
  retry: (count, error) => null,
  overrides: [
    currentClubProvider.overrideWith((ref) async {
      if (clubError != null) throw clubError;
      return _club;
    }),
    bonusReasonRepositoryProvider.overrideWithValue(repository),
    allBonusReasonsProvider('c1').overrideWith((ref) async {
      if (reasonsError != null) throw reasonsError;
      return reasons;
    }),
  ],
);

void main() {
  setUpAll(() {
    registerFallbackValue(const YearClosed('2026-2027'));
  });

  late _MockBonusReasonRepository repository;

  setUp(() {
    repository = _MockBonusReasonRepository();
  });

  testWidgets('lista os motivos cadastrados com nome e pontos', (tester) async {
    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(reasons: [_reason], repository: repository),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(BonusReasonsKeys.page), findsOneWidget);
    expect(find.text('Trazer associado novo'), findsOneWidget);
    expect(find.text('20 ${S.pointsShort}'), findsOneWidget);
  });

  testWidgets('motivo arquivado aparece com a palavra, não só a cor', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(reasons: [_archived], repository: repository),
    );
    await tester.pumpAndSettle();

    expect(find.text('${_archived.name} (${S.archived})'), findsOneWidget);
  });

  testWidgets('sem motivo cadastrado mostra o estado vazio', (tester) async {
    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(repository: repository),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nada cadastrado ainda'), findsOneWidget);
  });

  testWidgets('falha ao carregar o clube oferece tentar de novo', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(
        clubError: const NetworkFailure(),
        repository: repository,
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
      const BonusReasonsPage(),
      container: _container(
        reasonsError: const NetworkFailure(),
        repository: repository,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('criar um motivo novo chama o repositório e atualiza a lista', (
    tester,
  ) async {
    when(
      () => repository.create(
        clubId: any(named: 'clubId'),
        name: any(named: 'name'),
        defaultPoints: any(named: 'defaultPoints'),
      ),
    ).thenAnswer((_) async => const Result<BonusReason>.success(_reason));

    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(CatalogPageKeys.dialogName),
      'Trazer associado novo',
    );
    await tester.enterText(find.byKey(CatalogPageKeys.dialogPoints), '20');
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    verify(
      () => repository.create(
        clubId: 'c1',
        name: 'Trazer associado novo',
        defaultPoints: 20,
      ),
    ).called(1);
  });

  testWidgets('falha ao criar um motivo aparece na faixa de conclusão', (
    tester,
  ) async {
    when(
      () => repository.create(
        clubId: any(named: 'clubId'),
        name: any(named: 'name'),
        defaultPoints: any(named: 'defaultPoints'),
      ),
    ).thenAnswer(
      (_) async => const Result<BonusReason>.failure(NetworkFailure()),
    );

    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(CatalogPageKeys.dialogName), 'Novo');
    await tester.enterText(find.byKey(CatalogPageKeys.dialogPoints), '10');
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    expect(find.text(const NetworkFailure().message), findsOneWidget);
  });

  testWidgets('editar um motivo existente envia o id dele', (tester) async {
    when(
      () => repository.update(
        id: any(named: 'id'),
        name: any(named: 'name'),
        defaultPoints: any(named: 'defaultPoints'),
      ),
    ).thenAnswer((_) async => const Result<BonusReason>.success(_reason));

    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(reasons: [_reason], repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.rowMenu(_reason.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.edit));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(CatalogPageKeys.dialogName),
      'Trazer associado novo (atualizado)',
    );
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    verify(
      () => repository.update(
        id: 'r1',
        name: 'Trazer associado novo (atualizado)',
        defaultPoints: 20,
      ),
    ).called(1);
  });

  testWidgets('ano encerrado ao salvar aparece na faixa de conclusão', (
    tester,
  ) async {
    when(
      () => repository.create(
        clubId: any(named: 'clubId'),
        name: any(named: 'name'),
        defaultPoints: any(named: 'defaultPoints'),
      ),
    ).thenAnswer(
      (_) async => const Result<BonusReason>.failure(YearClosed('2026-2027')),
    );

    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(CatalogPageKeys.dialogName), 'Novo');
    await tester.enterText(find.byKey(CatalogPageKeys.dialogPoints), '10');
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    expect(find.text(const YearClosed('2026-2027').message), findsOneWidget);
  });

  testWidgets('arquivar um motivo chama o repositório', (tester) async {
    when(
      () => repository.archive(any()),
    ).thenAnswer((_) async => const Result<void>.success(null));

    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(reasons: [_reason], repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.rowMenu(_reason.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.archive));
    await tester.pumpAndSettle();

    verify(() => repository.archive('r1')).called(1);
  });

  testWidgets('falha ao arquivar aparece na faixa de conclusão', (
    tester,
  ) async {
    when(
      () => repository.archive(any()),
    ).thenAnswer((_) async => const Result<void>.failure(NetworkFailure()));

    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(reasons: [_reason], repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.rowMenu(_reason.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.archive));
    await tester.pumpAndSettle();

    expect(find.text(const NetworkFailure().message), findsOneWidget);
  });

  testWidgets('nome em branco não passa da validação', (tester) async {
    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(reasons: [_reason], repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(CatalogPageKeys.dialogPoints), '5');
    await tester.tap(find.byKey(CatalogPageKeys.dialogSave));
    await tester.pumpAndSettle();

    expect(find.text(S.requiredField), findsWidgets);
    verifyNever(
      () => repository.create(
        clubId: any(named: 'clubId'),
        name: any(named: 'name'),
        defaultPoints: any(named: 'defaultPoints'),
      ),
    );
  });

  testWidgets('desistir da criação não chama o repositório', (tester) async {
    await pumpApp(
      tester,
      const BonusReasonsPage(),
      container: _container(reasons: [_reason], repository: repository),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(CatalogPageKeys.addButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(CatalogPageKeys.dialogBack));
    await tester.pumpAndSettle();

    verifyNever(
      () => repository.create(
        clubId: any(named: 'clubId'),
        name: any(named: 'name'),
        defaultPoints: any(named: 'defaultPoints'),
      ),
    );
  });
}
