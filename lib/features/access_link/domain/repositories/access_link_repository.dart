import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';

abstract interface class AccessLinkRepository {
  Future<Result<IssuedAccessLink>> issue(String memberId);
}
