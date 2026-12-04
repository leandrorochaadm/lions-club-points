import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';

/// Deletion of the access of the signed-in member.
abstract interface class MemberAccessDeletionRepository {
  Future<Result<MemberAccessDeletionOutcome>> deleteMine();
}
