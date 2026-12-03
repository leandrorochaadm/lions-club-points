import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club_lookup/data/models/city_club_model.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';

void main() {
  group('CityClubModel', () {
    // REQ-008: a clubs_in_city row becomes a club of the city, ignoring extra columns
    test('should map the clubs_in_city row to CityClub', () {
      final model = CityClubModel.fromJson(const {'id': 'c1', 'name': 'Lions Clube de Ji-Paraná', 'extra': 1});

      expect(model.id, 'c1');
      expect(model.name, 'Lions Clube de Ji-Paraná');
      expect(model.toEntity(), const CityClub(id: 'c1', name: 'Lions Clube de Ji-Paraná'));
    });

    // REQ-008: two models with the same fields are the same club
    test('should compare by value', () {
      CityClubModel build({String id = 'c1', String name = 'Lions Clube de Ji-Paraná'}) =>
          CityClubModel(id: id, name: name);

      expect(build(), build());
      expect(build().hashCode, build().hashCode);
      expect(build(id: 'c2'), isNot(build()));
      expect(build(name: 'Lions Clube Ji-Paraná Centro'), isNot(build()));
    });
  });
}
