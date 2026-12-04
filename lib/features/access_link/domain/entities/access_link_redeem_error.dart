/// Why the access was not saved through the access link.
enum AccessLinkRedeemError {
  // REQ-010
  passwordTooShort,
  passwordMismatch,
  // REQ-012
  whatsAppInUse,
  // REQ-015
  linkNotValid,
}
