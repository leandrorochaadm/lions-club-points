import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_error.dart';

extension AccessRemovalErrorLabel on AccessRemovalError {
  String get label => switch (this) {
    // REQ-050
    AccessRemovalError.noAccess => S.accessAlreadyRemoved,
  };
}
