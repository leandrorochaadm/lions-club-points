import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

void main() {
  // Mirrors `select *` on the `club` table, without the `time_zone` column.
  final json = <String, dynamic>{
    'id': 'c1',
    'name': 'Lions Clube de Ji-Paraná',
    'city': 'Ji-Paraná',
    'state': 'RO',
    'division': 'A',
    'district': 'LD-4',
    'cnpj': '12345678000195',
    'address': 'Av. Marechal Rondon, 1000',
    'president_name': 'Maria Silva',
    'president_whatsapp': '69999990001',
    'secretary_name': 'Carlos Souza',
    'secretary_whatsapp': '69999990002',
    'slug': 'modelo-7k2m',
    'blocked_at': null,
  };

  group('ClubModel time zone', () {
    // REQ-073: the club of Ji-Paraná is read with the time of Rondônia
    test('should read time_zone into the entity', () {
      final model = ClubModel.fromJson({...json, 'time_zone': 'America/Porto_Velho'});

      expect(model.timeZone, ClubTimeZone.portoVelho);
      expect(model.toEntity().timeZone, ClubTimeZone.portoVelho);
    });

    // REQ-073: a club read without a time zone counts the time of São Paulo
    test('should default to Sao Paulo when time_zone is absent', () {
      final model = ClubModel.fromJson(json);

      expect(model.timeZone, ClubTimeZone.saoPaulo);
      expect(model.toEntity().timeZone, ClubTimeZone.saoPaulo);
    });

    // REQ-073: a time zone outside the list is rejected instead of silently counting another time
    test('should reject an unknown time_zone', () {
      expect(() => ClubModel.fromJson({...json, 'time_zone': 'Europe/Lisbon'}), throwsFormatException);
    });

    // REQ-073: whoever registers a club does not choose its time zone
    test('should not send time_zone on insert', () {
      const draft = ClubDraft(
        name: 'Lions Clube de Cacoal',
        city: 'Cacoal',
        state: 'RO',
        division: 'A',
        district: 'LD-4',
        cnpj: '98765432000110',
        address: 'Rua X',
      );

      final body = ClubModel.fromDraft(draft, 'lions-cacoal-3p9x').toInsertJson();

      expect(body.containsKey('time_zone'), isFalse);
    });

    // REQ-073: the time of Rondônia survives writing and reading the club again
    test('should keep time_zone on a round trip', () {
      final model = ClubModel.fromJson({...json, 'time_zone': 'America/Porto_Velho'});

      final written = model.toJson();
      final entity = ClubModel.fromJson(written).toEntity();

      expect(written['time_zone'], 'America/Porto_Velho');
      expect(entity.timeZone, ClubTimeZone.portoVelho);
      expect(entity, model.toEntity());
    });
  });
}
