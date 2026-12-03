import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/club_choice_error.dart';

extension ClubChoiceErrorLabel on ClubChoiceError {
  String get label => switch (this) {
    ClubChoiceError.cityMissing => S.chooseStateAndCity,
    ClubChoiceError.clubMissing => S.chooseClub,
  };
}
