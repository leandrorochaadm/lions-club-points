import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/data/datasources/club_directory_remote_data_source.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';

class ClubDirectoryRepositoryImpl implements ClubDirectoryRepository {
  const ClubDirectoryRepositoryImpl(this._remote);

  final ClubDirectoryRemoteDataSource _remote;

  @override
  Future<Result<List<Club>>> allClubs() => guard(() async => (await _remote.all()).map((m) => m.toEntity()).toList());
}
