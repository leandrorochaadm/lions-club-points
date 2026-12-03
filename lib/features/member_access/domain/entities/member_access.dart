import 'package:freezed_annotation/freezed_annotation.dart';

part 'member_access.freezed.dart';

/// The access of a member to the app.
@freezed
abstract class MemberAccess with _$MemberAccess {
  const factory MemberAccess({
    required String id,
    required String clubId,
    required String memberId,
    required String whatsApp,
    required DateTime createdAt,
    String? clubName,
    String? clubSlug,
    String? memberName,
  }) = _MemberAccess;
}
