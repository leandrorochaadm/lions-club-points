import 'package:flutter/foundation.dart';

/// Keys of the member home screen.
abstract final class MemberHomeKeys {
  static const Key page = Key('member-home-page');
  static const Key noAccess = Key('member-home-no-access');
  static const Key myAccess = Key('member-home-my-access');
  static const Key activities = Key('member-home-activities');
  static const Key myAttendances = Key('member-home-my-attendances');
  static const Key ranking = Key('member-home-ranking');
}

/// Keys of the "Meu acesso" screen.
abstract final class MyAccessKeys {
  static const Key page = Key('my-access-page');
  static const Key delete = Key('my-access-delete');
  static const Key signOut = Key('my-access-sign-out');
  static const Key whatsApp = Key('my-access-whatsapp');
}

/// Keys of the profile tab of the member.
abstract final class MemberProfileKeys {
  static const Key page = Key('member-profile-page');
  static const Key myAccess = Key('member-profile-my-access');
  static const Key signOut = Key('member-profile-sign-out');
  static const Key version = Key('member-profile-version');
}

/// Keys of the line that shows the WhatsApp of a member.
abstract final class MemberWhatsAppKeys {
  static const Key tile = Key('member-whatsapp-tile');
}

/// Keys of the bottom bar of the member.
abstract final class MemberShellKeys {
  static const Key bar = Key('member-shell-bar');
  static const Key ranking = Key('member-shell-ranking');
  static const Key attendance = Key('member-shell-attendance');
  static const Key statement = Key('member-shell-statement');
  static const Key profile = Key('member-shell-profile');
}

/// Keys of the ranking tab of the member.
abstract final class MemberRankingKeys {
  static const Key page = Key('member-ranking-page');
  static const Key noAccess = Key('member-ranking-no-access');
}
