import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';

/// Trava de escrita: clube bloqueado ou ano leonístico encerrado.
///
/// Ao **editar** uma atividade, o chamador checa o ano da data antiga **e** o da
/// data nova.
abstract final class WriteGuard {
  /// `null` quando a escrita é permitida; senão, a falha que a impede.
  /// Clube bloqueado vence o ano encerrado quando os dois valem.
  static Failure? check({required Club club, YearStatus? status}) {
    if (club.isBlocked) return const ClubBlocked();
    if (status != null && status.isClosed) return YearClosed(status.year.label);
    return null;
  }
}
