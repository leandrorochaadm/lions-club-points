import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_sign_in_notice.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_request_sign_in_repository.dart';

/// Decides which notice a refused sign in gets because of a membership request.
class CheckMembershipRequestOnSignIn {
  const CheckMembershipRequestOnSignIn(this._repository);

  final MembershipRequestSignInRepository _repository;

  // REQ-002
  static MembershipRequestSignInNotice? noticeFor(MembershipRequestStatus? status) => switch (status) {
    MembershipRequestStatus.pending => MembershipRequestSignInNotice.pending,
    MembershipRequestStatus.approved => null,
    // The REQ-003 notice is not implemented yet.
    MembershipRequestStatus.rejected => null,
    null => null,
  };

  // REQ-002
  Future<Result<MembershipRequestSignInNotice?>> call({required String whatsApp, required String password}) async {
    final result = await _repository.signInStatus(whatsApp: whatsApp, password: password);
    return switch (result) {
      Success(:final value) => Result.success(noticeFor(value)),
      Failed(:final failure) => Result.failure(failure),
    };
  }
}
