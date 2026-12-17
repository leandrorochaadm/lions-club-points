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

/// The iOS launch screens come from the SVG, so they match the HTML splash and the sign in screen. Rasterizing needs
/// Google Chrome; set CHROME to use another binary.
const String _splashSource = 'assets/images/logo.svg';

const String _source = 'assets/images/logo.png';
const String _indexPath = 'web/index.html';
const String _splashStart = '<!-- ios-splash:start -->';
const String _splashEnd = '<!-- ios-splash:end -->';

/// Widest the logo gets on the launch screens, in CSS pixels (same cap as the HTML splash).
const int _splashLogoMaxWidth = 640;

/// Side of the rasterized SVG: the largest logo any screen asks for (430 points at 3x).
const int _splashRenderSize = 1320;

/// Portrait screens of iPhones and iPads as (width, height, pixel ratio). iOS only shows a launch image that matches
/// the screen exactly; without one the installed PWA opens on a blank screen.
const List<(int, int, int)> _iosScreens = [
  (320, 568, 2),
  (375, 667, 2),
  (414, 736, 3),
  (375, 812, 3),
  (414, 896, 2),
  (414, 896, 3),
  (390, 844, 3),
  (393, 852, 3),
  (402, 874, 3),
  (420, 912, 3),
  (428, 926, 3),
  (430, 932, 3),
  (440, 956, 3),
  (744, 1133, 2),
  (768, 1024, 2),
  (810, 1080, 2),
  (820, 1180, 2),
  (834, 1112, 2),
  (834, 1194, 2),
  (834, 1210, 2),
  (1024, 1366, 2),
  (1032, 1376, 2),
];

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
  final splashLogo = _rasterize();
  if (splashLogo == null) {
    stderr.writeln('Não foi possível ler $_splashSource');
    exitCode = 1;
    return;
  }
  _writeIosSplashes(splashLogo);
}

/// Renders the SVG centered in a transparent square, using headless Chrome.
img.Image? _rasterize() {
  final temp = Directory.systemTemp.createTempSync('icons');
  try {
    final page = File('${temp.path}/logo.html')
      ..writeAsStringSync(
        '<body style="margin:0"><img src="${File(_splashSource).absolute.uri}" style="display:block;'
        'width:${_splashRenderSize}px;height:${_splashRenderSize}px;object-fit:contain"></body>',
      );
    final output = '${temp.path}/logo.png';
    Process.runSync(Platform.environment['CHROME'] ?? 'google-chrome', [
      '--headless=new',
      '--disable-gpu',
      '--default-background-color=00000000',
      '--window-size=$_splashRenderSize,$_splashRenderSize',
      '--screenshot=$output',
      page.absolute.uri.toString(),
    ]);
    final file = File(output);
    return file.existsSync() ? img.decodePng(file.readAsBytesSync()) : null;
  } finally {
    temp.deleteSync(recursive: true);
  }
}

void _writeIosSplashes(img.Image logo) {
  Directory('web/splash').createSync(recursive: true);
  final links = StringBuffer();
  for (final (width, height, ratio) in _iosScreens) {
    final path = 'splash/${width * ratio}x${height * ratio}.png';
    _write('web/$path', _splash(logo, width, height, ratio));
    links.writeln(
      '  <link rel="apple-touch-startup-image" href="$path" media="(device-width: ${width}px) and '
      '(device-height: ${height}px) and (-webkit-device-pixel-ratio: $ratio) and (orientation: portrait)">',
    );
  }

  // Only a size gain: without `uv` the images are still valid.
  final optimized = Process.runSync('uv', ['run', 'tool/optimize_pngs.py', 'web/splash']);
  if (optimized.exitCode != 0) stderr.writeln('Não foi possível compactar as imagens: ${optimized.stderr}');

  final index = File(_indexPath);
  final html = index.readAsStringSync();
  final start = html.indexOf(_splashStart) + _splashStart.length;
  final end = html.indexOf(_splashEnd);
  if (!html.contains(_splashStart) || end < 0) {
    stderr.writeln('Marcadores das telas de abertura não encontrados em $_indexPath');
    exitCode = 1;
    return;
  }
  index.writeAsStringSync('${html.substring(0, start)}\n$links  ${html.substring(end)}');
}

/// Launch screen: the logo centered over the same background as the HTML splash.
img.Image _splash(img.Image logo, int width, int height, int ratio) {
  final canvas = img.Image(width: width * ratio, height: height * ratio)..clear(img.ColorRgb8(0xF5, 0xF6, 0xF8));
  final side = (width < _splashLogoMaxWidth ? width : _splashLogoMaxWidth) * ratio;
  final resized = img.copyResize(logo, width: side, height: side, interpolation: img.Interpolation.cubic);
  return img.compositeImage(canvas, resized, dstX: (canvas.width - side) ~/ 2, dstY: (canvas.height - side) ~/ 2);
}

/// Logotipo redimensionado, ocupando toda a arte, sobre fundo branco.
img.Image _plain(img.Image logo, int size) {
  final canvas = img.Image(width: size, height: size, numChannels: 4)..clear(img.ColorRgba8(255, 255, 255, 255));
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
  final canvas = img.Image(width: size, height: size, numChannels: 4)..clear(img.ColorRgba8(255, 255, 255, 255));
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
