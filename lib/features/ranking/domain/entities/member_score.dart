import 'package:freezed_annotation/freezed_annotation.dart';

part 'member_score.freezed.dart';

/// Pontuação apurada de um associado num ano leonístico, antes de virar
/// posição no ranking.
///
/// É o que o repositório entrega: quem concorre, quanto somou e quantas
/// participações teve. Quem entra nesta lista já foi decidido — associados
/// ativos, sem os dirigentes do ano consultado. **Transformar isto em posições
/// é decisão do domínio**, em [Ranking].
@freezed
abstract class MemberScore with _$MemberScore {
  const factory MemberScore({
    required String memberId,
    required String fullName,

    /// Soma das presenças em atividades não canceladas e dos lançamentos
    /// avulsos. Zero é um valor legítimo: quem não pontuou aparece no ranking.
    required int points,

    /// Cada presença **ou** lançamento avulso conta uma participação. É o
    /// primeiro critério de desempate.
    required int participations,
  }) = _MemberScore;

  const MemberScore._();
}
