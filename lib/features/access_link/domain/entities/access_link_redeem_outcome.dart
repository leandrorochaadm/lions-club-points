/// Answer of the database to an access link redemption.
enum AccessLinkRedeemOutcome {
  // REQ-015
  redeemed('redeemed'),
  linkNotValid('link_not_valid'),
  // REQ-012
  whatsAppInUse('whatsapp_in_use');

  const AccessLinkRedeemOutcome(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static AccessLinkRedeemOutcome fromApi(String value) => values.firstWhere(
    (outcome) => outcome.apiValue == value,
    orElse: () => throw FormatException('Unknown access link redeem outcome', value),
  );

  final String apiValue;
}
