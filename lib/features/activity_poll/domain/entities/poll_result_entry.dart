import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';

/// A member of the club and their answer to the poll, if any.
// REQ-067
class PollResultEntry extends Equatable {
  const PollResultEntry({required this.memberId, required this.fullName, required this.response, this.whatsApp});

  final String memberId;

  final String fullName;

  /// `null` when the member has not answered yet.
  final PollResponse? response;

  /// REQ-068: WhatsApp of the member's Access, digits only; `null` when the member has no Access.
  final String? whatsApp;

  @override
  List<Object?> get props => [memberId, fullName, response, whatsApp];
}
