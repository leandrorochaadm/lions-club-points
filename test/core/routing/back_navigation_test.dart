import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session;

import '../../helpers/route_matches.dart';

/// Toda tela interna precisa ter como voltar.
///
/// No iPhone o app roda instalado, em tela cheia: **não há** botão de voltar do
/// sistema nem barra do navegador. Se a tela não oferece a saída, o usuário
/// fica preso — e a única alternativa dele é fechar o app.
///
/// São duas garantias diferentes, e as duas precisam valer:
///
/// 1. **a pilha** — o endereço casa uma hierarquia de páginas, então voltar
///    devolve à tela de onde se veio (este arquivo);
/// 2. **o destino fixo** — quem abriu um link direto chega sem histórico, e aí
///    a seta usa o endereço pai (`Routes.parentOf`).
class _FakeAuth implements AuthRepository {
  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  bool get mustChangePassword => false;

  @override
  bool get isPlatformAdmin => false;

  /// Sessão nula: o redirecionamento nem é exercitado aqui — o que se mede é a
  /// forma da árvore de rotas, não quem pode alcançá-la.
  @override
  Session? get currentSession => null;

  @override
  Future<Result<void>> signOut() async => const Result<void>.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Endereços concretos de todas as telas internas, com o pai de cada um.
///
/// A lista é a especificação: tela nova entra aqui, e o teste cobra a saída.
const Map<String, String> _telasInternas = {
  // Público, por slug — o ranking é a raiz.
  '/c/modelo-7k2m/2026-2027/pontos': '/c/modelo-7k2m/2026-2027',
  '/c/modelo-7k2m/2026-2027/associado/m1': '/c/modelo-7k2m/2026-2027',

  // Logado — o ranking do clube é a raiz.
  '/clube/associados': '/clube',
  '/clube/associados/colar': '/clube/associados',
  '/clube/associados/m1': '/clube/associados',
  '/clube/associados/m1/link-de-acesso': '/clube/associados/m1',
  '/clube/eventos': '/clube',
  '/clube/eventos/novo': '/clube/eventos',
  '/clube/eventos/a1/editar': '/clube/eventos',
  // REQ-067: the poll result returns to the activities
  '/clube/eventos/a1/enquete': '/clube/eventos',
  '/clube/tipos-evento': '/clube',
  // A tabela de pontos logada volta para o ranking **logado**. Pela rota
  // pública ela voltava para o ranking do visitante, que é a mesma tela sem o
  // menu — e o usuário perdia o acesso a todo o resto do sistema.
  '/clube/tabela-de-pontos': '/clube',
  '/clube/acessos': '/clube',
  '/clube/encerrar-ano': '/clube',
  '/clube/aprovacoes': '/clube',

  // Member — the member home is the root.
  // REQ-018: the activities screen returns to the member home
  '/associado/eventos': '/associado',
  // REQ-052: the poll returns to the member activities
  '/associado/eventos/a1/enquete': '/associado/eventos',
  // REQ-027: my attendances return to the member home
  '/associado/presencas': '/associado',
  // REQ-089: my access returns to the member profile
  '/associado/perfil/meu-acesso': '/associado/perfil',

  // Administração da plataforma — a lista de clubes é a raiz.
  '/admin/clube/c1': '/admin',
};

/// Endereço completo de cada rota da árvore, com o `path` relativo das
/// sub-rotas já recomposto — é a forma em que `Routes` declara os endereços.
List<String> _enderecosDeclarados(List<RouteBase> rotas, String pai) => [
  for (final rota in rotas)
    if (rota is GoRoute) ...[
      _juntar(pai, rota.path),
      ..._enderecosDeclarados(rota.routes, _juntar(pai, rota.path)),
    ] else
      // `ShellRoute` e afins não têm endereço próprio: o pai passa direto.
      ..._enderecosDeclarados(rota.routes, pai),
];

String _juntar(String pai, String filho) {
  if (filho.startsWith('/')) return filho;
  return pai == '/' ? '/$filho' : '$pai/$filho';
}

void main() {
  group('Routes.parentOf — destino quando não há histórico', () {
    _telasInternas.forEach((endereco, pai) {
      test('$endereco volta para $pai', () {
        expect(Routes.parentOf(endereco), pai);
      });
    });

    test('o ranking do clube é fim de linha', () {
      expect(Routes.parentOf(Routes.club), isNull);
    });

    test('o ranking público é fim de linha', () {
      expect(Routes.parentOf('/c/modelo-7k2m/2026-2027'), isNull);
    });

    test('a entrada e a troca de senha são fim de linha', () {
      expect(Routes.parentOf('/'), isNull);
      expect(Routes.parentOf(Routes.newPassword), isNull);
      expect(Routes.parentOf(Routes.registerClub), isNull);
      expect(Routes.parentOf(Routes.admin), isNull);
    });

    // REQ-001: the member home is a root screen, with no back arrow
    test('a tela inicial do associado é fim de linha', () {
      expect(Routes.parentOf(Routes.memberHome), isNull);
    });

    // REQ-089: the profile is a tab of the bar, with no back arrow
    test('o perfil do associado é fim de linha', () {
      expect(Routes.parentOf(Routes.memberProfile), isNull);
    });

    // REQ-106: the board profile is a tab of the bar, with no back arrow
    test('o perfil da Diretoria é fim de linha', () {
      expect(Routes.parentOf(Routes.boardProfile), isNull);
    });

    // REQ-105: back from a board tab opens the ranking
    test('as abas da Diretoria voltam para o ranking', () {
      for (final tab in [Routes.pendingApprovals, Routes.activities, Routes.members]) {
        expect(Routes.parentOf(tab), Routes.club, reason: tab);
      }
    });

    test('segmento intermediário que não é tela é pulado', () {
      // `/clube/eventos/a1` não existe: voltar de "editar" vai para a lista.
      expect(
        Routes.parentOf('/clube/eventos/a1/editar'),
        '/clube/eventos',
      );
    });
  });

  group('Routes.relativeTo — o path relativo da sub-rota', () {
    test('corta o pai e devolve o que sobra', () {
      expect(Routes.relativeTo(Routes.club, Routes.members), 'associados');
      expect(
        Routes.relativeTo(Routes.activities, Routes.editActivity),
        ':id/editar',
      );
      expect(
        Routes.relativeTo(Routes.publicRanking, Routes.publicStatement),
        'associado/:id',
      );
    });

    test('recusa endereço que não está debaixo do pai', () {
      // Em release um `assert` não valeria: o corte sairia no lugar errado e a
      // rota nasceria quebrada sem ninguém perceber.
      expect(
        () => Routes.relativeTo(Routes.activities, Routes.members),
        throwsArgumentError,
      );
    });

    test('recusa o próprio pai — sub-rota precisa ter segmento a mais', () {
      expect(
        () => Routes.relativeTo(Routes.club, Routes.club),
        throwsArgumentError,
      );
    });

    test('recusa prefixo que só casa por acaso na string', () {
      // `/clube/eventos` começa com `/clube/ativ`, mas não é filho dele.
      expect(
        () => Routes.relativeTo('/clube/ativ', Routes.activities),
        throwsArgumentError,
      );
    });
  });

  group('árvore de rotas — a pilha empilha de verdade', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth())],
      );
      addTearDown(container.dispose);
    });

    _telasInternas.forEach((endereco, pai) {
      test('$endereco casa uma pilha com o pai abaixo', () {
        final router = container.read(appRouterProvider);
        addTearDown(router.dispose);

        // Mais de uma página casada é o que torna `Navigator.canPop()`
        // verdadeiro — sem isso a seta de voltar não tem o que fazer. A raiz de
        // uma aba da barra de baixo é a exceção: o voltar do sistema abre a aba
        // inicial e a seta usa `Routes.parentOf`.
        expect(
          pageMatches(router, endereco).length > 1 || isTabRoot(router, endereco),
          isTrue,
          reason: '$endereco caiu como rota solta, sem $pai abaixo na pilha',
        );
      });
    });

    test('todo endereço do roteador está em Routes.all', () {
      // `Routes.all` é mantida à mão, e é dela que `parentOf` depende. Tela nova
      // registrada no roteador e esquecida aqui volta a `null` calada: a seta
      // desaparece e o usuário do iPhone fica preso — o bug que a rota aninhada
      // corrigiu, voltando pela porta dos fundos.
      final router = container.read(appRouterProvider);
      addTearDown(router.dispose);

      final declarados = _enderecosDeclarados(
        router.configuration.routes,
        '/',
      ).toSet();

      expect(
        declarados.difference(Routes.all.toSet()),
        isEmpty,
        reason: 'endereço no roteador que falta em Routes.all',
      );
    });

    test('Routes.all não tem endereço que o roteador não conhece', () {
      // O outro lado da mesma moeda: sobra na lista faz `parentOf` apontar para
      // uma tela que não existe, e a seta leva ao "não encontrado".
      final router = container.read(appRouterProvider);
      addTearDown(router.dispose);

      final declarados = _enderecosDeclarados(
        router.configuration.routes,
        '/',
      ).toSet();

      expect(
        Routes.all.toSet().difference(declarados),
        isEmpty,
        reason: 'endereço em Routes.all que não existe no roteador',
      );
    });
  });
}
