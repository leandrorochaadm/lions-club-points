import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/legacy_error_mapper.dart';
import 'package:pocketbase/pocketbase.dart' show ClientException;

export 'package:lions_club_points/core/error/legacy_error_mapper.dart';

abstract final class _PbStatus {
  static const int network = 0;
  static const int badRequest = 400;
  static const int unauthorized = 401;
  static const int forbidden = 403;
  static const int notFound = 404;
  static const int tooManyRequests = 429;
}

abstract final class _PbErrorCode {
  static const String notUnique = 'validation_not_unique';
  static const Set<String> duplicateId = {
    'validation_not_unique',
    'validation_pk_not_unique',
    'validation_invalid_or_existing_id',
  };
}

abstract final class _PbBody {
  static const String data = 'data';
  static const String code = 'code';
  static const String requests = 'requests';
  static const String response = 'response';
  static const String status = 'status';
}

abstract final class _PbField {
  static const String email = 'email';
  static const String id = 'id';
}

const String _authWithPasswordPath = '/auth-with-password';

/// Fronteira **SDK → datasource** do PocketBase: traduz o [ClientException]
/// numa [AppException] tipada, inclusive o erro aninhado de um batch.
///
/// O servidor não levanta regra de negócio (ela fica no domain), por isso só há
/// status HTTP e códigos de validação. Erro que não é [ClientException] vai
/// ao mapper legado, que ainda reconhece o SDK antigo dos testes; o resto vira
/// [UnexpectedException].
AppException mapPocketBaseError(Object error) {
  if (error is AppException) return error;
  if (error is! ClientException) return mapLegacyError(error);

  var status = error.statusCode;
  var body = error.response;

  final Object? rawRequests = _asMap(body[_PbBody.data])?[_PbBody.requests];
  if (rawRequests != null) {
    final inner = _firstBatchResponse(rawRequests, _asMap(rawRequests));
    if (inner == null) return UnexpectedException(cause: error);
    final innerStatus = inner[_PbBody.status];
    status = innerStatus is int ? innerStatus : status;
    body = inner;
  }

  if (status == _PbStatus.network) return NetworkException(cause: error);

  if (status == _PbStatus.badRequest) {
    if (error.url?.path.endsWith(_authWithPasswordPath) ?? false) {
      return AuthenticationException(cause: error);
    }
    final data = _asMap(body[_PbBody.data]);
    if (data == null || data.isEmpty) {
      return PermissionDeniedException(cause: error);
    }
    return _fromValidation(data, error);
  }

  return switch (status) {
    _PbStatus.unauthorized => AuthenticationException(cause: error),
    _PbStatus.forbidden => PermissionDeniedException(cause: error),
    _PbStatus.notFound => NotFoundException(cause: error),
    _PbStatus.tooManyRequests => NetworkException(cause: error),
    _ => UnexpectedException(cause: error),
  };
}

AppException _fromValidation(Map<String, dynamic> data, ClientException error) {
  bool isCode(String field, Set<String> codes) {
    final code = _asMap(data[field])?[_PbBody.code];
    return code is String && codes.contains(code);
  }

  if (isCode(_PbField.email, const {_PbErrorCode.notUnique})) {
    return AccountTakenException(cause: error);
  }
  if (isCode(_PbField.id, _PbErrorCode.duplicateId)) {
    return DuplicateException(field: _PbField.id, cause: error);
  }
  for (final field in data.keys) {
    if (isCode(field, const {_PbErrorCode.notUnique})) {
      return DuplicateException(field: field, cause: error);
    }
  }
  return ValidationException(field: data.keys.first, cause: error);
}

/// Resposta da primeira sub-requisição que falhou num batch (menor índice).
Map<String, dynamic>? _firstBatchResponse(
  Object rawRequests,
  Map<String, dynamic>? asMap,
) {
  final List<Object?> entries;
  if (rawRequests is List) {
    entries = rawRequests;
  } else if (asMap != null) {
    final keys = asMap.keys.toList()
      ..sort((a, b) {
        final ia = int.tryParse(a);
        final ib = int.tryParse(b);
        if (ia != null && ib != null) return ia.compareTo(ib);
        if (ia != null) return -1;
        if (ib != null) return 1;
        return a.compareTo(b);
      });
    entries = [for (final key in keys) asMap[key]];
  } else {
    return null;
  }
  for (final entry in entries) {
    final response = _asMap(_asMap(entry)?[_PbBody.response]);
    if (response != null) return response;
  }
  return null;
}

Map<String, dynamic>? _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, v) => MapEntry(key.toString(), v));
  }
  return null;
}
