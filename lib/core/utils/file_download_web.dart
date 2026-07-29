import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Entrega o arquivo ao navegador, como um download comum.
///
/// Sem servidor no meio: o CSV é montado no próprio aparelho e salvo dali. É o
/// que permite a exportação existir sem backend próprio.
void downloadTextFile({
  required String fileName,
  required String content,
  String mimeType = 'text/plain',
}) {
  // O BOM faz o Excel em português abrir o arquivo já em UTF-8; sem ele, todo
  // nome acentuado do clube chega quebrado na planilha.
  final bytes = utf8.encode('﻿$content');
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: '$mimeType;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);

  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName;
  web.document.body!.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}
