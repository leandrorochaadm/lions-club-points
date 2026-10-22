import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/write_guard.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/member_names.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';

/// Toda escrita de associado passa por aqui, com as travas que eram gatilho e
/// constraint: clube bloqueado, nome obrigatório e nome único no clube.
///
/// Substitui as chamadas diretas das telas ao repositório. Ordem em todos os
/// métodos: bloqueio, validação, leitura, escrita.
///
/// Depois de uma escrita bem-sucedida publica o snapshot do ano em andamento;
/// `addMany` que não criou ninguém não publica. O resultado devolvido é sempre o
/// da escrita.
class ManageMembers {
  const ManageMembers(this._members, {PublicSnapshotPublisher? publisher, DateTime Function() now = DateTime.now})
    : _publisher = publisher,
      _now = now;

  final MemberRepository _members;
  final PublicSnapshotPublisher? _publisher;
  final DateTime Function() _now;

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
    return _published(club, await _members.add(clubId: club.id, firstName: name.firstName, lastName: name.lastName));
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
    final created = await _members.addMany(clubId: club.id, names: cleaned);
    final nothingNew = created is Success<List<Member>> && created.value.isEmpty;
    return nothingNew ? created : _published(club, created);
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
    return _published(
      club,
      await _members.rename(memberId: member.id, firstName: name.firstName, lastName: name.lastName),
    );
  }

  Future<Result<void>> setActive(Club club, Member member, bool active) async {
    final blocked = WriteGuard.check(club: club);
    if (blocked != null) return Result.failure(blocked);
    return _published(club, await _members.setActive(memberId: member.id, active: active));
  }

  /// Publica o ano em andamento depois de uma escrita bem-sucedida e devolve
  /// sempre o resultado da escrita.
  Future<Result<T>> _published<T>(Club club, Result<T> written) async {
    if (written is Success<T>) {
      await PublicSnapshotRefresh.run(_publisher, club: club, years: [LionsYear.fromDate(_now())]);
    }
    return written;
  }
}
