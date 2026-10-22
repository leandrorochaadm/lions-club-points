import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

/// Registro de `term` (mandato de um cargo num ano leonístico).
class TermModel {
  const TermModel({
    required this.clubId,
    required this.lionsYear,
    required this.role,
    required this.memberId,
  });

  factory TermModel.fromRecord(RecordModel record) => TermModel(
    clubId: record.get<String>(PbFields.club),
    lionsYear: record.get<int>(PbFields.lionsYear),
    role: record.get<String>(PbFields.role),
    memberId: record.get<String>(PbFields.member),
  );

  final String clubId;
  final int lionsYear;
  final String role;
  final String memberId;

  Term toEntity() => Term(
    clubId: clubId,
    year: LionsYear(lionsYear),
    role: ClubRole.fromApi(role),
    memberId: memberId,
  );
}
