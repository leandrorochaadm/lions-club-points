import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/membership_request/data/models/membership_request_model.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';

void main() {
  group('MembershipRequestModel', () {
    final createdAt = DateTime.utc(2026, 12, 3, 23);
    final decidedAt = DateTime.utc(2026, 12, 4, 12);

    // REQ-010: a membership_request row becomes a pending request with name, WhatsApp and Club
    test('should map a pending row to MembershipRequest', () {
      final model = MembershipRequestModel.fromJson(const {
        'id': 'r1',
        'club_id': 'club-de',
        'full_name': 'João Silva',
        'whatsapp': '69999990001',
        'status': 'pending',
        'created_at': '2026-12-03T23:00:00.000Z',
        'decided_at': null,
      });

      expect(
        model.toEntity(),
        MembershipRequest(
          id: 'r1',
          clubId: 'club-de',
          fullName: 'João Silva',
          whatsApp: '69999990001',
          status: MembershipRequestStatus.pending,
          createdAt: createdAt,
        ),
      );
    });

    // REQ-010: a decided row keeps the status and the decision time
    test('should map the decision time of a decided row', () {
      final model = MembershipRequestModel.fromJson(const {
        'id': 'r1',
        'club_id': 'club-de',
        'full_name': 'João Silva',
        'whatsapp': '69999990001',
        'status': 'approved',
        'created_at': '2026-12-03T23:00:00.000Z',
        'decided_at': '2026-12-04T12:00:00.000Z',
      });

      expect(model.status, MembershipRequestStatus.approved);
      expect(model.toEntity().decidedAt, decidedAt);
    });

    // REQ-010: two models with the same fields are the same request
    test('should compare by value', () {
      MembershipRequestModel build({
        String id = 'r1',
        String clubId = 'club-de',
        String fullName = 'João Silva',
        String whatsApp = '69999990001',
        MembershipRequestStatus status = MembershipRequestStatus.pending,
        DateTime? created,
        DateTime? decided,
      }) => MembershipRequestModel(
        id: id,
        clubId: clubId,
        fullName: fullName,
        whatsApp: whatsApp,
        status: status,
        createdAt: created ?? createdAt,
        decidedAt: decided,
      );

      expect(build(), build());
      expect(build().hashCode, build().hashCode);
      expect(build(id: 'r2'), isNot(build()));
      expect(build(clubId: 'club-centro'), isNot(build()));
      expect(build(fullName: 'Maria Souza'), isNot(build()));
      expect(build(whatsApp: '69999990005'), isNot(build()));
      expect(build(status: MembershipRequestStatus.rejected), isNot(build()));
      expect(build(created: decidedAt), isNot(build()));
      expect(build(decided: decidedAt), isNot(build()));
    });
  });
}
