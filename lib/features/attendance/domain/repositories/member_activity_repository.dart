import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';

/// Reads the activities of the club of the signed-in member.
// REQ-018
abstract interface class MemberActivityRepository {
  Future<Result<List<MemberActivity>>> list();
}
