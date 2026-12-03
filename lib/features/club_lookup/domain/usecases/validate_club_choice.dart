import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/club_choice_error.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';

/// Tells whether the choice of the club can go on.
class ValidateClubChoice {
  const ValidateClubChoice();

  ClubChoiceError? call({required City? city, List<CityClub>? cityClubs, CityClub? club}) {
    // REQ-006: without a city there is no way to find the clubs.
    if (city == null) return ClubChoiceError.cityMissing;
    // REQ-008: once the clubs of the city are listed, one of them must be chosen.
    if (cityClubs != null && club == null) return ClubChoiceError.clubMissing;
    return null;
  }
}
