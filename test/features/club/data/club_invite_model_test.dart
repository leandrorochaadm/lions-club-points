import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:pocketbase/pocketbase.dart';

RecordModel _record(Map<String, dynamic> data) => RecordModel({
  'id': 'ab23cd',
  'collectionName': 'club_invite',
  'created': '2027-01-01 10:00:00.000Z',
  ...data,
});

void main() {
  group('ClubInviteModel', () {
    test('maps a claimed partner invite to the entity', () {
      final invite = ClubInviteModel.fromRecord(
        _record({
          'kind': 'partner',
          'role': 'secretary',
          'club': 'c1',
          'club_name': 'Lions A',
          'claimed_at': '2027-02-01 10:00:00.000Z',
          'claimed_by': 'u1',
        }),
      ).toEntity();

      expect(invite.code, 'LIONS-AB23CD');
      expect(invite.kind, InviteKind.partner);
      expect(invite.role, ClubRole.secretary);
      expect(invite.clubId, 'c1');
      expect(invite.isClaimed, isTrue);
      expect(invite.claimedBy, 'u1');
    });

    test('empty fields become null', () {
      final invite = ClubInviteModel.fromRecord(
        _record({'kind': 'founder', 'role': '', 'club': '', 'expires_at': '', 'claimed_at': ''}),
      ).toEntity();

      expect(invite.role, isNull);
      expect(invite.clubId, isNull);
      expect(invite.expiresAt, isNull);
      expect(invite.isClaimed, isFalse);
    });

    test('withFoundedClub fills club id and name', () {
      final invite = ClubInviteModel.fromRecord(
        _record({'kind': 'founder'}),
      ).withFoundedClub(id: 'c9', name: 'Lions B');

      expect(invite.toEntity().clubId, 'c9');
      expect(invite.toEntity().clubName, 'Lions B');
    });

    test('unknown kind fails inside the data layer', () {
      final model = ClubInviteModel.fromRecord(_record({'kind': 'other'}));

      expect(model.toEntity, throwsArgumentError);
    });
  });
}
