import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_request_repository.dart';

class FakeMembershipRequestRepository implements MembershipRequestRepository {
  final List<({String clubId, String fullName, String whatsApp, String password})> calls = [];

  Result<MembershipRequestOutcome> result = const Result.success(MembershipRequestOutcome.submitted);

  /// When set, the answer is held until the test completes it.
  Completer<Result<MembershipRequestOutcome>>? held;

  @override
  Future<Result<MembershipRequestOutcome>> submit({
    required String clubId,
    required String fullName,
    required String whatsApp,
    required String password,
  }) {
    calls.add((clubId: clubId, fullName: fullName, whatsApp: whatsApp, password: password));
    return held?.future ?? Future.value(result);
  }
}
