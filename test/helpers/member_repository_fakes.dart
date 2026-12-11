import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';

/// Repositório-espião: registra o que foi pedido e devolve o [Result]
/// combinado para cada operação, para o teste comandar cada ramo.
class SpyMemberRepository implements MemberRepository {
  SpyMemberRepository({
    required this.members,
    this.addFailure,
    this.addManyFailure,
    this.renameFailure,
    this.setActiveFailure,
    this.listFailsOnce = false,
  });

  /// What [list] returns.
  final List<Member> members;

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
    return Result<List<Member>>.success(members);
  }
}
