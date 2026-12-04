/// Address that opens WhatsApp with a ready text, letting the user pick the chat.
abstract final class WhatsAppShare {
  static const String host = 'wa.me';
  static const String textParam = 'text';

  static Uri uriFor(String text) => Uri(scheme: 'https', host: host, path: '/', queryParameters: {textParam: text});
}
