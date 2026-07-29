import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/repositories/bonus_repository.dart';
import 'package:lions_club_points/features/bonus/domain/usecases/create_bonus_entries.dart';
import 'package:mocktail/mocktail.dart';

class _MockBonusEntryRepository extends Mock implements BonusEntryRepository {}

BonusEntryDraft _draft({
  String note = 'trouxe o João Pereira',
  List<String> memberIds = const ['m1'],
}) => BonusEntryDraft(
  clubId: 'c1',
  bonusReasonId: 'r1',
  date: DateTime(2026, 9, 3),
  note: note,
  memberIds: memberIds,
);

void main() {
  setUpAll(() => registerFallbackValue(_draft()));

  group('lançamento avulso', () {
    test('lança para um associado', () async {
      final repository = _MockBonusEntryRepository();
      when(
        () => repository.create(any()),
      ).thenAnswer((_) async => const Result<void>.success(null));

      final result = await CreateBonusEntries(repository)(_draft());

      expect(result.isSuccess, isTrue);
    });

    test('lança para vários de uma vez, com a mesma observação', () async {
      final repository = _MockBonusEntryRepository();
      when(
        () => repository.create(any()),
      ).thenAnswer((_) async => const Result<void>.success(null));

      await CreateBonusEntries(repository)(
        _draft(
          note: 'comissão da campanha',
          memberIds: ['m1', 'm2', 'm3', 'm4', 'm5'],
        ),
      );

      final captured =
          verify(() => repository.create(captureAny())).captured.single
              as BonusEntryDraft;

      expect(captured.memberIds.length, 5);
      expect(captured.note, 'comissão da campanha');
    });

    test('sem observação, o lançamento não é concluído', () async {
      final repository = _MockBonusEntryRepository();

      final result = await CreateBonusEntries(repository)(_draft(note: '   '));

      expect(result.failureOrNull, isA<ValidationFailure>());
      expect((result.failureOrNull! as ValidationFailure).field, 'note');
      verifyNever(() => repository.create(any()));
    });

    test('sem nenhum associado escolhido, não lança', () async {
      final repository = _MockBonusEntryRepository();

      final result = await CreateBonusEntries(repository)(
        _draft(memberIds: []),
      );

      expect(result.failureOrNull, isA<ValidationFailure>());
      expect((result.failureOrNull! as ValidationFailure).field, 'members');
      verifyNever(() => repository.create(any()));
    });

    test('a observação é gravada sem espaços sobrando', () async {
      final repository = _MockBonusEntryRepository();
      when(
        () => repository.create(any()),
      ).thenAnswer((_) async => const Result<void>.success(null));

      await CreateBonusEntries(repository)(_draft(note: '  comissão  '));

      final captured =
          verify(() => repository.create(captureAny())).captured.single
              as BonusEntryDraft;

      expect(captured.note, 'comissão');
    });

    test('o rascunho não tem campo de pontos: o valor vem do motivo', () {
      // Não há o que testar num campo que não existe — e é esse o ponto: não
      // há onde quem lança informar outro valor.
      expect(_draft().toString(), isNot(contains('points')));
    });
  });

  group('entrada lançada', () {
    BonusEntry entry(DateTime date) => BonusEntry(
      id: 'b1',
      clubId: 'c1',
      bonusReasonId: 'r1',
      reasonName: 'Trazer associado novo',
      memberId: 'm1',
      memberName: 'Ana Costa',
      date: date,
      points: 20,
      note: 'trouxe o João Pereira',
    );

    test('o ano leonístico vem da data do lançamento', () {
      expect(entry(DateTime(2026, 9, 3)).lionsYear.label, '2026-2027');
      expect(entry(DateTime(2027, 6, 30)).lionsYear.label, '2026-2027');
      expect(entry(DateTime(2027, 7)).lionsYear.label, '2027-2028');
    });
  });
}
