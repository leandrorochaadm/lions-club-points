import 'dart:math';

/// Gera o endereço público do clube: `lions-ji-parana-7k2m`.
///
/// Três exigências, todas do requisito:
///
/// - **legível**, porque é lido e digitado por pessoas;
/// - **imutável** depois de criado — o link é divulgado no WhatsApp e nunca
///   muda;
/// - **não-enumerável**, e é aqui que mora o risco: o sufixo aleatório é a
///   única barreira contra varrer clubes por tentativa. Encurtá-lo em nome da
///   estética derruba a proteção inteira.
class SlugGenerator {
  /// [random] é injetável para o teste poder verificar o formato sem depender
  /// de sorte.
  SlugGenerator({Random? random}) : _random = random ?? Random.secure();

  /// Sem vogais nem caracteres ambíguos (`0`/`o`, `1`/`l`): o slug é ditado por
  /// telefone e digitado à mão.
  static const String _alphabet = '23456789bcdfghjkmnpqrstvwxz';

  /// Quatro caracteres neste alfabeto dão cerca de 531 mil combinações — o
  /// bastante para inviabilizar varredura de um clube específico.
  static const int _suffixLength = 4;

  final Random _random;

  /// Slug completo a partir do nome do clube.
  String call(String clubName) => '${slugify(clubName)}-${_suffix()}';

  /// Normaliza o nome: minúsculas, sem acento, palavras separadas por hífen.
  ///
  /// Estático e público porque o teste verifica a normalização sem depender do
  /// sufixo aleatório.
  static String slugify(String value) {
    final normalized = _removeDiacritics(value.toLowerCase());
    return normalized
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp('^-+|-+\$'), '');
  }

  String _suffix() => List.generate(
    _suffixLength,
    (_) => _alphabet[_random.nextInt(_alphabet.length)],
  ).join();

  static const Map<String, String> _diacritics = {
    'á': 'a',
    'à': 'a',
    'ã': 'a',
    'â': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'õ': 'o',
    'ô': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };

  static String _removeDiacritics(String value) {
    final buffer = StringBuffer();
    for (final char in value.split('')) {
      buffer.write(_diacritics[char] ?? char);
    }
    return buffer.toString();
  }
}
