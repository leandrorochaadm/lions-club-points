import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';

/// Cadastra o clube de quem já entrou pelo convite.
///
/// **Não cria conta nenhuma, e é aí que está a mudança.** Antes, este caso de
/// uso abria a sessão do presidente no provedor de autenticação e só então
/// chamava o banco — dois sistemas sem transação em comum. Quando a segunda
/// escrita falhava, a conta ficava para trás, e o remédio era apagá-la: código
/// que chegou a apagar a conta de um usuário real por engano.
///
/// Agora a conta já existe quando esta chamada acontece. Ela nasceu na etapa
/// anterior, deliberada, e o convite reivindicado é o que autoriza o cadastro.
/// **Não há nada a desfazer**: uma falha aqui deixa a pessoa exatamente onde
/// estava, com a conta em pé e o convite ainda utilizável, e ela tenta de novo.
///
/// Continua sendo caso de uso porque **decide** — recusa a UF inválida antes de
/// tocar no banco — e porque **compõe**: o slug é gerado aqui e o CNPJ é
/// normalizado aqui.
class RegisterClub {
  const RegisterClub(this._repository, this._slugGenerator);

  final ClubRepository _repository;
  final SlugGenerator _slugGenerator;

  Future<Result<ClubRegistration>> call(ClubDraft draft) async {
    if (draft.problem case final problem?) {
      return Result<ClubRegistration>.failure(problem);
    }

    // O CNPJ é guardado só com dígitos: a máscara da tela não pode criar dois
    // cadastros para o mesmo clube.
    final normalized = draft.copyWith(
      cnpj: Fmt.digits(draft.cnpj),
      state: draft.state.trim().toUpperCase(),
    );

    return _repository.register(
      draft: normalized,
      slug: _slugGenerator(draft.name),
    );
  }
}
