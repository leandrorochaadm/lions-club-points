import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';

/// The access of the signed-in member.
abstract interface class MemberAccessRepository {
  /// `null` when the account has no member access (board, platform admin).
  Future<Result<MemberAccess?>> mine();
}
