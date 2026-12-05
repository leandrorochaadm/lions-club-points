import 'dart:convert';

import 'package:lions_club_points/features/gamification/domain/repositories/seen_approval_repository.dart';
import 'package:web/web.dart' as web;

/// The seen approved attendances kept in the browser storage, one key per member.
// REQ-080
class SeenApprovalStore implements SeenApprovalRepository {
  SeenApprovalStore();

  static const String _keyPrefix = 'approval-celebration-seen-';

  static String _keyOf(String memberId) => '$_keyPrefix$memberId';

  @override
  Set<String>? seenOf(String memberId) {
    final stored = web.window.localStorage.getItem(_keyOf(memberId));
    if (stored == null) return null;
    try {
      final decoded = jsonDecode(stored);
      if (decoded is List) return {...decoded.whereType<String>()};
    } on FormatException {
      // A damaged value is read as nothing seen, so the member is not treated as new on the device.
    }
    return {};
  }

  @override
  void save(String memberId, Set<String> ids) =>
      web.window.localStorage.setItem(_keyOf(memberId), jsonEncode(ids.toList()));
}
