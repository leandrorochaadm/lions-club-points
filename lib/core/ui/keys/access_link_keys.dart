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
  static const Key validUntil = Key('access-link-valid-until');
  static const Key copyButton = Key('access-link-copy-button');
  static const Key sendButton = Key('access-link-send-button');
  static const Key revokeButton = Key('access-link-revoke-button');
  static const Key memberNotFound = Key('access-link-member-not-found');
  static const Key historySection = Key('access-link-history-section');
  static const Key historyFailed = Key('access-link-history-failed');
  static const Key historyRetry = Key('access-link-history-retry');
  static Key historyItem(String linkId) => Key('access-link-history-$linkId');
  static Key removeAccessButton(String linkId) => Key('access-link-remove-access-$linkId');
}

/// Keys of the page that creates the access through the link (`AccessLinkRedeemPage`).
abstract final class AccessLinkRedeemKeys {
  static const Key form = Key('access-link-redeem-form');
  static const Key whatsApp = Key('access-link-redeem-whatsapp');
  static const Key password = Key('access-link-redeem-password');
  static const Key togglePassword = Key('access-link-redeem-toggle-password');
  static const Key passwordConfirmation = Key('access-link-redeem-password-confirmation');
  static const Key togglePasswordConfirmation = Key('access-link-redeem-toggle-password-confirmation');
  static const Key submitBar = Key('access-link-redeem-submit-bar');
  static const Key checking = Key('access-link-redeem-checking');
  static const Key notValid = Key('access-link-redeem-not-valid');
}
