import 'package:intl/intl.dart';

/// Formatação para exibição — pt_BR, locale fixo.
///
/// Isto é apresentação, não domínio: formatar `05/08` não é uma decisão sobre
/// o que é certo no clube. Fica em `core/` porque as mesmas formas aparecem em
/// várias features.
abstract final class Fmt {
  static const String locale = 'pt_BR';

  /// `05/08/2026` — data completa, usada em formulários e no cabeçalho.
  static String date(DateTime value) => DateFormat('dd/MM/yyyy', locale).format(value);

  /// `05/08` — data curta, usada nas listas onde o ano já está no contexto.
  static String dayMonth(DateTime value) => DateFormat('dd/MM', locale).format(value);

  /// `18h00` — time of day.
  static String time(DateTime value) =>
      '${DateFormat('HH', locale).format(value)}h${DateFormat('mm', locale).format(value)}';

  /// `28/07 às 21h14` — carimbo de atualização do ranking.
  static String dateTime(DateTime value) => '${dayMonth(value)} às ${time(value)}';

  /// `1º`, `2º`, `48º` — posição no ranking.
  static String ordinal(int position) => '$positionº';

  /// Só os dígitos, para comparar CNPJ e telefone sem depender da máscara.
  static String digits(String value) => value.replaceAll(RegExp(r'\D'), '');

  /// `12.345.678/0001-95`.
  static String cnpj(String value) {
    final d = digits(value);
    if (d.length != 14) return value;
    return '${d.substring(0, 2)}.${d.substring(2, 5)}.${d.substring(5, 8)}'
        '/${d.substring(8, 12)}-${d.substring(12)}';
  }

  /// `(69) 99999-8888`.
  static String phone(String value) {
    final d = digits(value);
    if (d.length == 11) {
      return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
    }
    if (d.length == 10) {
      return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
    }
    return value;
  }
}
