import 'package:freezed_annotation/freezed_annotation.dart';

part 'admin_club.freezed.dart';

/// Um clube na lista do administrador da plataforma.
///
/// **É menos que `Club`, e é assim que deve ser.** A lista mostra o suficiente
/// para escolher em qual clube entrar — nome, onde fica, tamanho e se está
/// bloqueado. Os dados completos vêm em `AdminClubDetail`, quando o
/// administrador abrir um.
@freezed
abstract class AdminClub with _$AdminClub {
  const factory AdminClub({
    required String id,
    required String name,

    /// A UF. Distingue clubes de mesmo nome em estados diferentes, que é o caso
    /// que acontece de verdade.
    required String state,
    required int memberCount,
    required bool isBlocked,
  }) = _AdminClub;

  const AdminClub._();
}
