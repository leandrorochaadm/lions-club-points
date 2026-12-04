import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';

abstract interface class MembershipRequestSignInRepository {
  /// `null` means there is no request with this WhatsApp and password.
  Future<Result<MembershipRequestStatus?>> signInStatus({required String whatsApp, required String password});
}
