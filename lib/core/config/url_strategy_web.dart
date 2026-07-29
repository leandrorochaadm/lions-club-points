import 'package:flutter_web_plugins/url_strategy.dart' as web;

/// URLs sem `#`, para que o link do ranking seja legível e compartilhável:
/// `lions-pontos.pages.dev/c/lions-ji-parana-7k2m`.
void configureUrlStrategy() => web.usePathUrlStrategy();
