/// Address that opens the WhatsApp chat with a Brazilian number.
// REQ-068
abstract final class WhatsAppChat {
  static const String host = 'wa.me';
  static const String brazilCode = '55';

  static final RegExp _nonDigits = RegExp(r'\D');

  /// Query parameter that fills the chat with a ready message.
  // REQ-086
  static const String textParameter = 'text';

  /// [number] is the local number with area code, masked or not: `(69) 99999-0004`. [text], when given, is
  /// typed in the chat, ready to send.
  // REQ-068, REQ-086
  static Uri uriFor(String number, {String? text}) => Uri(
    scheme: 'https',
    host: host,
    path: '/$brazilCode${number.replaceAll(_nonDigits, '')}',
    queryParameters: text == null ? null : {textParameter: text},
  );
}
