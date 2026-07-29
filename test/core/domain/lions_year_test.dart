import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';

void main() {
  group('derivação do ano leonístico a partir da data', () {
    test('julho abre o ano novo', () {
      expect(LionsYear.fromDate(DateTime(2026, 7)).label, '2026-2027');
    });

    test(
      '30 de junho e 1º de julho são a mesma fronteira, em anos opostos',
      () {
        // É o caso que mais erra na prática: a reunião do fim de junho pertence
        // ao ano que está terminando, não ao que começa na semana seguinte.
        expect(LionsYear.fromDate(DateTime(2027, 6, 30)).label, '2026-2027');
        expect(LionsYear.fromDate(DateTime(2027, 7)).label, '2027-2028');
      },
    );

    test('dezembro pertence ao ano que começou em julho', () {
      expect(LionsYear.fromDate(DateTime(2026, 12, 31)).label, '2026-2027');
    });

    test('janeiro pertence ao ano leonístico anterior', () {
      expect(LionsYear.fromDate(DateTime(2027)).label, '2026-2027');
    });
  });

  group('intervalo do ano', () {
    test('começa em 1º de julho e termina em 30 de junho', () {
      const year = LionsYear(2026);
      expect(year.start, DateTime(2026, 7));
      expect(year.end, DateTime(2027, 6, 30));
    });

    test('contém as datas do próprio intervalo e recusa as de fora', () {
      const year = LionsYear(2026);
      expect(year.contains(DateTime(2026, 7)), isTrue);
      expect(year.contains(DateTime(2027, 6, 30)), isTrue);
      expect(year.contains(DateTime(2026, 6, 30)), isFalse);
      expect(year.contains(DateTime(2027, 7)), isFalse);
    });
  });

  group('leitura do formato da URL', () {
    test('aceita o formato usado no link', () {
      expect(LionsYear.tryParse('2026-2027'), const LionsYear(2026));
    });

    test('recusa intervalo que não existe', () {
      // 2026-2028 tem a forma certa mas não é um ano leonístico.
      expect(LionsYear.tryParse('2026-2028'), isNull);
    });

    test('recusa formato inválido', () {
      for (final value in ['2026', 'abc', '', '26-27', '2026/2027']) {
        expect(LionsYear.tryParse(value), isNull, reason: value);
      }
    });
  });

  test('ordena e compara pelo ano de início', () {
    expect(const LionsYear(2025) < const LionsYear(2026), isTrue);
    expect(const LionsYear(2026).next, const LionsYear(2027));
    expect(const LionsYear(2026).previous, const LionsYear(2025));
  });
}
