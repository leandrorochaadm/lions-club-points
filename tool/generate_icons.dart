// Gera os ícones do PWA e o favicon a partir de assets/images/logo.png.
//
//   fvm dart run tool/generate_icons.dart
//
// Rodar de novo só quando o logotipo mudar; os arquivos gerados são
// versionados, para que clonar o repositório e publicar funcione sem etapa
// extra.
//
// Dois formatos, porque o sistema operacional os usa de modos diferentes:
// - normal: o logotipo ocupa a arte inteira;
// - maskable: o logotipo cabe dentro do círculo de segurança (80% da largura),
//   sobre fundo branco, para o Android poder recortá-lo em qualquer formato sem
//   cortar o emblema.

import 'dart:io';

import 'package:image/image.dart' as img;

const String _source = 'assets/images/logo.png';

void main() {
  final bytes = File(_source).readAsBytesSync();
  final logo = img.decodePng(bytes);
  if (logo == null) {
    stderr.writeln('Não foi possível ler $_source');
    exitCode = 1;
    return;
  }

  _write('web/icons/Icon-192.png', _plain(logo, 192));
  _write('web/icons/Icon-512.png', _plain(logo, 512));
  _write('web/icons/Icon-maskable-192.png', _maskable(logo, 192));
  _write('web/icons/Icon-maskable-512.png', _maskable(logo, 512));
  _write('web/favicon.png', _plain(logo, 32));
}

/// Logotipo redimensionado, ocupando toda a arte, sobre fundo branco.
img.Image _plain(img.Image logo, int size) {
  final canvas = img.Image(width: size, height: size, numChannels: 4)
    ..clear(img.ColorRgba8(255, 255, 255, 255));
  final resized = img.copyResize(
    logo,
    width: size,
    height: size,
    interpolation: img.Interpolation.cubic,
  );
  return img.compositeImage(canvas, resized);
}

/// Logotipo dentro da zona de segurança de 80%, para recorte do sistema.
img.Image _maskable(img.Image logo, int size) {
  final canvas = img.Image(width: size, height: size, numChannels: 4)
    ..clear(img.ColorRgba8(255, 255, 255, 255));
  final inner = (size * 0.8).round();
  final offset = ((size - inner) / 2).round();
  final resized = img.copyResize(
    logo,
    width: inner,
    height: inner,
    interpolation: img.Interpolation.cubic,
  );
  return img.compositeImage(canvas, resized, dstX: offset, dstY: offset);
}

void _write(String path, img.Image image) {
  File(path).writeAsBytesSync(img.encodePng(image));
  stdout.writeln('gerado: $path');
}
