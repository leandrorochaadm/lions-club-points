import 'package:equatable/equatable.dart';

/// Push subscription of a device, as the server needs it to send a reminder.
// REQ-039
class PushSubscriptionKeys extends Equatable {
  const PushSubscriptionKeys({required this.endpoint, required this.p256dh, required this.auth});

  final String endpoint;
  final String p256dh;
  final String auth;

  @override
  List<Object?> get props => [endpoint, p256dh, auth];
}
