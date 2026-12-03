import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/club_choice_error.dart';
import 'package:lions_club_points/features/club_lookup/domain/usecases/validate_club_choice.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';

void main() {
  group('ValidateClubChoice', () {
    // REQ-006: João submits without choosing the city: 0 requests, warning "Escolha o estado e a cidade."
    test('should return cityMissing when no city is chosen', () {
      expect(const ValidateClubChoice()(city: null), ClubChoiceError.cityMissing);
    });

    // REQ-006: with the city "Ji-Paraná", IBGE code 1100122, chosen, there is nothing to warn about
    test('should return null when the city is chosen', () {
      const city = City(ibgeCode: '1100122', name: 'Ji-Paraná', stateCode: 'RO');

      expect(const ValidateClubChoice()(city: city), isNull);
    });
  });
}
