import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/location/data/models/via_cep_address_model.dart';

class ViaCepRemoteDataSource with RemoteDataSource {
  const ViaCepRemoteDataSource(this._client, {Duration timeout = defaultTimeout}) : _timeout = timeout;

  final http.Client _client;
  final Duration _timeout;

  static const String baseUrl = 'https://viacep.com.br/ws';
  static const Duration defaultTimeout = Duration(seconds: 10);
  static const int okStatus = 200;
  static const int badRequestStatus = 400;

  // REQ-101
  // REQ-102
  Future<ViaCepAddressModel> fetch(String digits) => run(() async {
    final response = await _client.get(Uri.parse('$baseUrl/$digits/json/')).timeout(_timeout);
    if (response.statusCode == badRequestStatus) throw const NotFoundException();
    if (response.statusCode != okStatus) throw const NetworkException();
    // Decoded from bytes: without a charset, response.body would break accents.
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (ViaCepAddressModel.isNotFound(json)) throw const NotFoundException();
    return ViaCepAddressModel.fromJson(json);
  });
}
