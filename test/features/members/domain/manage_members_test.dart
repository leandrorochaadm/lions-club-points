import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/domain/usecases/manage_members.dart';

Club _club({DateTime? blockedAt}) => Club(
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
  blockedAt: blockedAt,
);

const _m1 = Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa');
const _m2 = Member(id: 'm2', clubId: 'c1', firstName: 'Maria', lastName: 'Silva', active: false);

class _FakeRepository implements MemberRepository {
  _FakeRepository({this.listFailure, this.writeFailure});

  final Failure? listFailure;
  final Failure? writeFailure;
  final List<String> calls = [];
  Object? lastArgs;

  @override
  Future<Result<List<Member>>> list(String clubId) async {
    calls.add('list');
    if (listFailure != null) return Result.failure(listFailure!);
    return const Result.success([_m1, _m2]);
  }

  @override
  Future<Result<Member>> add({required String clubId, required String firstName, required String lastName}) async {
    calls.add('add');
    lastArgs = (firstName, lastName);
    if (writeFailure != null) return Result.failure(writeFailure!);
    return Result.success(Member(id: 'n', clubId: clubId, firstName: firstName, lastName: lastName));
  }

  @override
  Future<Result<List<Member>>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  }) async {
    calls.add('addMany');
    lastArgs = names;
    return const Result.success([]);
  }

  @override
  Future<Result<Member>> rename({required String memberId, required String firstName, required String lastName}) async {
    calls.add('rename');
    lastArgs = (memberId, firstName, lastName);
    return Result.success(Member(id: memberId, clubId: 'c1', firstName: firstName, lastName: lastName));
  }

  @override
  Future<Result<void>> setActive({required String memberId, required bool active}) async {
    calls.add('setActive');
    lastArgs = (memberId, active);
    if (writeFailure != null) return Result.failure(writeFailure!);
    return const Result.success(null);
  }
}

void main() {
  late _FakeRepository repo;
  late ManageMembers usecase;

  void build({Failure? listFailure, Failure? writeFailure}) {
    repo = _FakeRepository(listFailure: listFailure, writeFailure: writeFailure);
    usecase = ManageMembers(repo);
  }

  setUp(build);

  test('blocked club refuses every write without any request', () async {
    final club = _club(blockedAt: DateTime(2027));
    expect((await usecase.add(club, 'João', 'Pereira')).failureOrNull, isA<ClubBlocked>());
    expect((await usecase.addMany(club, [(firstName: 'João', lastName: 'Pereira')])).failureOrNull, isA<ClubBlocked>());
    expect((await usecase.rename(club, _m1, 'João', 'Pereira')).failureOrNull, isA<ClubBlocked>());
    expect((await usecase.setActive(club, _m1, false)).failureOrNull, isA<ClubBlocked>());
    expect(repo.calls, isEmpty);
  });

  test('empty name is a validation failure on the name field', () async {
    for (final result in [await usecase.add(_club(), '  ', 'Costa'), await usecase.rename(_club(), _m1, 'Ana', '')]) {
      final failure = result.failureOrNull;
      expect(failure, isA<ValidationFailure>());
      expect((failure! as ValidationFailure).field, 'name');
      expect(failure.message, S.fullNameRequired);
    }
    expect(repo.calls, isEmpty);
  });

  test('add refuses a taken name, even from an inactive member', () async {
    for (final first in ['Ana', 'Maria']) {
      final last = first == 'Ana' ? 'Costa' : 'Silva';
      final failure = (await usecase.add(_club(), first, last)).failureOrNull;
      expect(failure, isA<Duplicate>());
      expect(failure!.message, S.memberNameTaken);
    }
    expect(repo.calls, ['list', 'list']);
  });

  test('add sends the trimmed name', () async {
    final result = await usecase.add(_club(), ' João ', ' Pereira ');
    expect(result, isA<Success<Member>>());
    expect(repo.lastArgs, ('João', 'Pereira'));
  });

  test('add stops when the list fails', () async {
    build(listFailure: const NetworkFailure());
    expect((await usecase.add(_club(), 'João', 'Pereira')).failureOrNull, isA<NetworkFailure>());
    expect(repo.calls, ['list']);
  });

  test('rename refuses another member name but accepts its own', () async {
    expect((await usecase.rename(_club(), _m1, 'Maria', 'Silva')).failureOrNull, isA<Duplicate>());
    expect(repo.calls, ['list']);
    expect(await usecase.rename(_club(), _m1, 'Ana', 'Costa'), isA<Success<Member>>());
    expect(repo.calls.last, 'rename');
  });

  test('addMany: empty list, empty pair and valid names', () async {
    expect(await usecase.addMany(_club(), const []), isA<Success<List<Member>>>());
    expect(repo.calls, isEmpty);

    final bad = await usecase.addMany(_club(), [(firstName: 'Ana', lastName: ' ')]);
    expect(bad.failureOrNull, isA<ValidationFailure>());
    expect(repo.calls, isEmpty);

    await usecase.addMany(_club(), [(firstName: ' João', lastName: 'Pereira ')]);
    expect(repo.calls, ['addMany']);
    expect(repo.lastArgs, [(firstName: 'João', lastName: 'Pereira')]);
  });

  test('setActive forwards and returns repository failures', () async {
    await usecase.setActive(_club(), _m1, false);
    expect(repo.lastArgs, ('m1', false));

    build(writeFailure: const NetworkFailure());
    expect((await usecase.setActive(_club(), _m1, true)).failureOrNull, isA<NetworkFailure>());
  });
}
