/// Address that opens the phone dialer with a Brazilian number.
// REQ-068
abstract final class PhoneCall {
  static const String scheme = 'tel';
  static const String brazilPrefix = '+55';

  static final RegExp _nonDigits = RegExp(r'\D');

  /// [number] is the local number with area code, masked or not: `(69) 99999-0004`.
  static Uri uriFor(String number) => Uri(scheme: scheme, path: '$brazilPrefix${number.replaceAll(_nonDigits, '')}');
}
