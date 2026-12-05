/// Address that opens the WhatsApp chat with a Brazilian number.
// REQ-068
abstract final class WhatsAppChat {
  static const String host = 'wa.me';
  static const String brazilCode = '55';

  static final RegExp _nonDigits = RegExp(r'\D');

  /// [number] is the local number with area code, masked or not: `(69) 99999-0004`.
  static Uri uriFor(String number) =>
      Uri(scheme: 'https', host: host, path: '/$brazilCode${number.replaceAll(_nonDigits, '')}');
}
