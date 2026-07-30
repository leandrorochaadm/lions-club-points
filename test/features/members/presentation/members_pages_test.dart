import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/pages/members_page.dart';
import 'package:lions_club_points/features/members/presentation/pages/paste_members_page.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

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

/// Repositório-espião: registra o que foi pedido e devolve o [Result]
/// combinado para cada operação, para o teste comandar cada ramo.
class _SpyMemberRepository implements MemberRepository {
  _SpyMemberRepository({
    this.addFailure,
    this.addManyFailure,
    this.renameFailure,
    this.setActiveFailure,
    this.listFailsOnce = false,
  });

  final Failure? addFailure;
  final Failure? addManyFailure;
  final Failure? renameFailure;
  final Failure? setActiveFailure;

  /// Quando `true`, a primeira chamada a [list] falha e as seguintes têm
  /// sucesso — simula uma falha de rede transitória para testar "tentar de
  /// novo", sem depender do retentar automático do próprio Riverpod.
  final bool listFailsOnce;
  int _listAttempts = 0;

  List<({String firstName, String lastName})>? added;
  ({String firstName, String lastName})? addedOne;
  ({String memberId, String firstName, String lastName})? renamed;
  ({String memberId, bool active})? toggled;

  @override
  Future<Result<List<Member>>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  }) async {
    added = names;
    if (addManyFailure != null) {
      return Result<List<Member>>.failure(addManyFailure!);
    }
    return const Result<List<Member>>.success([]);
  }

  @override
  Future<Result<Member>> add({
    required String clubId,
    required String firstName,
    required String lastName,
  }) async {
    addedOne = (firstName: firstName, lastName: lastName);
    if (addFailure != null) return Result<Member>.failure(addFailure!);
    return Result<Member>.success(
      Member(
        id: 'novo',
        clubId: clubId,
        firstName: firstName,
        lastName: lastName,
      ),
    );
  }

  @override
  Future<Result<Member>> rename({
    required String memberId,
    required String firstName,
    required String lastName,
  }) async {
    renamed = (memberId: memberId, firstName: firstName, lastName: lastName);
    if (renameFailure != null) return Result<Member>.failure(renameFailure!);
    return Result<Member>.success(
      Member(
        id: memberId,
        clubId: 'c1',
        firstName: firstName,
        lastName: lastName,
      ),
    );
  }

  @override
  Future<Result<void>> setActive({
    required String memberId,
    required bool active,
  }) async {
    toggled = (memberId: memberId, active: active);
    if (setActiveFailure != null) {
      return Result<void>.failure(setActiveFailure!);
    }
    return const Result<void>.success(null);
  }

  @override
  Future<Result<List<Member>>> list(String clubId) async {
    _listAttempts++;
    if (listFailsOnce && _listAttempts == 1) {
      return const Result<List<Member>>.failure(NetworkFailure());
    }
    return const Result<List<Member>>.success(_members);
  }
}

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
        if (repository != null)
          memberRepositoryProvider.overrideWithValue(repository),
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
            matching: find.byType(ElevatedButton),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('destino: ${Routes.pasteMembers}'), findsOneWidget);
      },
    );

    testWidgets('menu do associado: ver extrato', (tester) async {
      await pumpAppWithRouter(
        tester,
        const MembersPage(),
        container: container(),
        destinations: [Routes.memberStatement],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuStatement('m1')));
      await tester.pumpAndSettle();

      expect(
        find.text('destino: ${Routes.toMemberStatement('m1')}'),
        findsOneWidget,
      );
    });

    testWidgets('menu do associado: editar nome envia a correção', (
      tester,
    ) async {
      final repository = _SpyMemberRepository();
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuRename('m1')));
      await tester.pumpAndSettle();

      final field = find.byKey(MemberNameDialogKeys.nameField);
      expect(field, findsOneWidget);
      // O diálogo abre semeado com o nome atual.
      expect(tester.widget<TextFormField>(field).controller?.text, 'Ana Costa');

      await tester.enterText(field, 'Ana Paula Costa');
      await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
      await tester.pumpAndSettle();

      expect(repository.renamed?.memberId, 'm1');
      expect(repository.renamed?.firstName, 'Ana');
      expect(repository.renamed?.lastName, 'Paula Costa');
    });

    testWidgets('diálogo de nome recusa envio sem sobrenome', (tester) async {
      final repository = _SpyMemberRepository();
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuRename('m1')));
      await tester.pumpAndSettle();

      final field = find.byKey(MemberNameDialogKeys.nameField);
      await tester.enterText(field, 'SóNome');
      await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
      await tester.pumpAndSettle();

      // Não fechou o diálogo, e não chamou o repositório.
      expect(field, findsOneWidget);
      expect(repository.renamed, isNull);
      expect(find.text('Informe nome e sobrenome.'), findsWidgets);
    });

    testWidgets('diálogo de nome: voltar fecha sem enviar', (tester) async {
      final repository = _SpyMemberRepository();
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuRename('m1')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MemberNameDialogKeys.backButton));
      await tester.pumpAndSettle();

      expect(find.byKey(MemberNameDialogKeys.nameField), findsNothing);
      expect(repository.renamed, isNull);
    });

    testWidgets('menu do associado: marcar fora da disputa', (tester) async {
      final repository = _SpyMemberRepository();
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuToggle('m1')));
      await tester.pumpAndSettle();

      expect(repository.toggled?.memberId, 'm1');
      expect(repository.toggled?.active, isFalse);
    });

    testWidgets('menu do associado: trazer de volta à disputa', (tester) async {
      final repository = _SpyMemberRepository();
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuToggle('m3')));
      await tester.pumpAndSettle();

      expect(repository.toggled?.memberId, 'm3');
      expect(repository.toggled?.active, isTrue);
    });

    testWidgets('falha ao alternar disputa mostra a mensagem, tela intacta', (
      tester,
    ) async {
      final repository = _SpyMemberRepository(
        setActiveFailure: const NetworkFailure(),
      );
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuToggle('m1')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Verifique sua internet'), findsOneWidget);
      // A lista continua na tela, sem sumir por causa da falha.
      expect(find.byKey(MembersPageKeys.list), findsOneWidget);
    });

    testWidgets('botão de adicionar associado avulso cadastra um nome', (
      tester,
    ) async {
      final repository = _SpyMemberRepository();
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
      expect(tester.widget<TextFormField>(field).controller?.text, isEmpty);

      await tester.enterText(field, 'João Pereira');
      await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
      await tester.pumpAndSettle();

      expect(repository.addedOne?.firstName, 'João');
      expect(repository.addedOne?.lastName, 'Pereira');
    });

    testWidgets('falha ao cadastrar associado avulso mostra a mensagem', (
      tester,
    ) async {
      final repository = _SpyMemberRepository(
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

    testWidgets('falha ao editar nome mostra a mensagem, tela intacta', (
      tester,
    ) async {
      final repository = _SpyMemberRepository(
        renameFailure: const NetworkFailure(),
      );
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(repository: repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuRename('m1')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(MemberNameDialogKeys.nameField),
        'Ana Paula Costa',
      );
      await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
      await tester.pumpAndSettle();

      expect(repository.renamed?.memberId, 'm1');
      expect(find.textContaining('Verifique sua internet'), findsOneWidget);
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
          memberRepositoryProvider.overrideWithValue(_SpyMemberRepository()),
        ],
      );
      addTearDown(erroringContainer.dispose);

      await pumpApp(tester, const MembersPage(), container: erroringContainer);
      await tester.pumpAndSettle();

      expect(find.textContaining('Verifique sua internet'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byKey(MembersPageKeys.clubAsyncView),
          matching: find.byType(OutlinedButton),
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
              _SpyMemberRepository(listFailsOnce: true),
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
            matching: find.byType(OutlinedButton),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(MembersPageKeys.list), findsOneWidget);
      },
    );
  });

  group('colar lista de nomes', () {
    ProviderContainer container(_SpyMemberRepository repository) =>
        ProviderContainer(
          overrides: [
            currentClubProvider.overrideWith((ref) async => _club),
            memberRepositoryProvider.overrideWithValue(repository),
          ],
        );

    testWidgets('o contador acompanha o que foi colado', (tester) async {
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(_SpyMemberRepository()),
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
      final repository = _SpyMemberRepository();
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
          matching: find.byType(ElevatedButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.added?.length, 1);
      expect(repository.added?.first.firstName, 'Ana');
    });

    testWidgets('sem nome nenhum, o botão fica desabilitado', (tester) async {
      final repository = _SpyMemberRepository();
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(PasteMembersKeys.submitBar),
          matching: find.byType(ElevatedButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.added, isNull);
    });

    testWidgets('falha ao cadastrar mantém o texto colado na tela', (
      tester,
    ) async {
      final repository = _SpyMemberRepository(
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
          matching: find.byType(ElevatedButton),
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
          memberRepositoryProvider.overrideWithValue(_SpyMemberRepository()),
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
          matching: find.byType(OutlinedButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(PasteMembersKeys.namesField), findsOneWidget);
    });
  });
}
