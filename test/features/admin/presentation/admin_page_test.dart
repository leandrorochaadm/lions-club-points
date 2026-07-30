import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/features/admin/data/admin_repository.dart';
import 'package:lions_club_points/features/admin/presentation/admin_page.dart';

import '../../../helpers/pump_app.dart';

/// A área do administrador da plataforma: as três ações excepcionais
/// (bloquear clube, reabrir ano, devolver acesso) sem tocar direto no banco.
///
/// `implements AdminRepository`, e não um mock genérico: a classe real recebe
/// um `SupabaseClient` no construtor, que este teste nunca deveria precisar
/// tocar — `implements` só exige as assinaturas públicas, sem invocar o
/// construtor de verdade.
class _FakeAdminRepository implements AdminRepository {
  _FakeAdminRepository(this.clubs);

  List<AdminClub> clubs;
  Result<void> Function({required String clubId, required bool blocked})?
  onSetBlocked;
  Result<void> Function({required String clubId, required LionsYear year})?
  onReopenYear;

  ({String clubId, bool blocked})? blocked;
  ({String clubId, LionsYear year})? reopened;

  @override
  Future<Result<List<AdminClub>>> listClubs() async =>
      Result<List<AdminClub>>.success(clubs);

  @override
  Future<Result<void>> setBlocked({
    required String clubId,
    required bool blocked,
  }) async {
    this.blocked = (clubId: clubId, blocked: blocked);
    return onSetBlocked?.call(clubId: clubId, blocked: blocked) ??
        const Result<void>.success(null);
  }

  @override
  Future<Result<void>> reopenYear({
    required String clubId,
    required LionsYear year,
  }) async {
    reopened = (clubId: clubId, year: year);
    return onReopenYear?.call(clubId: clubId, year: year) ??
        const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

const _clube = AdminClub(
  id: 'c1',
  name: 'Lions Clube Modelo',
  state: 'RO',
  memberCount: 42,
  isBlocked: false,
);

const _clubeBloqueado = AdminClub(
  id: 'c2',
  name: 'Lions Clube Bloqueado',
  state: 'SP',
  memberCount: 10,
  isBlocked: true,
);

/// O Riverpod 3 reagenda sozinho um provider que falhou. Sem desligar a
/// repetição, o teste termina com um temporizador pendente e o
/// `pumpAndSettle` nunca assenta.
Duration? _semRepetir(int count, Object error) => null;

ProviderContainer _container(_FakeAdminRepository repo, {Object? erro}) =>
    ProviderContainer(
      retry: _semRepetir,
      overrides: [
        if (erro == null)
          adminRepositoryProvider.overrideWithValue(repo)
        else
          adminClubsProvider.overrideWith((ref) async => throw erro),
      ],
    );

void main() {
  testWidgets('lista os clubes com contagem e estado', (tester) async {
    final repo = _FakeAdminRepository([_clube, _clubeBloqueado]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    expect(find.text('Lions Clube Modelo'), findsOneWidget);
    expect(find.textContaining(S.membersCount(42)), findsOneWidget);
    expect(find.textContaining(S.active), findsOneWidget);
    expect(find.textContaining(S.blocked), findsOneWidget);
  });

  testWidgets('quem não é administrador recebe a tela de rota inexistente', (
    tester,
  ) async {
    // A RLS nega o acesso; a área não se anuncia — mesma resposta de rota
    // inexistente, não uma mensagem de "sem permissão".
    final repo = _FakeAdminRepository([]);
    await pumpApp(
      tester,
      const AdminPage(),
      container: _container(repo, erro: const PermissionDenied()),
    );
    await tester.pumpAndSettle();

    expect(find.text(S.adminTitle), findsNothing);
    expect(find.byType(AdminPage), findsOneWidget);
  });

  testWidgets('falha de rede é a tela de erro comum, com tentar de novo', (
    tester,
  ) async {
    // Só `PermissionDenied`/`NotFound` viram a rota inexistente — outra falha
    // continua sendo o `ErrorView` comum, com a chance de tentar de novo.
    var tentativas = 0;
    final container = ProviderContainer(
      retry: _semRepetir,
      overrides: [
        adminClubsProvider.overrideWith((ref) async {
          tentativas++;
          if (tentativas == 1) throw const NetworkFailure();
          return [_clube];
        }),
      ],
    );

    await pumpApp(tester, const AdminPage(), container: container);
    await tester.pumpAndSettle();

    expect(find.text(S.errorTitle), findsOneWidget);
    expect(find.text(S.tryAgain), findsOneWidget);

    await tester.tap(find.text(S.tryAgain));
    await tester.pumpAndSettle();

    expect(find.text(_clube.name), findsOneWidget);
  });

  testWidgets('bloquear um clube pede confirmação e chama o repositório', (
    tester,
  ) async {
    final repo = _FakeAdminRepository([_clube]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.clubMenu(_clube.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.blockClub));
    await tester.pumpAndSettle();

    // O segundo toque é requisito: confirmar antes de tirar o clube do ar.
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();

    expect(repo.blocked, (clubId: _clube.id, blocked: true));
  });

  testWidgets('desbloquear um clube já bloqueado', (tester) async {
    final repo = _FakeAdminRepository([_clubeBloqueado]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.clubMenu(_clubeBloqueado.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.unblockClub));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();

    expect(repo.blocked, (clubId: _clubeBloqueado.id, blocked: false));
  });

  testWidgets('desistir da confirmação não bloqueia nada', (tester) async {
    final repo = _FakeAdminRepository([_clube]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.clubMenu(_clube.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.blockClub));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.back));
    await tester.pumpAndSettle();

    expect(repo.blocked, isNull);
  });

  testWidgets('reabrir um ano pede o ano e depois confirma', (tester) async {
    final repo = _FakeAdminRepository([_clube]);
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.clubMenu(_clube.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.reopenYear));
    await tester.pumpAndSettle();

    // Oferece os últimos anos, do atual para trás.
    final current = LionsYear.fromDate(DateTime.now());
    await tester.tap(find.text(current.label));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();

    expect(repo.reopened, (clubId: _clube.id, year: current));
  });

  testWidgets('falha ao bloquear aparece na faixa de conclusão', (
    tester,
  ) async {
    final repo = _FakeAdminRepository([_clube])
      ..onSetBlocked = ({required clubId, required blocked}) =>
          const Result<void>.failure(NetworkFailure());
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.clubMenu(_clube.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.blockClub));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();

    expect(find.text(const NetworkFailure().message), findsOneWidget);
  });

  testWidgets('falha ao reabrir o ano aparece na faixa de conclusão', (
    tester,
  ) async {
    final repo = _FakeAdminRepository([_clube])
      ..onReopenYear = ({required clubId, required year}) =>
          const Result<void>.failure(NetworkFailure());
    await pumpApp(tester, const AdminPage(), container: _container(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AdminKeys.clubMenu(_clube.id)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.reopenYear));
    await tester.pumpAndSettle();
    final current = LionsYear.fromDate(DateTime.now());
    await tester.tap(find.text(current.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.confirm));
    await tester.pumpAndSettle();

    expect(find.text(const NetworkFailure().message), findsOneWidget);
  });
}
