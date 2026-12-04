import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';

/// One page of the attendances of the signed-in member.
// REQ-027
class AttendancePage extends Equatable {
  const AttendancePage({required this.items, required this.hasMore});

  final List<Attendance> items;

  /// Whether there are attendances after this page.
  final bool hasMore;

  @override
  List<Object?> get props => [items, hasMore];
}
