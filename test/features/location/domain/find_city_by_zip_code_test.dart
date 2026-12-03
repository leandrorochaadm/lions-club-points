import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/location/domain/entities/zip_code.dart';
import 'package:lions_club_points/features/location/domain/repositories/zip_code_repository.dart';
import 'package:lions_club_points/features/location/domain/usecases/find_city_by_zip_code.dart';

class _FakeZipCodeRepository implements ZipCodeRepository {
  _FakeZipCodeRepository(this.result);

  final Result<City> result;
  final List<ZipCode> calls = [];

  @override
  Future<Result<City>> findCity(ZipCode zipCode) async {
    calls.add(zipCode);
    return result;
  }
}

void main() {
  group('FindCityByZipCode', () {
    // REQ-101: an empty zip code, or one without digits, is not found and the repository is not called
    test('should not call the repository when the zip code is empty', () async {
      final repository = _FakeZipCodeRepository(const Result<City>.failure(NetworkFailure()));
      final findCityByZipCode = FindCityByZipCode(repository);

      for (final raw in ['', 'abc']) {
        final result = await findCityByZipCode(raw);

        expect(result, const Failed<City>(ZipCodeNotFound()), reason: '"$raw"');
        expect(result.failureOrNull!.message, 'CEP não encontrado. Escolha o estado e a cidade.');
      }
      expect(repository.calls, isEmpty);
    });

    // REQ-101: with a valid zip code, the repository is called once with its digits and its result is returned as is
    test('should return the repository result as is when the zip code is valid', () async {
      const failure = Result<City>.failure(NetworkFailure());
      final repository = _FakeZipCodeRepository(failure);

      final result = await FindCityByZipCode(repository)(' 01001.000 ');

      expect(result, same(failure));
      expect(repository.calls, const [ZipCode(digits: '01001000')]);
    });
  });
}
