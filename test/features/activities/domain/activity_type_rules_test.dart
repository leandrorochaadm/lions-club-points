import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/activity_type_rules.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';

ActivityType _type(String id, String name, {DateTime? archivedAt}) =>
    ActivityType(id: id, clubId: 'c1', name: name, defaultPoints: 5, archivedAt: archivedAt);

void main() {
  group('checkInput', () {
    test('should refuse zero points first', () {
      final failure = ActivityTypeRules.checkInput(name: '', defaultPoints: 0);
      expect(failure, isA<ValidationFailure>());
      expect((failure! as ValidationFailure).field, ActivityTypeFields.points);
    });

    test('should refuse blank name', () {
      final failure = ActivityTypeRules.checkInput(name: '   ', defaultPoints: 5);
      expect((failure! as ValidationFailure).field, ActivityTypeFields.name);
      expect(failure.message, S.requiredField);
    });

    test('should accept description with 128 chars', () {
      expect(ActivityTypeRules.checkInput(name: 'A', defaultPoints: 5, description: 'x' * 128), isNull);
    });

    test('should refuse description with 129 chars', () {
      final failure = ActivityTypeRules.checkInput(name: 'A', defaultPoints: 5, description: 'x' * 129);
      expect((failure! as ValidationFailure).field, ActivityTypeFields.description);
      expect(failure.message, S.typeDescriptionTooLong);
    });

    test('should not count surrounding spaces', () {
      expect(
        ActivityTypeRules.checkInput(name: 'A', defaultPoints: 5, description: '  ${'x' * 128}  '),
        isNull,
      );
    });
  });

  group('cleanDescription', () {
    test('should clean blank description to null', () {
      expect(ActivityTypeRules.cleanDescription(null), isNull);
      expect(ActivityTypeRules.cleanDescription('   '), isNull);
    });

    test('should trim text', () {
      expect(ActivityTypeRules.cleanDescription('  oi  '), 'oi');
    });
  });

  group('isNameTaken', () {
    final types = [_type('t1', 'Evento'), _type('t2', 'Antigo', archivedAt: DateTime(2026))];

    test('should refuse duplicated name', () {
      expect(ActivityTypeRules.isNameTaken(types, ' Evento '), isTrue);
    });

    test('should refuse name of archived type', () {
      expect(ActivityTypeRules.isNameTaken(types, 'Antigo'), isTrue);
    });

    test('should accept name differing only in case', () {
      expect(ActivityTypeRules.isNameTaken(types, 'evento'), isFalse);
    });

    test('should ignore exceptId', () {
      expect(ActivityTypeRules.isNameTaken(types, 'Evento', exceptId: 't1'), isFalse);
    });
  });
}
