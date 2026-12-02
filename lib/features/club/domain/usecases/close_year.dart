import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';

/// Encerra o ano leonístico: o ranking vira resultado oficial e ninguém altera
/// a premiação depois de entregue.
///
/// Reabrir é poder do administrador da plataforma, e fica registrado.
class CloseYear {
  const CloseYear(this._repository);

  final ClubRepository _repository;

  Future<Result<void>> call(String clubId, LionsYear year) async {
    final status = await _repository.yearStatus(clubId, year);
    return switch (status) {
      Failed(:final failure) => Result<void>.failure(failure),
      // Encerrar duas vezes não é erro de sistema: é a regra dizendo que
      // aquele ano já está travado.
      Success(value: final value) when value.isClosed => Result<void>.failure(
        YearClosed(year.label),
      ),
      Success() => _repository.closeYear(clubId, year),
    };
  }
}
