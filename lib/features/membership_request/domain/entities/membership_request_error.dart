/// Why a membership request is not sent.
enum MembershipRequestError {
  // REQ-010
  fullNameMissing,
  // REQ-010
  passwordTooShort,
  // REQ-010
  passwordMismatch,
  // REQ-011
  duplicateName,
  // REQ-012
  whatsAppInUse,
}
