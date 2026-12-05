import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/gamification/data/device/seen_approval_store.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/seen_approval_repository.dart';

void main() {
  group('SeenApprovalStore outside the web', () {
    // REQ-080: first time on the device: no attendance was ever marked as seen for the member
    test('should have nothing seen for a member who never signed in on the device', () {
      final SeenApprovalRepository store = SeenApprovalStore();

      expect(store.seenOf('joao'), isNull);
    });

    // REQ-080: after celebrating, the device keeps that those attendances were seen
    test('should remember the attendances saved as seen', () {
      final store = SeenApprovalStore()..save('joao', {'a1', 'a2'});

      expect(store.seenOf('joao'), {'a1', 'a2'});
    });

    // REQ-080: an empty set still means the member already signed in on the device
    test('should tell an empty set of seen attendances from a first time', () {
      final store = SeenApprovalStore()..save('joao', {});

      expect(store.seenOf('joao'), isNotNull);
      expect(store.seenOf('joao'), isEmpty);
    });

    // REQ-080: the seen attendances are kept apart by member on the same device
    test('should keep the seen attendances apart by member', () {
      final store = SeenApprovalStore()..save('joao', {'a1'});

      expect(store.seenOf('maria'), isNull);

      store.save('maria', {'m1'});

      expect(store.seenOf('joao'), {'a1'});
      expect(store.seenOf('maria'), {'m1'});
    });

    // REQ-080: a new save replaces the seen attendances of the member
    test('should replace the seen attendances of the member on a new save', () {
      final store = SeenApprovalStore()
        ..save('joao', {'a1'})
        ..save('joao', {'a1', 'a2'});

      expect(store.seenOf('joao'), {'a1', 'a2'});
    });
  });
}
