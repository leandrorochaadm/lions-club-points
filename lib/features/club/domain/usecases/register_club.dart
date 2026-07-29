import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';

/// Cadastra o clube e já deixa quem preencheu como presidente.
///
/// Sem aprovação de ninguém: o clube é criado imediatamente e o acesso é
/// liberado na hora.
class RegisterClub {
  const RegisterClub(this._repository, this._slugGenerator);

  final ClubRepository _repository;
  final SlugGenerator _slugGenerator;

  Future<Result<Club>> call(ClubDraft draft) {
    // O CNPJ é guardado só com dígitos: a máscara da tela não pode criar dois
    // cadastros para o mesmo clube.
    final normalized = draft.copyWith(cnpj: Fmt.digits(draft.cnpj));

    return _repository.register(
      draft: normalized,
      slug: _slugGenerator(draft.name),
      // O presidente do cadastro vira o primeiro associado da lista e sai do
      // ranking do ano — é ele quem passa a lançar.
      presidentMemberName: draft.presidentName,
    );
  }
}
