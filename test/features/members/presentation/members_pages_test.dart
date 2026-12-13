import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:go_router/go_router.dart';
import 'package:tekton_core/tekton_core.dart' show AppFab, AppIcons, AppListTile, AppListView, StaggeredEntrance;
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/pages/members_page.dart';
import 'package:lions_club_points/features/members/presentation/pages/paste_members_page.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../helpers/member_repository_fakes.dart';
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
  slug: 'modelo-7k2m',
);

const _members = [
  Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa'),
  Member(id: 'm2', clubId: 'c1', firstName: 'Carlos', lastName: 'Souza'),
  Member(
    id: 'm3',
    clubId: 'c1',
    firstName: 'Pedro',
    lastName: 'Lima',
    active: false,
  ),
];

/// Repositório de clube que falha na primeira chamada e tem sucesso depois —
/// usado só para exercitar "tentar de novo" sem depender do retentar
/// automático do Riverpod (que mantém o provider em `AsyncLoading`, não em
/// `AsyncError`, enquanto insiste sozinho).
class _FlakyClubRepository implements ClubRepository {
  int _attempts = 0;

  @override
  Future<Result<Club>> currentClub() async {
    _attempts++;
    if (_attempts == 1) return const Result<Club>.failure(NetworkFailure());
    return const Result<Club>.success(_club);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

void main() {
  group('lista de associados', () {
    ProviderContainer container({
      List<Member> members = _members,
      MemberRepository? repository,
    }) => ProviderContainer(
      overrides: [
        currentClubProvider.overrideWith((ref) async => _club),
        clubMembersProvider('c1').overrideWith((ref) async => members),
        if (repository != null) memberRepositoryProvider.overrideWithValue(repository),
      ],
    );

    testWidgets('separa quem está na disputa de quem saiu', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container());
      await tester.pumpAndSettle();

      expect(find.byKey(MembersPageKeys.list), findsOneWidget);
      expect(find.text('2 ativos · 1 fora da disputa'), findsOneWidget);
      expect(find.text('FORA DA DISPUTA'), findsOneWidget);
      // Quem saiu leva a palavra ao lado do nome, não só a seção.
      expect(find.text('Pedro Lima (saiu)'), findsOneWidget);
      expect(find.byKey(MembersPageKeys.tile('m1')), findsOneWidget);
      expect(find.byKey(MembersPageKeys.tile('m3')), findsOneWidget);
    });

    testWidgets('should list members with AppListView without double entrance', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container());
      await tester.pumpAndSettle();

      expect(tester.widget(find.byKey(MembersPageKeys.list)), isA<AppListView>());
      for (final member in _members) {
        expect(
          find.ancestor(of: find.byKey(MembersPageKeys.tile(member.id)), matching: find.byType(StaggeredEntrance)),
          findsOneWidget,
        );
      }
      double top(Finder finder) => tester.getTopLeft(finder).dy;
      expect(top(find.text('2 ativos · 1 fora da disputa')), lessThan(top(find.byKey(MembersPageKeys.tile('m1')))));
      expect(
        top(find.text(S.outOfDisputeGroup.toUpperCase())),
        lessThan(top(find.byKey(MembersPageKeys.tile('m3')))),
      );
    });

    testWidgets('clube sem associados oferece colar a lista', (tester) async {
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(members: const []),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nenhum associado cadastrado'), findsOneWidget);
      expect(find.byKey(MembersPageKeys.emptyPasteAction), findsOneWidget);
    });

    testWidgets('tocar num associado navega para o extrato dele', (
      tester,
    ) async {
      await pumpAppWithRouter(
        tester,
        const MembersPage(),
        container: container(),
        destinations: [Routes.memberStatement],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.tile('m1')));
      await tester.pumpAndSettle();

      expect(
        find.text('destino: ${Routes.toMemberStatement('m1')}'),
        findsOneWidget,
      );
    });

    testWidgets('botão de colar lista navega para a tela de colagem', (
      tester,
    ) async {
      await pumpAppWithRouter(
        tester,
        const MembersPage(),
        container: container(),
        destinations: [Routes.pasteMembers],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.pasteButton));
      await tester.pumpAndSettle();

      expect(find.text('destino: ${Routes.pasteMembers}'), findsOneWidget);
    });

    testWidgets(
      'ação de colar lista no estado vazio também navega para a colagem',
      (tester) async {
        await pumpAppWithRouter(
          tester,
          const MembersPage(),
          container: container(members: const []),
          destinations: [Routes.pasteMembers],
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byKey(MembersPageKeys.emptyPasteAction),
            matching: find.byType(TextButton),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('destino: ${Routes.pasteMembers}'), findsOneWidget);
      },
    );

    // Each member is a line with an arrow; the actions are on the member screen
    testWidgets('should show each member as a tile with a chevron and no menu', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container());
      await tester.pumpAndSettle();

      for (final id in ['m1', 'm2', 'm3']) {
        final tile = find.byKey(MembersPageKeys.tile(id));
        expect(find.descendant(of: tile, matching: find.byType(AppListTile)), findsNothing);
        expect(tester.widget(tile), isA<AppListTile>());
        expect(
          find.descendant(of: tile, matching: find.byIcon(AppIcons.chevronRight.regular)),
          findsOneWidget,
          reason: id,
        );
      }
      expect(find.byType(PopupMenuButton<Object?>), findsNothing);
      expect(find.text('Pedro Lima ${S.leftClub}'), findsOneWidget);
    });

    // `push`: the back arrow of the member screen returns to the list
    testWidgets('should push the member statement when tapping a member', (tester) async {
      await pumpAppWithRouter(
        tester,
        const MembersPage(),
        container: container(),
        destinations: [Routes.memberStatement],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.tile('m1')));
      await tester.pumpAndSettle();
      expect(find.text('destino: ${Routes.toMemberStatement('m1')}'), findsOneWidget);

      GoRouter.of(tester.element(find.text('destino: ${Routes.toMemberStatement('m1')}'))).pop();
      await tester.pumpAndSettle();
      expect(find.byKey(MembersPageKeys.list), findsOneWidget);
    });

    // Rule 16: "Novo associado" is the floating button; "Colar lista de nomes" stays below
    testWidgets('should add a member from the floating button', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container());
      await tester.pumpAndSettle();

      final fab = find.byKey(MembersPageKeys.addButton);
      expect(tester.widget(fab), isA<AppFab>());
      expect(find.descendant(of: fab, matching: find.text(S.newMember)), findsOneWidget);
      expect(S.newMember, 'Novo associado');
      expect(find.byKey(MembersPageKeys.pasteButton), findsOneWidget);
      expect(tester.getTopLeft(fab).dy, lessThan(tester.getTopLeft(find.byKey(MembersPageKeys.pasteButton)).dy));

      await tester.tap(fab);
      await tester.pumpAndSettle();

      expect(find.byKey(MemberNameDialogKeys.nameField), findsOneWidget);
    });

    testWidgets('should have no add button in the app bar', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container());
      await tester.pumpAndSettle();

      expect(find.descendant(of: find.byType(AppBar), matching: find.byType(IconButton)), findsNothing);
      expect(find.descendant(of: find.byType(AppBar), matching: find.byKey(MembersPageKeys.addButton)), findsNothing);
    });

    testWidgets('should disable the new member button while the club loads', (tester) async {
      await pumpApp(
        tester,
        const MembersPage(),
        container: ProviderContainer(
          overrides: [currentClubProvider.overrideWith((ref) => Completer<Club>().future)],
        ),
      );
      await tester.pump();

      expect(tester.widget<AppFab>(find.byKey(MembersPageKeys.addButton)).onPressed, isNull);
    });

    testWidgets('should keep the last member clear of the floating button', (tester) async {
      final many = [
        for (var i = 0; i < 30; i++) Member(id: 'x$i', clubId: 'c1', firstName: 'Nome$i', lastName: 'Sobrenome'),
      ];
      await pumpApp(tester, const MembersPage(), container: container(members: many));
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.byKey(MembersPageKeys.tile('x29')),
        find.byKey(MembersPageKeys.list),
        const Offset(0, -300),
      );
      await tester.drag(find.byKey(MembersPageKeys.list), const Offset(0, -2000));
      await tester.pumpAndSettle();

      final last = tester.getRect(find.byKey(MembersPageKeys.tile('x29')));
      final fab = tester.getRect(find.byKey(MembersPageKeys.addButton));
      expect(last.bottom, lessThanOrEqualTo(fab.top));
    });

    // Reduce motion: the list shows in place at once
    testWidgets('should show the list at once when reduce motion is on', (tester) async {
      await pumpApp(
        tester,
        const MediaQuery(data: MediaQueryData(disableAnimations: true), child: MembersPage()),
        container: container(),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(MembersPageKeys.tile('m1')), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('botão de adicionar associado avulso cadastra um nome', (
      tester,
    ) async {
      final repository = SpyMemberRepository(
        members: _members,
      );
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.addButton));
      await tester.pumpAndSettle();

      final field = find.byKey(MemberNameDialogKeys.nameField);
      expect(field, findsOneWidget);
      // Diálogo de cadastro avulso começa vazio.
      expect(
        tester.widget<TextFormField>(find.descendant(of: field, matching: find.byType(TextFormField))).controller?.text,
        isEmpty,
      );

      await tester.enterText(field, 'João Pereira');
      await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
      await tester.pumpAndSettle();

      expect(repository.addedOne?.firstName, 'João');
      expect(repository.addedOne?.lastName, 'Pereira');
    });

    testWidgets('falha ao cadastrar associado avulso mostra a mensagem', (
      tester,
    ) async {
      final repository = SpyMemberRepository(
        members: _members,
        addFailure: const NetworkFailure(),
      );
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.addButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(MemberNameDialogKeys.nameField),
        'João Pereira',
      );
      await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
      await tester.pumpAndSettle();

      expect(repository.addedOne?.firstName, 'João');
      expect(find.textContaining('Verifique sua internet'), findsOneWidget);
      // A lista continua na tela, sem sumir por causa da falha.
      expect(find.byKey(MembersPageKeys.list), findsOneWidget);
    });

    testWidgets('estado de erro do clube atual oferece tentar de novo', (
      tester,
    ) async {
      final erroringContainer = ProviderContainer(
        // Sem retentar automaticamente: o teste quer ver a falha assim que
        // ela acontece, não depois do Riverpod insistir sozinho.
        retry: (retryCount, error) => null,
        overrides: [
          clubRepositoryProvider.overrideWithValue(_FlakyClubRepository()),
          memberRepositoryProvider.overrideWithValue(
            SpyMemberRepository(
              members: _members,
            ),
          ),
        ],
      );
      addTearDown(erroringContainer.dispose);

      await pumpApp(tester, const MembersPage(), container: erroringContainer);
      await tester.pumpAndSettle();

      expect(find.textContaining('Verifique sua internet'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byKey(MembersPageKeys.clubAsyncView),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(MembersPageKeys.list), findsOneWidget);
    });

    testWidgets(
      'estado de erro da lista de associados oferece tentar de novo',
      (tester) async {
        final erroringContainer = ProviderContainer(
          retry: (retryCount, error) => null,
          overrides: [
            currentClubProvider.overrideWith((ref) async => _club),
            memberRepositoryProvider.overrideWithValue(
              SpyMemberRepository(members: _members, listFailsOnce: true),
            ),
          ],
        );
        addTearDown(erroringContainer.dispose);

        await pumpApp(
          tester,
          const MembersPage(),
          container: erroringContainer,
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Verifique sua internet'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byKey(MembersPageKeys.listAsyncView),
            matching: find.byType(TextButton),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(MembersPageKeys.list), findsOneWidget);
      },
    );
  });

  group('colar lista de nomes', () {
    ProviderContainer container(SpyMemberRepository repository) => ProviderContainer(
      overrides: [
        currentClubProvider.overrideWith((ref) async => _club),
        memberRepositoryProvider.overrideWithValue(repository),
      ],
    );

    testWidgets('o contador acompanha o que foi colado', (tester) async {
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(
          SpyMemberRepository(
            members: _members,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(PasteMembersKeys.recognizedCount), findsOneWidget);
      expect(find.text('0 nomes reconhecidos'), findsOneWidget);

      await tester.enterText(
        find.byKey(PasteMembersKeys.namesField),
        'Ana Costa\nCarlos Souza\nJoão Pereira',
      );
      await tester.pump();

      expect(find.text('3 nomes reconhecidos'), findsOneWidget);
    });

    testWidgets('linha sem sobrenome fica visível e não é cadastrada', (
      tester,
    ) async {
      final repository = SpyMemberRepository(
        members: _members,
      );
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(repository),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(PasteMembersKeys.namesField),
        'Ana Costa\nCarlos',
      );
      await tester.pump();

      expect(find.text('1 nome reconhecido'), findsOneWidget);
      expect(find.byKey(PasteMembersKeys.rejectedNames), findsOneWidget);
      expect(find.textContaining('Carlos'), findsWidgets);

      await tester.tap(
        find.descendant(
          of: find.byKey(PasteMembersKeys.submitBar),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.added?.length, 1);
      expect(repository.added?.first.firstName, 'Ana');
    });

    testWidgets('sem nome nenhum, o botão fica desabilitado', (tester) async {
      final repository = SpyMemberRepository(
        members: _members,
      );
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(PasteMembersKeys.submitBar),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.added, isNull);
    });

    testWidgets('falha ao cadastrar mantém o texto colado na tela', (
      tester,
    ) async {
      final repository = SpyMemberRepository(
        members: _members,
        addManyFailure: const NetworkFailure(),
      );
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(repository),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(PasteMembersKeys.namesField),
        'Ana Costa\nCarlos Souza',
      );
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byKey(PasteMembersKeys.submitBar),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();

      // O texto continua lá, e a mensagem aparece ao lado da ação.
      expect(find.text('2 nomes reconhecidos'), findsOneWidget);
      expect(find.textContaining('Verifique sua internet'), findsOneWidget);
    });

    testWidgets('estado de erro do clube atual oferece tentar de novo', (
      tester,
    ) async {
      final erroringContainer = ProviderContainer(
        retry: (retryCount, error) => null,
        overrides: [
          clubRepositoryProvider.overrideWithValue(_FlakyClubRepository()),
          memberRepositoryProvider.overrideWithValue(
            SpyMemberRepository(
              members: _members,
            ),
          ),
        ],
      );
      addTearDown(erroringContainer.dispose);

      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: erroringContainer,
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Verifique sua internet'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byKey(PasteMembersKeys.clubAsyncView),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(PasteMembersKeys.namesField), findsOneWidget);
    });
  });
}
