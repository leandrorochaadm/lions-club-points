/// Ready message the member sends to a board person about an attendance that waits for approval.
// REQ-086
abstract final class BoardContactMessage {
  /// [day] is the day of the attendance, shown as day/month.
  // REQ-086
  static String build({
    required String boardName,
    required String memberName,
    required String activityName,
    required DateTime day,
  }) =>
      'Oi, $boardName! Aqui é o $memberName. Marquei presença em $activityName de ${_dayMonth(day)} e ela ainda '
      'está esperando aprovação. Quando puder, dá uma olhadinha? Obrigado!';

  static String _dayMonth(DateTime day) =>
      '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}';
}
