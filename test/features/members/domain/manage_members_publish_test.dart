import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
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

class _Publisher implements PublicSnapshotPublisher {
  final List<(String, int)> calls = [];

  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    calls.add((club.id, year.startYear));
    return const Result<void>.success(null);
  }
}

class _Repo implements MemberRepository {
  _Repo({this.created = const [], this.fails = false});

  final List<Member> created;
  final bool fails;

  @override
  Future<Result<List<Member>>> list(String clubId) async => const Result.success([_m1]);

  @override
  Future<Result<Member>> add({required String clubId, required String firstName, required String lastName}) async =>
      fails
      ? const Result.failure(NetworkFailure())
      : Result.success(Member(id: 'n', clubId: clubId, firstName: firstName, lastName: lastName));

  @override
  Future<Result<List<Member>>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  }) async => Result.success(created);

  @override
  Future<Result<Member>> rename({
    required String memberId,
    required String firstName,
    required String lastName,
  }) async => Result.success(Member(id: memberId, clubId: 'c1', firstName: firstName, lastName: lastName));

  @override
  Future<Result<void>> setActive({required String memberId, required bool active}) async => const Result.success(null);
}

void main() {
  late _Publisher publisher;

  ManageMembers build({List<Member> created = const [], bool fails = false}) => ManageMembers(
    _Repo(created: created, fails: fails),
    publisher: publisher,
    now: () => DateTime(2026, 9, 10),
  );

  setUp(() => publisher = _Publisher());

  test('should publish current year after each write', () async {
    final usecase = build();
    await usecase.add(_club(), 'João', 'Pereira');
    await usecase.rename(_club(), _m1, 'Ana', 'Souza');
    await usecase.setActive(_club(), _m1, false);
    expect(publisher.calls, [('c1', 2026), ('c1', 2026), ('c1', 2026)]);
  });

  test('addMany should publish once', () async {
    final usecase = build(
      created: const [Member(id: 'n', clubId: 'c1', firstName: 'João', lastName: 'Pereira')],
    );
    await usecase.addMany(_club(), [(firstName: 'João', lastName: 'Pereira')]);
    expect(publisher.calls, [('c1', 2026)]);
  });

  test('addMany should not publish when nothing was created', () async {
    final usecase = build();
    await usecase.addMany(_club(), [(firstName: 'Ana', lastName: 'Costa')]);
    await usecase.addMany(_club(), const []);
    expect(publisher.calls, isEmpty);
  });

  test('should not publish when member write fails', () async {
    final blocked = await build().add(_club(blockedAt: DateTime(2027)), 'João', 'Pereira');
    final empty = await build().add(_club(), ' ', 'Pereira');
    final dup = await build().add(_club(), 'Ana', 'Costa');
    final net = await build(fails: true).add(_club(), 'João', 'Pereira');
    expect(blocked.failureOrNull, isA<ClubBlocked>());
    expect(empty.failureOrNull, isA<ValidationFailure>());
    expect(dup.failureOrNull, isA<Duplicate>());
    expect(net.failureOrNull, isA<NetworkFailure>());
    expect(publisher.calls, isEmpty);
  });
}
