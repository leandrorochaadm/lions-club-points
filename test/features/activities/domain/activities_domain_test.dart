import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/cancel_activity.dart';
import 'package:mocktail/mocktail.dart';

class _MockActivityRepository extends Mock implements ActivityRepository {}

Activity _activity({
  DateTime? date,
  int points = 10,
  int attendanceCount = 0,
  DateTime? canceledAt,
}) => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião ordinária',
  name: 'Reunião de agosto',
  date: date ?? DateTime(2026, 8, 5),
  points: points,
  attendanceCount: attendanceCount,
  canceledAt: canceledAt,
);

ActivityType _type(String name, int points, {DateTime? archivedAt}) => ActivityType(
  id: name,
  clubId: 'c1',
  name: name,
  defaultPoints: points,
  archivedAt: archivedAt,
);

void main() {
  setUpAll(() => registerFallbackValue(DateTime(2026, 7)));

  group('atividade', () {
    test('o ano leonístico vem da data, não do momento do lançamento', () {
      // A atividade de junho lançada em agosto pertence ao ano anterior.
      expect(
        _activity(date: DateTime(2027, 6, 20)).lionsYear.label,
        '2026-2027',
      );
      expect(
        _activity(date: DateTime(2027, 7, 20)).lionsYear.label,
        '2027-2028',
      );
    });

    test('atividade cancelada não pode ser cancelada de novo', () {
      expect(_activity().canBeCanceled, isTrue);
      expect(_activity(canceledAt: DateTime(2026, 9)).canBeCanceled, isFalse);
      expect(_activity(canceledAt: DateTime(2026, 9)).isCanceled, isTrue);
    });

    test('os pontos saem do tipo, não de quem lança', () {
      // O formulário não deixa digitar pontos: quem define o valor é o tipo.
      expect(Activity.pointsFromType(_type('Evento', 20)), 20);
    });

    test('numa edição sem troca de tipo, vale o já lançado', () {
      // Alterar depois o valor padrão do tipo **não** reescreve o passado: a
      // participação vale 10, e o tipo dela vale 20 hoje. (`_type` usa o nome
      // como id — daí o 't1', que é o tipo da participação.)
      final lancada = _activity(points: 10);
      expect(Activity.pointsFromType(_type('t1', 20), current: lancada), 10);
    });

    test('trocar o tipo na edição passa a valer o valor do tipo novo', () {
      final lancada = _activity(points: 10);
      expect(Activity.pointsFromType(_type('t2', 20), current: lancada), 20);
    });

    test('o cancelamento sabe quantos pontos retira do clube', () {
      // É o número que a confirmação mostra antes do segundo toque.
      final activity = _activity(points: 20, attendanceCount: 22);
      expect(activity.pointsAtStake, 440);
    });
  });

  group('tipo de atividade', () {
    test('tipo arquivado deixa de ser oferecido, sem sumir', () {
      expect(_type('Evento', 20).isOffered, isTrue);
      expect(
        _type('Evento', 20, archivedAt: DateTime(2026, 9)).isOffered,
        isFalse,
      );
    });
  });

  group('cancelamento', () {
    test('cancela a atividade que ainda vale', () async {
      final repository = _MockActivityRepository();
      when(
        () => repository.byId('a1'),
      ).thenAnswer((_) async => Result.success(_activity()));
      when(
        () => repository.cancel('a1'),
      ).thenAnswer((_) async => const Result<void>.success(null));

      final result = await CancelActivity(repository)('a1');

      expect(result.isSuccess, isTrue);
      verify(() => repository.cancel('a1')).called(1);
    });

    test('recusa cancelar o que já está cancelado', () async {
      final repository = _MockActivityRepository();
      when(() => repository.byId('a1')).thenAnswer(
        (_) async => Result.success(_activity(canceledAt: DateTime(2026, 9))),
      );

      final result = await CancelActivity(repository)('a1');

      expect(result.failureOrNull, isA<ValidationFailure>());
      verifyNever(() => repository.cancel(any()));
    });

    test('propaga a falha de leitura sem tentar cancelar', () async {
      final repository = _MockActivityRepository();
      when(
        () => repository.byId('a1'),
      ).thenAnswer((_) async => const Result<Activity>.failure(NotFound()));

      final result = await CancelActivity(repository)('a1');

      expect(result.failureOrNull, isA<NotFound>());
      verifyNever(() => repository.cancel(any()));
    });
  });
}
