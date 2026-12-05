import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

/// A person of the board of the year of the signed-in member's club who has a WhatsApp.
// REQ-087
class BoardContact extends Equatable {
  const BoardContact({required this.memberId, required this.fullName, required this.role, required this.whatsApp});

  final String memberId;
  final String fullName;
  final ClubRole role;

  /// Digits only, with the area code.
  final String whatsApp;

  @override
  List<Object?> get props => [memberId, fullName, role, whatsApp];
}
