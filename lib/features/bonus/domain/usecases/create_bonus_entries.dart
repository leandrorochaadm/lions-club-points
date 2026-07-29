import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/repositories/bonus_repository.dart';

/// Lança pontos avulsos para um ou vários associados.
///
/// As três regras que o clube definiu, todas verificadas aqui e não na tela:
///
/// - **observação obrigatória** — sem ela o lançamento não é concluído, porque
///   é o que explica o ponto no extrato;
/// - **pelo menos um associado** escolhido;
/// - **o valor vem do motivo** e não é digitado por quem lança. Por isso o
///   rascunho não tem campo de pontos: não há onde informar outro valor.
class CreateBonusEntries {
  const CreateBonusEntries(this._repository);

  final BonusEntryRepository _repository;

  Future<Result<void>> call(BonusEntryDraft draft) {
    if (draft.note.trim().isEmpty) {
      return Future.value(
        const Result<void>.failure(
          ValidationFailure('Escreva o que aconteceu.', field: 'note'),
        ),
      );
    }

    if (draft.memberIds.isEmpty) {
      return Future.value(
        const Result<void>.failure(
          ValidationFailure(
            'Escolha pelo menos um associado.',
            field: 'members',
          ),
        ),
      );
    }

    return _repository.create(draft.copyWith(note: draft.note.trim()));
  }
}
