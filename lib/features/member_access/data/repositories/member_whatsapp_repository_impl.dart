import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_whatsapp_repository.dart';

class MemberWhatsAppRepositoryImpl implements MemberWhatsAppRepository {
  const MemberWhatsAppRepositoryImpl(this._remote);

  final MemberAccessRemoteDataSource _remote;

  @override
  Future<Result<String?>> ofMember(String memberId) => guard(() => _remote.whatsAppOf(memberId));
}
