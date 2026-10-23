import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketbase/pocketbase.dart';

/// Resposta do servidor falso para um pedido.
typedef FakePbHandler = FutureOr<http.Response> Function(PbCall call);

/// Pedido recebido pelo [FakePocketBase], com o corpo já decodificado.
class PbCall {
  PbCall(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final Object? body;

  Map<String, String> get query => uri.queryParameters;
  String? get filter => query['filter'];
  String? get sort => query['sort'];
  String? get expand => query['expand'];
  String? get fields => query['fields'];

  /// Sub-requisições de um `/api/batch` (`method`, `url`, `body`); vazio se o
  /// pedido não é um batch.
  List<Map<String, dynamic>> get batchRequests {
    final b = body;
    if (b is! Map || b['requests'] is! List) return const [];
    return [
      for (final r in b['requests'] as List) Map<String, dynamic>.from(r as Map),
    ];
  }
}

/// Servidor falso de PocketBase para os testes de dados: registra o que o
/// datasource pediu e responde com o que o teste mandar.
///
/// Não serve para listas de 500 itens ou mais: o `perPage` fixo de [listPage]
/// é maior que a lista para o `getFullList` parar na primeira página.
class FakePocketBase {
  FakePocketBase({FakePbHandler? onRequest}) : _onRequest = onRequest ?? ((_) => json(listPage(const [])));

  static const String baseUrl = 'http://pb.test';

  final FakePbHandler _onRequest;
  final List<PbCall> calls = [];

  PbCall get lastCall => calls.last;

  late final PocketBase client = PocketBase(
    baseUrl,
    httpClientFactory: () => MockClient((request) async {
      final raw = request.body;
      final call = PbCall(
        request.method,
        request.url,
        raw.isEmpty ? null : jsonDecode(raw),
      );
      calls.add(call);
      final response = await _onRequest(call);
      return http.Response(
        response.body,
        response.statusCode,
        headers: response.headers,
        request: request,
      );
    }),
  );

  static http.Response json(Object? body, {int status = 200}) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  static Map<String, dynamic> listPage(List<Map<String, dynamic>> items, {int? totalItems}) => {
    'page': 1,
    'perPage': 500,
    'totalPages': 1,
    'totalItems': totalItems ?? items.length,
    'items': items,
  };

  static Map<String, dynamic> errorBody(int status, {Map<String, dynamic> data = const {}}) => {
    'status': status,
    'message': 'x',
    'data': data,
  };

  static Map<String, dynamic> batchError(int index, Map<String, dynamic> response) => errorBody(
    400,
    data: {
      'requests': {
        '$index': {'code': 'batch_request_failed', 'message': 'x', 'response': response},
      },
    },
  );

  static Map<String, dynamic> notUnique(String field) => {
    field: {'code': 'validation_not_unique', 'message': 'x'},
  };
}
