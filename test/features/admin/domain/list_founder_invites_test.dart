import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/usecases/list_founder_invites.dart';

import '../admin_fakes.dart';

class _Failing extends FakeAdminRepository {
  @override
  Future<Result<List<AdminInvite>>> listFounderInvites() async =>
      const Result<List<AdminInvite>>.failure(NetworkFailure());
}

void main() {
  final now = DateTime.utc(2026, 10, 21, 12);
  final future = now.add(const Duration(days: 5));

  AdminInvite invite(
    String code, {
    DateTime? createdAt,
    DateTime? expiresAt,
    DateTime? revokedAt,
    DateTime? claimedAt,
    String? clubId,
  }) => AdminInvite(
    code: code,
    createdAt: createdAt,
    expiresAt: expiresAt ?? future,
    revokedAt: revokedAt,
    claimedAt: claimedAt,
    clubId: clubId,
  );

  Future<List<String>> order(List<AdminInvite> invites) async {
    final result = await ListFounderInvites(FakeAdminRepository(invites: invites), () => now).call();
    return result.valueOrNull!.map((i) => i.code).toList();
  }

  test('pendentes vêm antes dos demais, mesmo mais antigos', () async {
    final codes = await order([
      invite('LIONS-EXPIRED', createdAt: DateTime.utc(2026, 10), expiresAt: DateTime.utc(2026, 10, 2)),
      invite('LIONS-REVOKED', createdAt: DateTime.utc(2026, 10, 2), revokedAt: DateTime.utc(2026, 10, 3)),
      invite('LIONS-CLAIMED', createdAt: DateTime.utc(2026, 10, 3), claimedAt: DateTime.utc(2026, 10, 4)),
      invite('LIONS-FOUNDED', createdAt: DateTime.utc(2026, 10, 4), clubId: 'c1'),
      invite('LIONS-PENDING', createdAt: DateTime.utc(2026, 9)),
    ]);
    expect(codes.first, 'LIONS-PENDING');
  });

  test('createdAt decrescente, nulo por último, empate pelo código', () async {
    final codes = await order([
      invite('LIONS-B', createdAt: DateTime.utc(2026, 10)),
      invite('LIONS-NULL'),
      invite('LIONS-NEW', createdAt: DateTime.utc(2026, 10, 10)),
      invite('LIONS-A', createdAt: DateTime.utc(2026, 10)),
    ]);
    expect(codes, ['LIONS-NEW', 'LIONS-A', 'LIONS-B', 'LIONS-NULL']);
  });

  test('expiresAt igual a now conta como vencido', () async {
    final codes = await order([
      invite('LIONS-EDGE', createdAt: DateTime.utc(2026, 10, 20), expiresAt: now),
      invite('LIONS-OPEN', createdAt: DateTime.utc(2026, 10, 1)),
    ]);
    expect(codes, ['LIONS-OPEN', 'LIONS-EDGE']);
  });

  test('lista vazia e falha', () async {
    expect(await order(const []), isEmpty);
    final result = await ListFounderInvites(_Failing(), () => now).call();
    expect(result.failureOrNull, isA<NetworkFailure>());
  });
}
