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

/// Keys of the line that shows the WhatsApp of a member.
abstract final class MemberWhatsAppKeys {
  static const Key tile = Key('member-whatsapp-tile');
}
