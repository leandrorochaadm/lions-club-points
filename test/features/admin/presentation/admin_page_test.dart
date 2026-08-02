import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/presentation/pages/admin_page.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../../../helpers/pump_app.dart';
import '../admin_fakes.dart';

/// A área do administrador da plataforma: emitir convites de fundação e chegar
/// ao clube que precisa de socorro.

/// O Riverpod 3 reagenda sozinho um provider que falhou. Sem desligar a
/// repetição, o teste termina com um temporizador pendente e o `pumpAndSettle`
/// nunca assenta.
Duration? _semRepetir(int count, Object error) => null;

ProviderContainer _container(FakeAdminRepository repo, {Object? erroDeClubes}) => ProviderContainer(
  retry: _semRepetir,
  overrides: [
    adminRepositoryProvider.overrideWithValue(repo),
    if (erroDeClubes != null) adminClubsProvider.overrideWith((ref) async => throw erroDeClubes),
  ],
);

void main() {
  testWidgets('lista os clubes com contagem e estado', (tester) async {
    final repo = FakeAdminRepository(clubs: [clubeModelo, clubeBloqueado]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    expect(find.text('Lions Clube Modelo'), findsOneWidget);
    expect(find.textContaining(S.membersCount(42)), findsOneWidget);
    // Bloqueado dito em palavra, nunca só em cor.
    expect(find.textContaining(S.active), findsOneWidget);
    expect(find.textContaining(S.blocked), findsOneWidget);
  });

  testWidgets('tocar num clube abre o detalhe dele', (tester) async {
    // A linha navega em vez de abrir menu: as ações sobre um clube pedem o
    // contexto que só a tela de detalhe tem.
    final repo = FakeAdminRepository(clubs: [clubeModelo]);
    await pumpAppWithRouter(
      tester,
      const AdminPage(),
      container: _container(repo),
      destinations: [Routes.adminClub],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.clubRow(clubeModelo.id)));
    await tester.pumpAndSettle();

    expect(find.text('destino: /admin/clube/c1'), findsOneWidget);
  });

  testWidgets('quem não é administrador recebe a tela de rota inexistente', (
    tester,
  ) async {
    // A RLS nega o acesso; a área não se anuncia — mesma resposta de rota
    // inexistente, não uma mensagem de "sem permissão".
    final repo = FakeAdminRepository();
    await pumpApp(
      tester,
      const AdminPage(),
      container: _container(repo, erroDeClubes: const PermissionDenied()),
    );
    await tester.pumpAndSettle();

    expect(find.text(S.adminTitle), findsNothing);
    expect(find.text(S.clubNotFoundTitle), findsWidgets);
  });

  group('convites de fundação', () {
    testWidgets('mostra o estado de cada convite em palavra', (tester) async {
      final agora = DateTime.now();
      final repo = FakeAdminRepository(
        clubs: [clubeModelo],
        invites: [
          AdminInvite(
            code: 'LIONS-PEND01',
            note: 'Lions Ji-Paraná',
            expiresAt: agora.add(const Duration(days: 20)),
          ),
          AdminInvite(
            code: 'LIONS-VENCI1',
            note: 'Lions Cacoal',
            expiresAt: agora.subtract(const Duration(days: 1)),
          ),
          AdminInvite(
            code: 'LIONS-FUNDO1',
            note: 'Lions Vilhena',
            clubId: 'c9',
            clubName: 'Lions Clube de Vilhena',
            claimedAt: agora,
          ),
        ],
      );
      await pumpApp(tester, const AdminPage(), container: _container(repo));
      await tester.pumpAndSettle();

      // O título é a anotação: é ela que identifica o convite para quem o
      // emitiu, meses depois.
      expect(find.text('Lions Ji-Paraná'), findsOneWidget);
      expect(find.textContaining(S.founderPending), findsOneWidget);
      expect(find.textContaining(S.founderExpired), findsOneWidget);
      expect(find.textContaining(S.founderFounded('Lions Clube de Vilhena')), findsOneWidget);
    });

    testWidgets('só o convite pendente oferece copiar e cancelar', (tester) async {
      final agora = DateTime.now();
      final repo = FakeAdminRepository(
        clubs: [clubeModelo],
        invites: [
          AdminInvite(code: 'LIONS-PEND01', note: 'em aberto', expiresAt: agora.add(const Duration(days: 5))),
          AdminInvite(code: 'LIONS-VENCI1', note: 'vencido', expiresAt: agora.subtract(const Duration(days: 5))),
          AdminInvite(code: 'LIONS-CANCE1', note: 'cancelado', revokedAt: agora),
        ],
      );
      await pumpApp(tester, const AdminPage(), container: _container(repo));
      await tester.pumpAndSettle();

      expect(find.byKey(AdminKeys.inviteCopyButton('LIONS-PEND01')), findsOneWidget);
      expect(find.byKey(AdminKeys.inviteRevokeButton('LIONS-PEND01')), findsOneWidget);

      // Copiar um código que não funciona mais mandaria alguém para uma porta
      // fechada; cancelar seria pedir ao banco algo que ele recusa.
      expect(find.byKey(AdminKeys.inviteCopyButton('LIONS-VENCI1')), findsNothing);
      expect(find.byKey(AdminKeys.inviteRevokeButton('LIONS-VENCI1')), findsNothing);
      expect(find.byKey(AdminKeys.inviteCopyButton('LIONS-CANCE1')), findsNothing);
    });

    testWidgets('cancelar pede confirmação antes de chamar o repositório', (
      tester,
    ) async {
      final repo = FakeAdminRepository(
        clubs: [clubeModelo],
        invites: [
          AdminInvite(
            code: 'LIONS-PEND01',
            note: 'em aberto',
            expiresAt: DateTime.now().add(const Duration(days: 5)),
          ),
        ],
      );
      await pumpApp(tester, const AdminPage(), container: _container(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AdminKeys.inviteRevokeButton('LIONS-PEND01')));
      await tester.pumpAndSettle();
      // Desistir não cancela nada.
      await tester.tap(find.text(S.back));
      await tester.pumpAndSettle();
      expect(repo.revokedInviteCode, isNull);

      await tester.tap(find.byKey(AdminKeys.inviteRevokeButton('LIONS-PEND01')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.confirm));
      await tester.pumpAndSettle();

      expect(repo.revokedInviteCode, 'LIONS-PEND01');
    });

    testWidgets('lista vazia diz que ainda não há convite', (tester) async {
      final repo = FakeAdminRepository(clubs: [clubeModelo]);
      await pumpApp(tester, const AdminPage(), container: _container(repo));
      await tester.pumpAndSettle();

      expect(find.text(S.founderInvitesEmpty), findsOneWidget);
    });
  });

  testWidgets('falha nos convites não derruba a lista de clubes', (tester) async {
    // As duas seções falham de forma independente: é por isso que cada uma tem
    // o seu `AsyncView`.
    final repo = FakeAdminRepository(clubs: [clubeModelo]);
    final container = ProviderContainer(
      retry: _semRepetir,
      overrides: [
        adminRepositoryProvider.overrideWithValue(repo),
        adminInvitesProvider.overrideWith((ref) async => throw const NetworkFailure()),
      ],
    );

    await pumpApp(tester, const AdminPage(), container: container);
    await tester.pumpAndSettle();

    expect(find.text(clubeModelo.name), findsOneWidget);
    expect(find.text(S.errorTitle), findsOneWidget);
  });

  testWidgets('falha de rede nos clubes é a tela de erro comum, com tentar de novo', (
    tester,
  ) async {
    // Só `PermissionDenied`/`NotFound` viram a rota inexistente — outra falha
    // continua sendo o `ErrorView` comum, com a chance de tentar de novo.
    var tentativas = 0;
    final repo = FakeAdminRepository();
    final container = ProviderContainer(
      retry: _semRepetir,
      overrides: [
        adminRepositoryProvider.overrideWithValue(repo),
        adminClubsProvider.overrideWith((ref) async {
          tentativas++;
          if (tentativas == 1) throw const NetworkFailure();
          return [clubeModelo];
        }),
      ],
    );

    await pumpApp(tester, const AdminPage(), container: container);
    await tester.pumpAndSettle();

    expect(find.text(S.errorTitle), findsOneWidget);

    await tester.tap(find.text(S.tryAgain));
    await tester.pumpAndSettle();

    expect(find.text(clubeModelo.name), findsOneWidget);
  });

  testWidgets('o administrador tem por onde sair', (tester) async {
    // Esta área não tem gaveta, e a saída morava só na gaveta do clube: quem
    // entrava como administrador da plataforma ficava sem saída nenhuma.
    final auth = _FakeAuth();
    final repo = FakeAdminRepository(clubs: [clubeModelo]);
    final container = ProviderContainer(
      retry: _semRepetir,
      overrides: [
        adminRepositoryProvider.overrideWithValue(repo),
        authRepositoryProvider.overrideWithValue(auth),
      ],
    );
    addTearDown(container.dispose);

    // Roteador próprio, e não `pumpAppWithRouter`: o destino aqui é a entrada
    // (`Routes.home`, que é `/`), justamente o caminho onde aquele helper monta
    // a tela em teste — as duas rotas colidiriam.
    final router = GoRouter(
      initialLocation: Routes.admin,
      routes: [
        GoRoute(path: Routes.admin, builder: (context, state) => const AdminPage()),
        GoRoute(
          path: Routes.home,
          builder: (context, state) => Scaffold(body: Text('destino: ${state.uri.path}')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(SignOutKeys.button));
    await tester.pumpAndSettle();

    // Os dois passos, na ordem: encerrar a sessão e sair da área logada.
    expect(auth.saiu, isTrue);
    expect(find.text('destino: ${Routes.home}'), findsOneWidget);
  });
}

/// Autenticação de teste que só sabe sair.
class _FakeAuth implements AuthRepository {
  bool saiu = false;

  @override
  Future<Result<void>> signOut() async {
    saiu = true;
    return const Result<void>.success(null);
  }

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}
