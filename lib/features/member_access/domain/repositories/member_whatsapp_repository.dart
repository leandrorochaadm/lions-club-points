import 'package:lions_club_points/core/error/result.dart';

/// Reads the WhatsApp of a member.
// REQ-041
abstract interface class MemberWhatsAppRepository {
  /// `null` when the server returns no row: the member has no access, or the
  /// reader is not on the board of the club of the member.
  Future<Result<String?>> ofMember(String memberId);
}
