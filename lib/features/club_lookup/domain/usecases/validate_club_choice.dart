import 'package:lions_club_points/features/club_lookup/domain/entities/club_choice_error.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';

/// Tells whether the choice of the club can go on.
class ValidateClubChoice {
  const ValidateClubChoice();

  ClubChoiceError? call({required City? city}) {
    // REQ-006: without a city there is no way to find the clubs.
    if (city == null) return ClubChoiceError.cityMissing;
    return null;
  }
}
