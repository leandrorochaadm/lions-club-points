import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';

part 'membership_request.freezed.dart';

/// A request to sign up in a club.
@freezed
abstract class MembershipRequest with _$MembershipRequest {
  const factory MembershipRequest({
    required String id,
    required String clubId,
    required String fullName,
    required String whatsApp,
    required MembershipRequestStatus status,
    required DateTime createdAt,
    DateTime? decidedAt,

    /// Filled by the board list; `null` on submission.
    String? clubName,
  }) = _MembershipRequest;
}
