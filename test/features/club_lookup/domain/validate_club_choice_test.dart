import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/club_choice_error.dart';
import 'package:lions_club_points/features/club_lookup/domain/usecases/validate_club_choice.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';

const _jiParana = City(ibgeCode: '1100122', name: 'Ji-Paraná', stateCode: 'RO');
const _clubDe = CityClub(id: 'club-de', name: 'Lions Clube de Ji-Paraná');
const _clubs = [_clubDe, CityClub(id: 'club-centro', name: 'Lions Clube Ji-Paraná Centro')];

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

    // REQ-008: with the city "Ji-Paraná" and its clubs not listed yet, there is no club to ask for
    test('should return null when the city clubs are not listed yet', () {
      expect(const ValidateClubChoice()(city: _jiParana, cityClubs: null, club: null), isNull);
    });

    // REQ-008: João submits without choosing the club: 0 requests, warning "Escolha o seu clube."
    test('should return clubMissing when the city clubs are listed and no club is chosen', () {
      expect(const ValidateClubChoice()(city: _jiParana, cityClubs: _clubs), ClubChoiceError.clubMissing);
    });

    // REQ-008: with a listed city that has no club and none chosen, the club is still missing
    test('should return clubMissing when the city has no club and none is chosen', () {
      expect(const ValidateClubChoice()(city: _jiParana, cityClubs: const []), ClubChoiceError.clubMissing);
    });

    // REQ-008: João chooses the Lions Clube de Ji-Paraná: 1 club chosen
    test('should return null when a club is chosen', () {
      expect(const ValidateClubChoice()(city: _jiParana, cityClubs: _clubs, club: _clubDe), isNull);
    });

    // REQ-008: without city and club, the city is warned first
    test('should return cityMissing before clubMissing', () {
      expect(const ValidateClubChoice()(city: null, cityClubs: _clubs), ClubChoiceError.cityMissing);
    });
  });
}
