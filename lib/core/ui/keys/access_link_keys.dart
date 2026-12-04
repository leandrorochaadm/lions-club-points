// Widget keys — see `core/ui/keys.dart`.

import 'package:flutter/widgets.dart';

/// Keys of the access link page (`AccessLinkPage`) and of its entry point.
abstract final class AccessLinkKeys {
  /// Icon on the bar of the private statement.
  static const Key statementButton = Key('access-link-statement-button');
  static const Key memberName = Key('access-link-member-name');
  static const Key clubName = Key('access-link-club-name');
  static const Key issueButton = Key('access-link-issue-button');
  static const Key card = Key('access-link-card');
  static const Key linkText = Key('access-link-link-text');
  static const Key copyButton = Key('access-link-copy-button');
  static const Key sendButton = Key('access-link-send-button');
  static const Key memberNotFound = Key('access-link-member-not-found');
}
