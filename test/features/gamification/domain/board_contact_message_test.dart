import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact_message.dart';

void main() {
  group('BoardContactMessage', () {
    // REQ-086: João taps "Falar com a Diretoria", picks Carlos and the chat opens with "Oi, Carlos! Aqui é o João
    // Silva. Marquei presença em Reunião ordinária de 05/08 e ela ainda está esperando aprovação. Quando puder, dá
    // uma olhadinha? Obrigado!"
    test('should build the message for Carlos about the Reunião ordinária of 08/05', () {
      final message = BoardContactMessage.build(
        boardName: 'Carlos',
        memberName: 'João Silva',
        activityName: 'Reunião ordinária',
        day: DateTime(2026, 8, 5),
      );

      expect(
        message,
        'Oi, Carlos! Aqui é o João Silva. Marquei presença em Reunião ordinária de 05/08 e ela ainda está esperando '
        'aprovação. Quando puder, dá uma olhadinha? Obrigado!',
      );
    });

    // REQ-086: the message carries the board person, the member, the activity and the day of the attendance
    test('should fill in the other names and the day as day/month', () {
      final message = BoardContactMessage.build(
        boardName: 'Ana',
        memberName: 'Maria Rocha',
        activityName: 'Campanha do agasalho',
        day: DateTime(2026, 11, 12),
      );

      expect(
        message,
        'Oi, Ana! Aqui é o Maria Rocha. Marquei presença em Campanha do agasalho de 12/11 e ela ainda está esperando '
        'aprovação. Quando puder, dá uma olhadinha? Obrigado!',
      );
    });
  });
}
