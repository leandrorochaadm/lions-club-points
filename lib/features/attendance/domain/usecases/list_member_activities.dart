import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_activity_repository.dart';

/// Lists the activities of the member's club. The server chooses the club, and a
/// failure is passed on, never turned into an empty list.
// REQ-018
class ListMemberActivities {
  const ListMemberActivities(this._repository);

  final MemberActivityRepository _repository;

  Future<Result<List<MemberActivity>>> call() => _repository.list();
}
