import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';

void main() {
  group('City', () {
    // REQ-101: two cities with the same IBGE code, name and state are the same value
    test('should be equal by value', () {
      City build({String ibgeCode = '3550308', String name = 'São Paulo', String stateCode = 'SP'}) =>
          City(ibgeCode: ibgeCode, name: name, stateCode: stateCode);

      final city = build();

      expect(city, build());
      expect(city.hashCode, build().hashCode);
      expect(city, isNot(build(ibgeCode: '1100122')));
      expect(city, isNot(build(name: 'Ji-Paraná')));
      expect(city, isNot(build(stateCode: 'RO')));
    });
  });
}
