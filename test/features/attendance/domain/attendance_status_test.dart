import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

void main() {
  const apiValues = {
    AttendanceStatus.pending: 'pending',
    AttendanceStatus.approved: 'approved',
    AttendanceStatus.rejected: 'rejected',
    AttendanceStatus.canceled: 'canceled',
  };

  group('AttendanceStatus', () {
    test('should convert every status from and to its api value', () {
      expect(AttendanceStatus.values, apiValues.keys);
      for (final MapEntry(key: status, value: text) in apiValues.entries) {
        expect(status.apiValue, text);
        expect(AttendanceStatus.fromApi(text), status);
      }
    });

    test('should throw for an unknown value', () {
      expect(() => AttendanceStatus.fromApi('unknown'), throwsFormatException);
    });

    // REQ-022: a marked attendance stays pending, counting no points, until the board approves it
    test('should count points only when approved', () {
      expect(AttendanceStatus.values.where((status) => status.countsPoints), [AttendanceStatus.approved]);
    });

    // REQ-046: the board changes a "recusada" attendance to "aprovada"; approved and canceled ones are not approved
    test('should allow approving a pending or rejected attendance', () {
      expect(AttendanceStatus.values.where((status) => status.canBeApproved), [
        AttendanceStatus.pending,
        AttendanceStatus.rejected,
      ]);
    });

    // REQ-036: the board rejects pending attendances
    test('should allow rejecting only a pending attendance', () {
      expect(AttendanceStatus.values.where((status) => status.canBeRejected), [AttendanceStatus.pending]);
    });
  });
}
