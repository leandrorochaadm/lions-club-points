import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';

/// Access link issued by the platform admin.
abstract interface class AdminAccessLinkRepository {
  Future<Result<IssuedAccessLink>> issue({required String clubId, required String memberId});
}
