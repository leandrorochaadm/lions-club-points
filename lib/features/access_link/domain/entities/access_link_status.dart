/// Status of an access link, with the outside spelling.
enum AccessLinkStatus {
  active('active'),
  used('used'),
  expired('expired'),
  revoked('revoked');

  const AccessLinkStatus(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static AccessLinkStatus fromApi(String value) => values.firstWhere(
    (status) => status.apiValue == value,
    orElse: () => throw FormatException('Unknown access link status', value),
  );

  final String apiValue;

  /// Whether whoever opens the link is asked for WhatsApp and password.
  // REQ-017: only an active link
  bool get acceptsAccess => switch (this) {
    active => true,
    used || expired || revoked => false,
  };
}
