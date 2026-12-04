/// Time zone of a club, with the outside spelling (IANA name).
///
/// The offsets are fixed: Brazil has had no daylight saving time since 2019.
// REQ-073
enum ClubTimeZone {
  saoPaulo('America/Sao_Paulo', _utcMinus3),
  noronha('America/Noronha', _utcMinus2),
  manaus('America/Manaus', _utcMinus4),
  boaVista('America/Boa_Vista', _utcMinus4),
  portoVelho('America/Porto_Velho', _utcMinus4),
  cuiaba('America/Cuiaba', _utcMinus4),
  campoGrande('America/Campo_Grande', _utcMinus4),
  rioBranco('America/Rio_Branco', _utcMinus5);

  const ClubTimeZone(this.apiValue, this.utcOffset);

  /// Throws a [FormatException] for an unknown value.
  static ClubTimeZone fromApi(String value) => values.firstWhere(
    (timeZone) => timeZone.apiValue == value,
    orElse: () => throw FormatException('Unknown club time zone', value),
  );

  static const _utcMinus2 = Duration(hours: -2);
  static const _utcMinus3 = Duration(hours: -3);
  static const _utcMinus4 = Duration(hours: -4);
  static const _utcMinus5 = Duration(hours: -5);

  final String apiValue;
  final Duration utcOffset;

  /// Date and time shown by the club clock at [instant]. The result is not UTC:
  /// only its numbers matter.
  // REQ-073
  DateTime localDateTimeOf(DateTime instant) {
    final clock = instant.toUtc().add(utcOffset);
    return DateTime(clock.year, clock.month, clock.day, clock.hour, clock.minute, clock.second, clock.millisecond);
  }

  /// Club day of [instant], at midnight.
  // REQ-073: the club day goes from 0h00 to 23h59 on the club clock
  DateTime localDateOf(DateTime instant) {
    final clock = localDateTimeOf(instant);
    return DateTime(clock.year, clock.month, clock.day);
  }

  /// UTC instant at which the club clock shows the numbers of [localDateTime].
  // REQ-073
  DateTime instantOf(DateTime localDateTime) => DateTime.utc(
    localDateTime.year,
    localDateTime.month,
    localDateTime.day,
    localDateTime.hour,
    localDateTime.minute,
    localDateTime.second,
    localDateTime.millisecond,
  ).subtract(utcOffset);
}
