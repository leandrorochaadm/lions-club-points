import 'package:freezed_annotation/freezed_annotation.dart';

part 'attendance.freezed.dart';

/// Presença crua: um associado numa atividade.
///
/// A igualdade por valor deixa o domínio contar o par (atividade, associado)
/// uma vez só, mesmo que a leitura traga repetições.
@freezed
abstract class Attendance with _$Attendance {
  const factory Attendance({
    required String activityId,
    required String memberId,
  }) = _Attendance;
}
