import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_whatsapp_repository.dart';

/// In-memory repository: records the asked members and answers with [result].
class FakeMemberWhatsAppRepository implements MemberWhatsAppRepository {
  final List<String> calls = [];

  Result<String?> result = const Result.success(null);

  @override
  Future<Result<String?>> ofMember(String memberId) async {
    calls.add(memberId);
    return result;
  }
}
