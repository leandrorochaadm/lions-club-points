import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';

/// Quem esteve presente numa participação, **com nome**.
///
/// É usecase, e não leitura direta no provider, por duas razões que o critério
/// do projeto trata como decisivas: **compõe** duas leituras (as presenças e os
/// associados) e **depende de outra feature** (`members`). Feito no provider, a
/// tela de participações passaria a depender da `presentation` de associados.
///
/// Duas decisões de domínio moram aqui:
///
/// 1. **Quem saiu do clube continua na lista.** A saída preserva as presenças
///    já marcadas — apagar o nome de quem esteve na reunião reescreveria a ata.
/// 2. **Ordem alfabética.** A presença é conferida contra a lista de chamada, e
///    procurar um nome numa ordem qualquer é o que torna a conferência lenta.
///    A ordem que o banco devolve é a das linhas de presença, não a do olho.
class GetActivityParticipants {
  const GetActivityParticipants(this._activities, this._members);

  final ActivityRepository _activities;
  final MemberRepository _members;

  Future<Result<List<Member>>> call({
    required String clubId,
    required String activityId,
  }) async {
    final attendance = await _activities.attendanceOf(activityId);
    if (attendance case Failed(:final failure)) return Result.failure(failure);
    final presentIds = attendance.valueOrNull ?? const <String>{};

    // A segunda leitura só acontece se houver alguém: participação recém-criada,
    // ainda sem chamada, não precisa da lista inteira de associados.
    if (presentIds.isEmpty) return const Result.success([]);

    final members = await _members.list(clubId);
    if (members case Failed(:final failure)) return Result.failure(failure);

    final present = [
      for (final member in members.valueOrNull ?? const <Member>[])
        if (presentIds.contains(member.id)) member,
    ]..sort((a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()));

    return Result.success(present);
  }
}
