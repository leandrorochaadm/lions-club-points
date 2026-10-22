import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/write_guard.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/member_names.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';

/// Toda escrita de associado passa por aqui, com as travas que eram gatilho e
/// constraint: clube bloqueado, nome obrigatório e nome único no clube.
///
/// Substitui as chamadas diretas das telas ao repositório. Ordem em todos os
/// métodos: bloqueio, validação, leitura, escrita.
class ManageMembers {
  const ManageMembers(this._members);

  final MemberRepository _members;

  static const _requiredName = ValidationFailure(S.fullNameRequired, field: MemberNames.field);
  static const _takenName = Duplicate(S.memberNameTaken, field: MemberNames.field);

  Future<Result<Member>> add(Club club, String firstName, String lastName) async {
    final blocked = WriteGuard.check(club: club);
    if (blocked != null) return Result.failure(blocked);
    final name = MemberNames.clean(firstName, lastName);
    if (name == null) return const Result.failure(_requiredName);

    final listed = await _members.list(club.id);
    switch (listed) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        if (MemberNames.isTaken(value, name)) return const Result.failure(_takenName);
    }
    return _members.add(clubId: club.id, firstName: name.firstName, lastName: name.lastName);
  }

  /// Os nomes já cadastrados são descartados pelo repositório, não aqui.
  Future<Result<List<Member>>> addMany(Club club, List<MemberName> names) async {
    final blocked = WriteGuard.check(club: club);
    if (blocked != null) return Result.failure(blocked);
    if (names.isEmpty) return const Result.success([]);

    final cleaned = <MemberName>[];
    for (final raw in names) {
      final name = MemberNames.clean(raw.firstName, raw.lastName);
      if (name == null) return const Result.failure(_requiredName);
      cleaned.add(name);
    }
    return _members.addMany(clubId: club.id, names: cleaned);
  }

  Future<Result<Member>> rename(Club club, Member member, String firstName, String lastName) async {
    final blocked = WriteGuard.check(club: club);
    if (blocked != null) return Result.failure(blocked);
    final name = MemberNames.clean(firstName, lastName);
    if (name == null) return const Result.failure(_requiredName);

    final listed = await _members.list(club.id);
    switch (listed) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(:final value):
        if (MemberNames.isTaken(value, name, exceptId: member.id)) return const Result.failure(_takenName);
    }
    return _members.rename(memberId: member.id, firstName: name.firstName, lastName: name.lastName);
  }

  Future<Result<void>> setActive(Club club, Member member, bool active) async {
    final blocked = WriteGuard.check(club: club);
    if (blocked != null) return Result.failure(blocked);
    return _members.setActive(memberId: member.id, active: active);
  }
}
