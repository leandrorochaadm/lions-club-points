// Chaves de widget — ver `core/ui/keys.dart`.

import 'package:flutter/widgets.dart';

/// Chaves da tela de aprovações pendentes (`PendingApprovalsPage`).
abstract final class PendingApprovalsKeys {
  static const Key countCard = Key('pending-approvals-count-card');

  static const Key waitingMembers = Key('pending-approvals-waiting-members');

  static const Key oldestWait = Key('pending-approvals-oldest-wait');

  static const Key list = Key('pending-approvals-list');

  static const Key allCaughtUp = Key('pending-approvals-all-caught-up');

  static Key attendanceGroup(String activityId) => Key('pending-approvals-attendance-group-$activityId');

  static Key attendanceGroupTitle(String activityId) => Key('pending-approvals-attendance-group-title-$activityId');

  static Key attendance(String attendanceId) => Key('pending-approvals-attendance-$attendanceId');

  /// REQ-085: what the member answered in the poll for the day of the attendance.
  static Key pollHint(String attendanceId) => Key('pending-approvals-poll-hint-$attendanceId');

  static Key approveAll(String activityId) => Key('pending-approvals-approve-all-$activityId');

  static Key attendanceApprove(String attendanceId) => Key('pending-approvals-attendance-approve-$attendanceId');

  static Key attendanceReject(String attendanceId) => Key('pending-approvals-attendance-reject-$attendanceId');

  static Key request(String id) => Key('pending-approvals-request-$id');

  static Key approve(String id) => Key('pending-approvals-approve-$id');

  static Key reject(String id) => Key('pending-approvals-reject-$id');
}
