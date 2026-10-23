/// Formato de data do PocketBase: `YYYY-MM-DD HH:MM:SS.mmmZ`.
///
/// Vazio é `''`, nunca `null`.
abstract final class PbDate {
  /// Valor de data ou instante vazio.
  static const String empty = '';

  /// Dia do calendário (a data de uma atividade), à meia-noite UTC.
  ///
  /// **Não converte fuso:** usa ano, mês e dia como estão. Converter mudaria a
  /// data de uma participação lançada às 22h para o dia seguinte.
  static String day(DateTime date) => '${_pad(date.year, 4)}-${_pad(date.month)}-${_pad(date.day)} 00:00:00.000Z';

  /// Instante (`archived_at`, `canceled_at`), sempre em UTC e com milissegundos.
  static String instant(DateTime moment) {
    final utc = moment.toUtc();
    return '${_pad(utc.year, 4)}-${_pad(utc.month)}-${_pad(utc.day)} '
        '${_pad(utc.hour)}:${_pad(utc.minute)}:${_pad(utc.second)}.${_pad(utc.millisecond, 3)}Z';
  }

  /// Lê só os 10 primeiros caracteres, como dia local, sem converter fuso.
  static DateTime parseDay(String raw) =>
      DateTime(int.parse(raw.substring(0, 4)), int.parse(raw.substring(5, 7)), int.parse(raw.substring(8, 10)));

  /// `null` ou `''` viram `null`; senão, o instante em UTC.
  static DateTime? parseInstant(String? raw) => (raw == null || raw.isEmpty) ? null : DateTime.parse(raw);

  static String _pad(int value, [int width = 2]) => value.toString().padLeft(width, '0');
}
