import 'package:freezed_annotation/freezed_annotation.dart';

part 'activity_type.freezed.dart';

/// Categoria de atividade criada pelo clube, com valor padrão em pontos.
///
/// Todo clube nasce com três: Reunião ordinária, Evento e Campanha — para o
/// secretário cadastrar a primeira atividade sem precisar criar nenhuma.
@freezed
abstract class ActivityType with _$ActivityType {
  const factory ActivityType({
    required String id,
    required String clubId,
    required String name,
    required int defaultPoints,

    /// Preenchido quando o tipo deixa de ser oferecido.
    ///
    /// Não existe exclusão: as atividades passadas mantêm o tipo que tinham, e
    /// o tipo apenas some dos cadastros novos.
    DateTime? archivedAt,
  }) = _ActivityType;

  const ActivityType._();

  /// `true` quando o tipo ainda pode ser escolhido numa atividade nova.
  bool get isOffered => archivedAt == null;
}
