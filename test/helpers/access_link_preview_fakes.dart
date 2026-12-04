import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_preview_repository.dart';

class FakeAccessLinkPreviewRepository implements AccessLinkPreviewRepository {
  final List<String> calls = [];

  Result<AccessLinkStatus?> result = const Result.success(AccessLinkStatus.active);

  /// When set, the answer is held until the test completes it.
  Completer<Result<AccessLinkStatus?>>? held;

  @override
  Future<Result<AccessLinkStatus?>> preview(String token) {
    calls.add(token);
    return held?.future ?? Future.value(result);
  }
}
