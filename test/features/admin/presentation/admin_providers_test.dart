import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';

import '../admin_fakes.dart';

/// A fronteira **repositório → notifier**.
///
/// É o teste que impede o bug mais caro do projeto: falha engolida, tela em
/// branco. `AsyncError.error` tem de ser **sempre** uma `Failure` tipada — é o
/// que permite à tela decidir o que mostrar pelo tipo, e não pela string da
/// mensagem.
class _RepoQueFalha extends FakeAdminRepository {
  _RepoQueFalha(this.failure);

  final Failure failure;

  @override
  Future<Result<List<AdminClub>>> listClubs() async => Result<List<AdminClub>>.failure(failure);

  @override
  Future<Result<List<AdminInvite>>> listFounderInvites() async => Result<List<AdminInvite>>.failure(failure);

  @override
  Future<Result<AdminClubDetail>> clubDetail(String clubId) async => Result<AdminClubDetail>.failure(failure);
}

Duration? _semRepetir(int count, Object error) => null;

Future<Object?> _erroDe(Future<Object?> leitura) => leitura.then<Object?>((_) => null, onError: (Object e) => e);

void main() {
  ProviderContainer container() {
    final c = ProviderContainer(
      retry: _semRepetir,
      overrides: [
        adminRepositoryProvider.overrideWithValue(_RepoQueFalha(const NetworkFailure())),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('falha ao listar clubes chega como Failure tipada, nunca crua', () async {
    expect(await _erroDe(container().read(adminClubsProvider.future)), isA<Failure>());
  });

  test('falha ao listar convites chega como Failure tipada', () async {
    expect(await _erroDe(container().read(adminInvitesProvider.future)), isA<Failure>());
  });

  test('falha ao abrir o detalhe chega como Failure tipada', () async {
    expect(
      await _erroDe(container().read(adminClubDetailProvider('c1').future)),
      isA<Failure>(),
    );
  });

  test('o sucesso sobe desembrulhado, sem Result na tela', () async {
    // A outra metade do contrato: a tela recebe a entidade, e não um `Result`
    // que a obrigaria a um segundo `switch`.
    final c = ProviderContainer(
      retry: _semRepetir,
      overrides: [
        adminRepositoryProvider.overrideWithValue(FakeAdminRepository(clubs: [clubeModelo])),
      ],
    );
    addTearDown(c.dispose);

    expect(await c.read(adminClubsProvider.future), [clubeModelo]);
  });
}
