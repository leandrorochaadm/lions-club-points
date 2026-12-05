import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/gamification/data/datasources/board_contact_remote_data_source.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/board_contact_repository.dart';

// REQ-087
class BoardContactRepositoryImpl implements BoardContactRepository {
  const BoardContactRepositoryImpl(this._remote);

  final BoardContactRemoteDataSource _remote;

  @override
  Future<Result<List<BoardContact>>> ofMyClub() => guard(() => _remote.ofMyClub());
}
