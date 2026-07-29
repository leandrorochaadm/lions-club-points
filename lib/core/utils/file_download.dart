/// Download de arquivo pelo navegador; sem efeito fora da web.
library;

export 'file_download_stub.dart'
    if (dart.library.js_interop) 'file_download_web.dart';
