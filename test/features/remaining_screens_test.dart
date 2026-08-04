import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/club/presentation/widgets/club_menu.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/pages/members_page.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import 'helpers_reexport.dart';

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

class _FakeMemberRepository implements MemberRepository {
  ({String firstName, String lastName})? added;

  @override
  Future<Result<Member>> add({
    required String clubId,
    required String firstName,
    required String lastName,
  }) async {
    added = (firstName: firstName, lastName: lastName);
    return Result.success(
      Member(
        id: 'novo',
        clubId: clubId,
        firstName: firstName,
        lastName: lastName,
      ),
    );
  }

  @override
  Future<Result<List<Member>>> list(String clubId) async => const Result.success([
    Member(id: 'm1', clubId: 'c1', firstName: 'Maria', lastName: 'Silva'),
  ]);

  @override
  Future<Result<Member>> rename({
    required String memberId,
    required String firstName,
    required String lastName,
  }) async => const Result.failure(
    Duplicate('Já existe um associado com este nome no clube.'),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _FakeActivityTypeRepository implements ActivityTypeRepository {
  String? archived;
  ({String name, int points})? saved;

  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async => Result.success([
    const ActivityType(
      id: 't1',
      clubId: 'c1',
      name: 'Campanha',
      defaultPoints: 15,
    ),
    ActivityType(
      id: 't2',
      clubId: 'c1',
      name: 'Tipo antigo',
      defaultPoints: 5,
      archivedAt: DateTime(2026, 8),
    ),
  ]);

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async {
    saved = (name: name, points: defaultPoints);
    return Result.success(
      ActivityType(
        id: 'novo',
        clubId: clubId,
        name: name,
        defaultPoints: defaultPoints,
      ),
    );
  }

  @override
  Future<Result<void>> archive(String id) async {
    archived = id;
    return const Result.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _FakeActivityRepository implements ActivityRepository {
  Activity? created;

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    created = Activity(
      id: 'nova',
      clubId: clubId,
      activityTypeId: activityTypeId,
      typeName: name,
      name: name,
      date: date,
      points: points,
    );
    return Result.success(created!);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

void main() {
  // O catálogo de tipos e a conferência dos antigos avulsos saíram deste arquivo.
  // O primeiro tem teste dedicado — `activities/presentation/
  // activity_types_page_test.dart`, com os 31 casos do teto, da descrição e das
  // falhas —, e manter uma cópia rasa aqui só criaria duas versões da mesma
  // afirmação para desencontrar. A segunda deixou de existir: a lista de
  // participações mostra o que antes era avulso, e é ela que a cobre.

  group('cadastro de associado pelo diálogo', () {
    testWidgets('exige nome e sobrenome', (tester) async {
      final repository = _FakeMemberRepository();
      final container = ProviderContainer(
        overrides: [
          currentClubProvider.overrideWith((ref) async => _club),
          memberRepositoryProvider.overrideWithValue(repository),
          clubMembersProvider('c1').overrideWith(
            (ref) async => const [
              Member(
                id: 'm1',
                clubId: 'c1',
                firstName: 'Maria',
                lastName: 'Silva',
              ),
            ],
          ),
        ],
      );

      await pumpApp(tester, const MembersPage(), container: container);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.addButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(MemberNameDialogKeys.nameField),
        'Zuleica',
      );
      await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
      await tester.pumpAndSettle();

      expect(find.text('Informe nome e sobrenome.'), findsWidgets);
      expect(repository.added, isNull);
    });

    testWidgets('cadastra separando nome e sobrenome', (tester) async {
      final repository = _FakeMemberRepository();
      final container = ProviderContainer(
        overrides: [
          currentClubProvider.overrideWith((ref) async => _club),
          memberRepositoryProvider.overrideWithValue(repository),
          clubMembersProvider('c1').overrideWith(
            (ref) async => const [
              Member(
                id: 'm1',
                clubId: 'c1',
                firstName: 'Maria',
                lastName: 'Silva',
              ),
            ],
          ),
        ],
      );

      await pumpApp(tester, const MembersPage(), container: container);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.addButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(MemberNameDialogKeys.nameField),
        'Vera Lúcia do Prado',
      );
      await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
      await tester.pumpAndSettle();

      expect(repository.added?.firstName, 'Vera');
      expect(repository.added?.lastName, 'Lúcia do Prado');
    });
  });

  group('ranking com login', () {
    ProviderContainer container({_FakeActivityRepository? activities}) => ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubYearsProvider('c1').overrideWith((ref) async => [_year]),
        clubRankingProvider('c1', _year).overrideWith(
          (ref) async => Ranking.from(
            year: _year,
            status: YearStatus.open(_year),
            hasActivity: true,
            scores: const [
              MemberScore(
                memberId: 'm1',
                fullName: 'Maria Silva',
                points: 120,
                participations: 12,
              ),
            ],
          ),
        ),
        offeredActivityTypesProvider('c1').overrideWith(
          (ref) async => const [
            ActivityType(
              id: 't1',
              clubId: 'c1',
              name: 'Reunião ordinária',
              defaultPoints: 10,
            ),
          ],
        ),
        activityTypeRepositoryProvider.overrideWithValue(
          _FakeActivityTypeRepository(),
        ),
        if (activities != null) activityRepositoryProvider.overrideWithValue(activities),
      ],
    );

    testWidgets('quem lança vê o menu e as ações', (tester) async {
      await pumpApp(tester, const ClubRankingPage(), container: container());
      await tester.pumpAndSettle();

      expect(find.byKey(RankingKeys.menuButton), findsOneWidget);
      expect(find.byKey(RankingKeys.copyButton), findsOneWidget);
      expect(find.byKey(RankingKeys.downloadButton), findsOneWidget);
      expect(find.byKey(RankingKeys.newMeetingButton), findsOneWidget);
    });

    testWidgets('copiar coloca o texto do ranking na área de transferência', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );

      await pumpApp(tester, const ClubRankingPage(), container: container());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.copyButton));
      await tester.pumpAndSettle();

      expect(copied, contains('Pontos dos associados — ano 2026-2027'));
      expect(copied, contains('Maria Silva'));
      expect(copied, contains('Este endereço é sempre o mesmo.'));
      // A confirmação diz o próximo passo: o app não abre o WhatsApp.
      expect(
        find.text('Ranking copiado. Abra o WhatsApp e cole no grupo.'),
        findsOneWidget,
      );
    });

    testWidgets('navegador que bloqueia a cópia orienta a copiar à mão', (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            throw PlatformException(code: 'permission-denied');
          }
          return null;
        },
      );

      await pumpApp(tester, const ClubRankingPage(), container: container());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.copyButton));
      await tester.pumpAndSettle();

      // O texto do ranking agora vai para o diálogo de `copyToClipboard`, em
      // vez de virar um aviso mandando selecionar algo que não está na tela.
      expect(find.byKey(CopyKeys.manualDialog), findsOneWidget);
      expect(find.byKey(CopyKeys.manualText), findsOneWidget);
    });

    testWidgets('nova reunião cria a atividade com tipo padrão e data de hoje', (
      tester,
    ) async {
      final activities = _FakeActivityRepository();

      await pumpAppWithRouter(
        tester,
        const ClubRankingPage(),
        container: container(activities: activities),
        destinations: const ['/clube/participacoes/:id/editar'],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.newMeetingButton));
      await tester.pumpAndSettle();

      // Um toque cria a atividade e leva **direto** à presença: é o caminho
      // mais usado do sistema, e não passa por formulário nenhum.
      expect(
        find.textContaining('/clube/participacoes/nova/editar'),
        findsOneWidget,
      );

      // O tipo padrão do clube — 'Campanha', primeiro oferecido no dublê — e a
      // data de hoje, sem formulário nenhum.
      expect(activities.created?.name, 'Campanha');
      expect(activities.created?.points, 15);
      expect(activities.created?.date, DateTime(2026, 9, 10));
    });

    testWidgets('o menu do clube leva às telas de lançamento e configuração', (
      tester,
    ) async {
      await pumpApp(tester, const ClubRankingPage(), container: container());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(RankingKeys.menuButton));
      await tester.pumpAndSettle();

      expect(find.byType(ClubMenu), findsOneWidget);
      for (final item in const [
        'Participações',
        'Associados',
        'Tipos de participação',
        'Quem tem acesso',
        'Encerrar o ano',
        'Sair',
      ]) {
        expect(find.text(item), findsOneWidget, reason: item);
      }
      // "Nova participação" não está no menu: é a ação principal, e fica ao
      // alcance do polegar.
      expect(find.widgetWithText(ListTile, S.newMeeting), findsNothing);
    });
  });

  group('tipos do catálogo', () {
    test('o tipo sabe se ainda é oferecido', () {
      // Era `CatalogItem`, um espelho do tipo criado para a tela genérica servir
      // a dois catálogos. Com um catálogo, a tela usa a entidade direto — e o
      // espelho, que precisava ser mantido em sincronia à mão, deixou de existir.
      const offered = ActivityType(
        id: 't1',
        clubId: 'c1',
        name: 'Campanha',
        defaultPoints: 15,
      );
      final archived = ActivityType(
        id: 't2',
        clubId: 'c1',
        name: 'Antigo',
        defaultPoints: 5,
        archivedAt: DateTime(2026, 8),
      );

      expect(offered.isOffered, isTrue);
      expect(archived.isOffered, isFalse);
    });
  });

  group('Result', () {
    test('mapeia o valor preservando a falha', () {
      const sucesso = Result<int>.success(2);
      const falha = Result<int>.failure(NetworkFailure());

      expect(sucesso.map((value) => value * 2).valueOrNull, 4);
      expect(
        falha.map((value) => value * 2).failureOrNull,
        isA<NetworkFailure>(),
      );
    });

    test('igualdade por valor e por tipo de falha', () {
      expect(const Result<int>.success(1), const Result<int>.success(1));
      expect(
        const Result<int>.failure(NetworkFailure()),
        const Result<int>.failure(NetworkFailure()),
      );
      expect(
        const Result<int>.failure(NetworkFailure()).hashCode,
        const Result<int>.failure(NetworkFailure()).hashCode,
      );
      expect(const Result<int>.success(1), isNot(const Result<int>.success(2)));
    });

    test('isSuccess distingue os dois ramos', () {
      expect(const Result<int>.success(1).isSuccess, isTrue);
      expect(const Result<int>.failure(NotFound()).isSuccess, isFalse);
    });
  });
}
