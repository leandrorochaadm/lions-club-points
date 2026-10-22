import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';

/// Encerra o ano leonístico: o ranking vira resultado oficial e ninguém altera
/// a premiação depois de entregue.
///
/// Reabrir é poder do administrador da plataforma.
///
/// Depois de encerrar, publica a página pública do ano encerrado (a faixa
/// "resultado oficial"), sem desfazer o encerramento se a publicação falhar.
class CloseYear {
  const CloseYear(this._repository, {PublicSnapshotPublisher? publisher}) : _publisher = publisher;

  final ClubRepository _repository;
  final PublicSnapshotPublisher? _publisher;

  Future<Result<void>> call(String clubId, LionsYear year, {Club? club}) async {
    final status = await _repository.yearStatus(clubId, year);
    return switch (status) {
      Failed(:final failure) => Result<void>.failure(failure),
      // Encerrar duas vezes não é erro de sistema: é a regra dizendo que
      // aquele ano já está travado.
      Success(value: final value) when value.isClosed => Result<void>.failure(
        YearClosed(year.label),
      ),
      Success() => _close(clubId, year, club),
    };
  }

  Future<Result<void>> _close(String clubId, LionsYear year, Club? club) async {
    final result = await _repository.closeYear(clubId, year);
    if (result is Success<void> && club != null && club.id == clubId) {
      await PublicSnapshotRefresh.run(_publisher, club: club, years: [year]);
    }
    return result;
  }
}
