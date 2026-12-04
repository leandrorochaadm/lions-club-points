import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

// Every instant is built with `DateTime.utc`, so that no result depends on the
// time zone of the machine.
void main() {
  group('ClubTimeZone conversions', () {
    // Poll deadline of the dinner: 19/12 at 18h00 on the club clock.
    final pollDeadline = DateTime(2026, 12, 19, 18);

    // REQ-073: club in Ji-Paraná (Rondônia), dinner with the poll deadline on 19/12 at 18h00 of the club
    test('should convert the club deadline to the instant when the club is in Rondonia', () {
      expect(ClubTimeZone.portoVelho.instantOf(pollDeadline), DateTime.utc(2026, 12, 19, 22));
    });

    // REQ-073: club in Ji-Paraná (Rondônia), dinner with the poll deadline on 19/12 at 18h00, answer at 17h59 of
    // Rondônia (18h59 in Brasília): 1 answer accepted
    test('should keep 17h59 of Rondonia before the 18h00 deadline', () {
      final answeredAt = DateTime.utc(2026, 12, 19, 21, 59);

      expect(ClubTimeZone.saoPaulo.localDateTimeOf(answeredAt), DateTime(2026, 12, 19, 18, 59));
      expect(ClubTimeZone.portoVelho.localDateTimeOf(answeredAt), DateTime(2026, 12, 19, 17, 59));
      expect(answeredAt.isBefore(ClubTimeZone.portoVelho.instantOf(pollDeadline)), isTrue);
    });

    // REQ-073: same dinner, answer at 18h00 of Rondônia: 0 answers accepted
    test('should not keep 18h00 of Rondonia before the 18h00 deadline', () {
      final answeredAt = DateTime.utc(2026, 12, 19, 22);

      expect(ClubTimeZone.portoVelho.localDateTimeOf(answeredAt), pollDeadline);
      expect(answeredAt.isBefore(ClubTimeZone.portoVelho.instantOf(pollDeadline)), isFalse);
    });

    // REQ-073: meeting on 05/08, João checks in at 23h59 of 04/08 on the club clock (0h59 of 05/08 in Brasília):
    // it is still the club day 04/08
    test('should keep 23h59 of 04/08 in the club day 04/08', () {
      final checkedInAt = DateTime.utc(2026, 8, 5, 3, 59);

      expect(ClubTimeZone.portoVelho.localDateOf(checkedInAt), DateTime(2026, 8, 4));
      expect(ClubTimeZone.saoPaulo.localDateOf(checkedInAt), DateTime(2026, 8, 5));
    });

    // REQ-073: meeting on 05/08, João checks in at 0h00 of 05/08 on the club clock: it is the club day 05/08
    test('should start the club day 05/08 at 0h00 of the club', () {
      final midnight = DateTime.utc(2026, 8, 5, 4);

      expect(ClubTimeZone.portoVelho.localDateOf(midnight), DateTime(2026, 8, 5));
      expect(
        ClubTimeZone.portoVelho.localDateOf(midnight.subtract(const Duration(milliseconds: 1))),
        DateTime(2026, 8, 4),
      );
    });

    // REQ-073: pending approvals in the morning: reminder at 9h00 of Rondônia, 10h00 in Brasília
    test('should show 9h00 of Rondonia as 10h00 in Brasilia', () {
      final remindAt = ClubTimeZone.portoVelho.instantOf(DateTime(2026, 8, 5, 9));

      expect(remindAt, DateTime.utc(2026, 8, 5, 13));
      expect(ClubTimeZone.saoPaulo.localDateTimeOf(remindAt), DateTime(2026, 8, 5, 10));
    });

    // REQ-073: 23h30 of 31/12 on the club clock in the farthest time zones stays in the club day 31/12
    test('should convert across the year boundary', () {
      final lateOnNewYearsEve = DateTime(2026, 12, 31, 23, 30);

      final inRioBranco = ClubTimeZone.rioBranco.instantOf(lateOnNewYearsEve);
      expect(inRioBranco, DateTime.utc(2027, 1, 1, 4, 30));
      expect(ClubTimeZone.rioBranco.localDateOf(inRioBranco), DateTime(2026, 12, 31));

      final inNoronha = ClubTimeZone.noronha.instantOf(lateOnNewYearsEve);
      expect(inNoronha, DateTime.utc(2027, 1, 1, 1, 30));
      expect(ClubTimeZone.noronha.localDateOf(inNoronha), DateTime(2026, 12, 31));
    });
  });

  group('ClubTimeZone values', () {
    // REQ-073: each of the 8 club time zones is read from its IANA name, and an unknown name is rejected
    test('should read every IANA name and reject an unknown one', () {
      const expected = <ClubTimeZone, (String, Duration)>{
        ClubTimeZone.saoPaulo: ('America/Sao_Paulo', Duration(hours: -3)),
        ClubTimeZone.noronha: ('America/Noronha', Duration(hours: -2)),
        ClubTimeZone.manaus: ('America/Manaus', Duration(hours: -4)),
        ClubTimeZone.boaVista: ('America/Boa_Vista', Duration(hours: -4)),
        ClubTimeZone.portoVelho: ('America/Porto_Velho', Duration(hours: -4)),
        ClubTimeZone.cuiaba: ('America/Cuiaba', Duration(hours: -4)),
        ClubTimeZone.campoGrande: ('America/Campo_Grande', Duration(hours: -4)),
        ClubTimeZone.rioBranco: ('America/Rio_Branco', Duration(hours: -5)),
      };

      expect(ClubTimeZone.values, unorderedEquals(expected.keys));
      for (final MapEntry(key: timeZone, value: (apiValue, utcOffset)) in expected.entries) {
        expect(timeZone.apiValue, apiValue);
        expect(timeZone.utcOffset, utcOffset, reason: apiValue);
        expect(ClubTimeZone.fromApi(apiValue), timeZone);
      }
      expect(() => ClubTimeZone.fromApi('Europe/Lisbon'), throwsFormatException);
    });

    // REQ-073: a club built without a time zone counts the time of São Paulo
    test('should default the club to Sao Paulo', () {
      const club = Club(
        id: 'c1',
        name: 'Lions Clube de Ji-Paraná',
        city: 'Ji-Paraná',
        state: 'RO',
        division: 'A',
        district: 'LD-4',
        cnpj: '12345678000195',
        address: 'Av. Marechal Rondon, 1000',
        presidentName: 'Maria Silva',
        presidentWhatsApp: '69999990001',
        secretaryName: 'Carlos Souza',
        secretaryWhatsApp: '69999990002',
        slug: 'modelo-7k2m',
      );

      expect(club.timeZone, ClubTimeZone.saoPaulo);
    });
  });
}
