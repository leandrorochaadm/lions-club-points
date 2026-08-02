import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/get_club_ranking.dart';
import 'package:mocktail/mocktail.dart';

/// Composição do ranking, testada **sem widget e sem Supabase** — é o que a
/// extração para `domain/` habilita. Enquanto isso morava no provider, afirmar
/// qualquer uma destas coisas exigia um `ProviderContainer`.
class _MockRankingRepository extends Mock implements RankingRepository {}

class _MockClubRepository extends Mock implements ClubRepository {}

const _year = LionsYear(2026);
const _other = LionsYear(2025);

const _scores = [
  MemberScore(memberId: 'a', fullName: 'Ana Costa', points: 90, participations: 9),
  MemberScore(memberId: 'm', fullName: 'Maria Silva', points: 120, participations: 12),
];

void main() {
  late _MockRankingRepository ranking;
  late _MockClubRepository club;
  late GetClubRanking usecase;

  // Exigido pelo mocktail para usar `any()` num parâmetro `LionsYear`, que não
  // é anulável.
  setUpAll(() => registerFallbackValue(_year));

  setUp(() {
    ranking = _MockRankingRepository();
    club = _MockClubRepository();
    usecase = GetClubRanking(ranking, club);
  });

  /// Prepara as três leituras do caminho logado.
  void arrangeClub({
    Result<List<MemberScore>> scores = const Result<List<MemberScore>>.success(_scores),
    Result<List<LionsYear>> years = const Result<List<LionsYear>>.success([_year]),
    Result<YearStatus>? status,
  }) {
    when(() => ranking.scores('c1', _year)).thenAnswer((_) async => scores);
    when(() => club.yearStatus('c1', _year)).thenAnswer(
      (_) async => status ?? Result<YearStatus>.success(YearStatus.open(_year)),
    );
    when(() => club.yearsWithActivity('c1')).thenAnswer((_) async => years);
  }

  group('byClub', () {
    test('junta pontuações, estado do ano e anos com atividade', () async {
      arrangeClub();

      final result = await usecase.byClub('c1', _year);

      final value = result.valueOrNull;
      expect(value, isA<Ranking>());
      expect(value!.year, _year);
      expect(value.hasActivity, isTrue);
      // A ordem é decisão de `Ranking.from`; aqui só se confirma que ela foi
      // aplicada sobre o que veio do repositório.
      expect(value.entries.first.fullName, 'Maria Silva');
    });

    test('ano sem lançamento nenhum chega com hasActivity falso', () async {
      arrangeClub(years: const Result<List<LionsYear>>.success([_other]));

      final value = (await usecase.byClub('c1', _year)).valueOrNull;

      expect(value!.hasActivity, isFalse);
      expect(value.blank, RankingBlank.yearWithoutActivity);
    });

    test('falha nas pontuações falha tudo — não há ranking parcial', () async {
      arrangeClub(scores: const Result<List<MemberScore>>.failure(NetworkFailure()));

      final result = await usecase.byClub('c1', _year);

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.valueOrNull, isNull);
    });

    test('falha no estado do ano falha tudo', () async {
      arrangeClub(status: const Result<YearStatus>.failure(NotFound()));

      expect((await usecase.byClub('c1', _year)).failureOrNull, isA<NotFound>());
    });

    test('falha nos anos com atividade falha tudo', () async {
      arrangeClub(years: const Result<List<LionsYear>>.failure(NetworkFailure()));

      expect((await usecase.byClub('c1', _year)).failureOrNull, isA<NetworkFailure>());
    });

    test('a pontuação que falha não dispara as leituras seguintes', () async {
      arrangeClub(scores: const Result<List<MemberScore>>.failure(NetworkFailure()));

      await usecase.byClub('c1', _year);

      verifyNever(() => club.yearStatus(any(), any()));
      verifyNever(() => club.yearsWithActivity(any()));
    });
  });

  group('bySlug', () {
    test('usa as leituras públicas, e monta igual', () async {
      when(() => ranking.publicScores('lions-x-7k2m', _year)).thenAnswer(
        (_) async => const Result<List<MemberScore>>.success(_scores),
      );
      when(() => club.publicYearStatus('lions-x-7k2m', _year)).thenAnswer(
        (_) async => Result<YearStatus>.success(YearStatus.open(_year)),
      );
      when(() => club.publicYearsWithActivity('lions-x-7k2m')).thenAnswer(
        (_) async => const Result<List<LionsYear>>.success([_year]),
      );

      final value = (await usecase.bySlug('lions-x-7k2m', _year)).valueOrNull;

      expect(value!.entries.first.fullName, 'Maria Silva');
      expect(value.hasActivity, isTrue);
      // Nada do caminho logado é tocado pelo endereço público.
      verifyNever(() => ranking.scores(any(), any()));
      verifyNever(() => club.yearStatus(any(), any()));
    });

    test('slug inexistente ou clube bloqueado responde NotFound', () async {
      when(() => ranking.publicScores('sumiu', _year)).thenAnswer(
        (_) async => const Result<List<MemberScore>>.failure(NotFound()),
      );

      expect((await usecase.bySlug('sumiu', _year)).failureOrNull, isA<NotFound>());
    });
  });
}
