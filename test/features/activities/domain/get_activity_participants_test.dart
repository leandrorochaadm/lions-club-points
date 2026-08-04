import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/get_activity_participants.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';

const _members = [
  Member(id: 'm1', clubId: 'c1', firstName: 'Zuleica', lastName: 'Alves'),
  Member(id: 'm2', clubId: 'c1', firstName: 'ana', lastName: 'Prado'),
  Member(id: 'm3', clubId: 'c1', firstName: 'Carlos', lastName: 'Souza', active: false),
  Member(id: 'm4', clubId: 'c1', firstName: 'Bruno', lastName: 'Lima'),
];

class _FakeActivityRepository implements ActivityRepository {
  _FakeActivityRepository({this.ids = const {}, this.failure});

  final Set<String> ids;
  final Failure? failure;
  int calls = 0;

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async {
    calls++;
    if (failure != null) return Result.failure(failure!);
    return Result.success(ids);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _FakeMemberRepository implements MemberRepository {
  _FakeMemberRepository({this.failure});

  final Failure? failure;
  int calls = 0;

  @override
  Future<Result<List<Member>>> list(String clubId) async {
    calls++;
    if (failure != null) return Result.failure(failure!);
    return const Result.success(_members);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

Future<Result<List<Member>>> _run(
  _FakeActivityRepository activities,
  _FakeMemberRepository members,
) => GetActivityParticipants(activities, members)(clubId: 'c1', activityId: 'a1');

void main() {
  test('devolve só quem esteve presente, em ordem alfabética', () async {
    final result = await _run(
      _FakeActivityRepository(ids: {'m1', 'm2', 'm4'}),
      _FakeMemberRepository(),
    );

    // Ordem alfabética independe de caixa: 'ana' vem antes de 'Bruno'.
    expect(
      result.valueOrNull?.map((member) => member.fullName).toList(),
      ['ana Prado', 'Bruno Lima', 'Zuleica Alves'],
    );
  });

  test('quem saiu do clube continua na lista de presentes', () async {
    // A saída preserva as presenças já marcadas: apagar o nome de quem esteve
    // na reunião reescreveria a ata.
    final result = await _run(
      _FakeActivityRepository(ids: {'m3'}),
      _FakeMemberRepository(),
    );

    expect(result.valueOrNull?.single.id, 'm3');
  });

  test('sem ninguém marcado, nem lê a lista de associados', () async {
    final members = _FakeMemberRepository();
    final result = await _run(_FakeActivityRepository(), members);

    expect(result.valueOrNull, isEmpty);
    expect(members.calls, 0);
  });

  test('falha ao ler as presenças sobe como falha, sem ler associados', () async {
    final members = _FakeMemberRepository();
    final result = await _run(
      _FakeActivityRepository(failure: const NetworkFailure()),
      members,
    );

    expect(result.failureOrNull, isA<NetworkFailure>());
    expect(members.calls, 0);
  });

  test('falha ao ler os associados sobe como falha', () async {
    final result = await _run(
      _FakeActivityRepository(ids: {'m1'}),
      _FakeMemberRepository(failure: const PermissionDenied()),
    );

    expect(result.failureOrNull, isA<PermissionDenied>());
  });
}
