import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_request_sign_in_repository.dart';

class FakeMembershipRequestSignInRepository implements MembershipRequestSignInRepository {
  final List<({String whatsApp, String password})> calls = [];

  Result<MembershipRequestStatus?> result = const Result.success(null);

  /// When set, the answer is held until the test completes it.
  Completer<Result<MembershipRequestStatus?>>? held;

  @override
  Future<Result<MembershipRequestStatus?>> signInStatus({required String whatsApp, required String password}) {
    calls.add((whatsApp: whatsApp, password: password));
    return held?.future ?? Future.value(result);
  }
}
