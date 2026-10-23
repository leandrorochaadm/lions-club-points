import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

part 'term.freezed.dart';

/// Mandato congelado de um cargo num ano leonístico.
///
/// Serve para tirar do ranking de anos passados quem foi dirigente naquele ano.
@freezed
abstract class Term with _$Term {
  const factory Term({
    required String clubId,
    required LionsYear year,
    required ClubRole role,
    required String memberId,
  }) = _Term;
}
