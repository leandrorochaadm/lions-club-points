import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_error.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_request_repository.dart';

/// Validates a membership request and sends it only when it is right.
class SubmitMembershipRequest {
  const SubmitMembershipRequest(this._repository);

  final MembershipRequestRepository _repository;

  /// The first problem of the request, or `null` when it can be sent.
  MembershipRequestError? validate({
    required String fullName,
    required String password,
    required String passwordConfirmation,
  }) {
    // REQ-010
    if (Member.splitFullName(fullName) == null) return MembershipRequestError.fullNameMissing;
    if (!PasswordPolicy.isLongEnough(password)) return MembershipRequestError.passwordTooShort;
    if (!PasswordPolicy.confirms(password, passwordConfirmation)) return MembershipRequestError.passwordMismatch;
    return null;
  }

  /// Succeeds with `null` when the request was sent, or with the problem that
  /// kept it from being sent.
  // REQ-014: a rejected request does not block a new one, in the same club or in
  // another. The app does not check previous requests: the database only counts
  // `pending` ones (`submit_membership_request` and `whatsapp_in_use`).
  Future<Result<MembershipRequestError?>> call({
    required String clubId,
    required String fullName,
    required String whatsApp,
    required String password,
    required String passwordConfirmation,
  }) async {
    // REQ-010
    final error = validate(fullName: fullName, password: password, passwordConfirmation: passwordConfirmation);
    if (error != null) return Result.success(error);

    final name = Member.splitFullName(fullName)!;
    final result = await _repository.submit(
      clubId: clubId,
      fullName: '${name.firstName} ${name.lastName}',
      whatsApp: Fmt.digits(whatsApp),
      password: password,
    );

    return switch (result) {
      Success(value: MembershipRequestOutcome.submitted) => const Result.success(null),
      // REQ-011
      Success(value: MembershipRequestOutcome.duplicateName) => const Result.success(
        MembershipRequestError.duplicateName,
      ),
      // REQ-012
      Success(value: MembershipRequestOutcome.whatsAppInUse) => const Result.success(
        MembershipRequestError.whatsAppInUse,
      ),
      Failed(:final failure) => Result.failure(failure),
    };
  }
}
