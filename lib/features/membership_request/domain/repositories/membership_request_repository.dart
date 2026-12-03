import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';

abstract interface class MembershipRequestRepository {
  Future<Result<MembershipRequestOutcome>> submit({
    required String clubId,
    required String fullName,
    required String whatsApp,
    required String password,
  });
}
