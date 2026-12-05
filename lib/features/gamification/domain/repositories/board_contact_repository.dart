import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';

/// Reads the board of the year of the signed-in member's club, only the people who have a WhatsApp.
// REQ-087
abstract interface class BoardContactRepository {
  Future<Result<List<BoardContact>>> ofMyClub();
}
