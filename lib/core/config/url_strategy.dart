/// Escolhe a implementação certa por plataforma: na web, remove o `#` da URL;
/// na VM (testes), não faz nada.
library;

export 'url_strategy_stub.dart'
    if (dart.library.js_interop) 'url_strategy_web.dart';
