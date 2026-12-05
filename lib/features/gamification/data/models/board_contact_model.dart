import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';

part 'board_contact_model.g.dart';

/// A `club_board_contacts()` row.
// REQ-087
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class BoardContactModel extends Equatable {
  const BoardContactModel({required this.memberId, required this.fullName, required this.role, required this.whatsApp});

  factory BoardContactModel.fromJson(Map<String, dynamic> json) => _$BoardContactModelFromJson(json);

  final String memberId;
  final String fullName;

  /// `club_role` as sent by the server.
  final String role;

  @JsonKey(name: 'whatsapp')
  final String whatsApp;

  @override
  List<Object?> get props => [memberId, fullName, role, whatsApp];

  BoardContact toEntity() =>
      BoardContact(memberId: memberId, fullName: fullName, role: ClubRole.fromValue(role), whatsApp: whatsApp);
}
