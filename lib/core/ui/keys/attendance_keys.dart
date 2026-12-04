import 'package:flutter/foundation.dart';

/// Keys of the screen with the activities of the member's club.
abstract final class MemberActivitiesKeys {
  static const Key page = Key('member-activities-page');
  static const Key list = Key('member-activities-list');
  static const Key empty = Key('member-activities-empty');
  static Key tile(String activityId) => Key('member-activities-tile-$activityId');
}
