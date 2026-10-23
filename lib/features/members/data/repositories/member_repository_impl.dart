import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/members/data/datasources/member_remote_data_source.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/member_names.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';

class MemberRepositoryImpl implements MemberRepository {
  const MemberRepositoryImpl(this._remote);

  final MemberRemoteDataSource _remote;

  static Failure _duplicateName(String? field) => const Duplicate(
    S.memberNameTaken,
    field: MemberNames.field,
  );

  @override
  Future<Result<List<Member>>> list(String clubId) => guard(
    () async => (await _remote.list(clubId)).map((model) => model.toEntity()).toList(),
  );

  @override
  Future<Result<Member>> add({
    required String clubId,
    required String firstName,
    required String lastName,
  }) => guard(
    () async => (await _remote.add(
      clubId: clubId,
      firstName: firstName,
      lastName: lastName,
    )).toEntity(),
    onDuplicate: _duplicateName,
  );

  @override
  Future<Result<List<Member>>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  }) => guard(
    () async => (await _remote.addMany(
      clubId: clubId,
      names: names,
    )).map((model) => model.toEntity()).toList(),
    onDuplicate: _duplicateName,
  );

  @override
  Future<Result<Member>> rename({
    required String memberId,
    required String firstName,
    required String lastName,
  }) => guard(
    () async => (await _remote.rename(
      memberId: memberId,
      firstName: firstName,
      lastName: lastName,
    )).toEntity(),
    notFoundLabel: 'este associado',
    onDuplicate: _duplicateName,
  );

  @override
  Future<Result<void>> setActive({
    required String memberId,
    required bool active,
  }) => guard(
    () => _remote.setActive(memberId: memberId, active: active),
    notFoundLabel: 'este associado',
  );
}
