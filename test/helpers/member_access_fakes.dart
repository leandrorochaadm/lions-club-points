import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_access_repository.dart';

/// In-memory repository: counts the calls and answers with [mineResult].
class FakeMemberAccessRepository implements MemberAccessRepository {
  int calls = 0;

  Result<MemberAccess?> mineResult = const Result.success(null);

  @override
  Future<Result<MemberAccess?>> mine() async {
    calls++;
    return mineResult;
  }
}
