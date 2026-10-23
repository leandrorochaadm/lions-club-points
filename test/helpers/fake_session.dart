import 'dart:convert';

/// A JWT-shaped token (`header.payload.signature`, base64url) whose `exp` is
/// [expiresAt], or one day from now.
String fakeJwt({DateTime? expiresAt}) {
  String part(Map<String, Object?> json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final exp = (expiresAt ?? DateTime.now().add(const Duration(days: 1))).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'exp': exp})}.signature';
}

Map<String, dynamic> userRecord({
  String id = 'u1',
  String email = '69999990001@clube.invalid',
  bool mustChangePassword = false,
  bool sawOfficerNotice = false,
}) => {
  'id': id,
  'collectionId': 'users_id',
  'collectionName': 'users',
  'email': email,
  'emailVisibility': true,
  'verified': false,
  'must_change_password': mustChangePassword,
  'saw_officer_notice': sawOfficerNotice,
  'created': '2026-07-01 10:00:00.000Z',
  'updated': '2026-07-01 10:00:00.000Z',
};

Map<String, dynamic> superuserRecord({String id = 's1', String email = 'admin@exemplo.com'}) => {
  'id': id,
  'collectionId': 'superusers_id',
  'collectionName': '_superusers',
  'email': email,
  'emailVisibility': true,
  'verified': true,
  'created': '2026-07-01 10:00:00.000Z',
  'updated': '2026-07-01 10:00:00.000Z',
};

Map<String, dynamic> authResponse(Map<String, dynamic> record, {String? token}) => {
  'token': token ?? fakeJwt(),
  'record': record,
};
