import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';

/// An activity as the member sees it in their own list.
// REQ-018
class MemberActivity extends Equatable {
  const MemberActivity({required this.activity});

  final Activity activity;

  @override
  List<Object?> get props => [activity];
}
