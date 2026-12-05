import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lions_club_points/features/activity_poll/presentation/poll_deadline_label.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

import '../../../helpers/member_poll_fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  // REQ-052: deadline 19/12 at 18h00 in São Paulo is shown as 17h00 on the clock of a Rondônia club
  test('should format the deadline on the club clock', () {
    expect(dinnerPoll.deadlineLabel(ClubTimeZone.saoPaulo), '19/12 às 18h00');
    expect(dinnerPoll.deadlineLabel(ClubTimeZone.portoVelho), '19/12 às 17h00');
  });
}
