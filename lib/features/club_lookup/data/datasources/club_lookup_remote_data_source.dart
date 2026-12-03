import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/club_lookup/data/models/city_club_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase access to the clubs of a city.
class ClubLookupRemoteDataSource with RemoteDataSource {
  ClubLookupRemoteDataSource(this._client);

  static const String clubsInCityFunction = 'clubs_in_city';
  static const String cityIbgeCodeParam = 'p_city_ibge_code';

  final SupabaseClient _client;

  Future<List<CityClubModel>> clubsInCity(String cityIbgeCode) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(clubsInCityFunction, params: {cityIbgeCodeParam: cityIbgeCode});
    return [for (final row in rows) CityClubModel.fromJson(row as Map<String, dynamic>)];
  });
}
