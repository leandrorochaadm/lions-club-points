import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/club_choice_error.dart';
import 'package:lions_club_points/features/club_lookup/presentation/club_choice_error_label.dart';

void main() {
  group('ClubChoiceErrorLabel', () {
    // REQ-006: a missing city is warned with "Escolha o estado e a cidade."
    test('should label cityMissing with the state and city warning', () {
      expect(ClubChoiceError.cityMissing.label, S.chooseStateAndCity);
      expect(ClubChoiceError.cityMissing.label, 'Escolha o estado e a cidade.');
    });

    // REQ-008: a missing club is warned with "Escolha o seu clube."
    test('should label clubMissing with the club warning', () {
      expect(ClubChoiceError.clubMissing.label, S.chooseClub);
      expect(ClubChoiceError.clubMissing.label, 'Escolha o seu clube.');
    });
  });
}
