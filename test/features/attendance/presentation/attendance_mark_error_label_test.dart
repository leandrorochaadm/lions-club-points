import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_mark_error_label.dart';

void main() {
  // REQ-022: a refused mark of an unavailable activity has its message to the member
  test('should explain that the activity is no longer available', () {
    expect(
      AttendanceMarkError.activityNotFound.label,
      'Este evento não está mais disponível. A lista foi atualizada.',
    );
  });

  // REQ-019: a refused mark before the activity day tells the member when the attendance opens
  test('should explain that the attendance opens on the activity day', () {
    expect(AttendanceMarkError.notOpenYet.label, 'A presença só abre no dia do evento.');
  });

  // REQ-020: a refused mark after the deadline sends the member to the board
  test('should explain that the deadline has passed', () {
    expect(AttendanceMarkError.deadlinePassed.label, 'O prazo para marcar esta presença acabou. Fale com a diretoria.');
  });

  // REQ-021: a refused mark of a day outside the activity tells the member why
  test('should explain that the day is not part of the activity', () {
    expect(AttendanceMarkError.notActivityDay.label, 'Este dia não faz parte do evento.');
  });

  // REQ-024: a refused mark of a day that already has an attendance tells the member it is registered
  test('should explain that the day already has an attendance', () {
    expect(
      AttendanceMarkError.alreadyMarked.label,
      'Sua presença neste dia já foi registrada. A lista foi atualizada.',
    );
  });

  // REQ-025: a refused mark of a rejected day sends the member to the board
  test('should tell the member the attendance was rejected', () {
    expect(AttendanceMarkError.rejected.label, 'Sua presença foi recusada. Fale com a diretoria.');
  });
}
