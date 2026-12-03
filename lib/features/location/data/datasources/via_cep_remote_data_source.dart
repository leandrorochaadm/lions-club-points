import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/location/data/models/via_cep_address_model.dart';

class ViaCepRemoteDataSource with RemoteDataSource {
  const ViaCepRemoteDataSource(this._client);

  final http.Client _client;

  static const String baseUrl = 'https://viacep.com.br/ws';

  // REQ-101
  Future<ViaCepAddressModel> fetch(String digits) => run(() async {
    final response = await _client.get(Uri.parse('$baseUrl/$digits/json/'));
    // Decoded from bytes: without a charset, response.body would break accents.
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return ViaCepAddressModel.fromJson(json);
  });
}
