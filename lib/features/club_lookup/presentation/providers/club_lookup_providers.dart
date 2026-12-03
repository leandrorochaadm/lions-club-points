import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club_lookup/data/datasources/club_lookup_remote_data_source.dart';
import 'package:lions_club_points/features/club_lookup/data/repositories/club_lookup_repository_impl.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/domain/repositories/club_lookup_repository.dart';
import 'package:lions_club_points/features/club_lookup/domain/usecases/find_city_clubs.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'club_lookup_providers.g.dart';

@Riverpod(keepAlive: true)
ClubLookupRemoteDataSource clubLookupRemoteDataSource(Ref ref) =>
    ClubLookupRemoteDataSource(ref.watch(supabaseClientProvider));

@Riverpod(keepAlive: true)
ClubLookupRepository clubLookupRepository(Ref ref) =>
    ClubLookupRepositoryImpl(ref.watch(clubLookupRemoteDataSourceProvider));

@riverpod
FindCityClubs findCityClubs(Ref ref) => FindCityClubs(ref.watch(clubLookupRepositoryProvider));

@riverpod
Future<List<CityClub>> cityClubs(Ref ref, String cityIbgeCode) =>
    ref.watch(findCityClubsProvider).call(cityIbgeCode).unwrap();
