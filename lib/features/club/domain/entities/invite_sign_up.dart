import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

part 'invite_sign_up.freezed.dart';

/// Campos que [InviteSignUp.problem] sabe apontar.
///
/// São os nomes do formulário, e não os do banco: quem lê a falha é a tela,
/// para destacar o campo em que a pessoa vai corrigir.
abstract final class InviteSignUpFields {
  static const String code = 'code';
  static const String fullName = 'fullName';
  static const String whatsApp = 'whatsApp';
  static const String password = 'password';
  static const String confirmation = 'confirmation';
  static const String role = 'role';
}

/// O que a pessoa preenche ao aceitar um convite.
///
/// **A conta nasce daqui, e nunca mais com senha conhecida por terceiro.** Até
/// a `0014`, o acesso do secretário nascia com o WhatsApp dele como senha —
/// número que circula no grupo do clube — e o presidente tinha de comunicá-lo.
/// Aqui quem escolhe a senha é o dono dela, uma vez só, com confirmação.
@freezed
abstract class InviteSignUp with _$InviteSignUp {
  const factory InviteSignUp({
    required String code,
    required String fullName,
    required String whatsApp,
    required String password,
    required String confirmation,

    /// O tipo do convite, lido da prévia. Decide se o cargo é perguntado.
    required InviteKind kind,

    /// Só é usado em convite de fundador; no de parceiro o cargo vem do
    /// convite, e o que estiver aqui é ignorado pelo banco.
    ClubRole? role,
  }) = _InviteSignUp;

  const InviteSignUp._();

  /// O WhatsApp só com dígitos — é ele que vira o login da conta.
  ///
  /// Cada um digita o número de um jeito, e `(69) 99999-0102` e `69999990102`
  /// precisam ser a mesma conta. Sem esta normalização, a mesma pessoa criaria
  /// duas contas conforme a máscara que usou.
  String get login => Fmt.digits(whatsApp);

  /// O que impede este aceite de sair como deve — ou `null`, se nada impede.
  ///
  /// Fica aqui, e não no formulário, porque todas as regras continuariam
  /// verdadeiras no papel: são decisões sobre o que é um acesso válido, não
  /// sobre como a tela se comporta. A tela consulta o mesmo getter para
  /// destacar o campo enquanto a pessoa digita.
  ValidationFailure? get problem {
    // Sem código não há convite a aceitar. Só acontece quando alguém abre
    // `/criar-conta` sem o parâmetro do link.
    if (code.trim().isEmpty) {
      return const ValidationFailure(
        S.requiredField,
        field: InviteSignUpFields.code,
      );
    }

    // O banco guarda nome e sobrenome separados, e sem os dois o associado não
    // é criado — o que deixaria a pessoa com conta e sem vínculo.
    if (Member.splitFullName(fullName) == null) {
      return const ValidationFailure(
        S.needsFullName,
        field: InviteSignUpFields.fullName,
      );
    }

    // O número **é** o login: um campo vazio viraria o endereço técnico
    // `@clube.invalid`, conta lixo sem dono ocupando lugar.
    final digits = login;
    if (digits.length < 10 || digits.length > 11) {
      return const ValidationFailure(
        S.invalidWhatsApp,
        field: InviteSignUpFields.whatsApp,
      );
    }

    // A mesma política da troca obrigatória, e pelo mesmo motivo: senha que é
    // o próprio número não é senha, é o número outra vez.
    if (PasswordPolicy.validate(password, login: digits) case final problem?) {
      return ValidationFailure(problem, field: InviteSignUpFields.password);
    }

    // Digitada às cegas: errar aqui trancaria a pessoa para fora, e não há
    // recuperação por e-mail neste sistema.
    if (PasswordPolicy.confirm(password, confirmation) case final problem?) {
      return ValidationFailure(problem, field: InviteSignUpFields.confirmation);
    }

    // Só o convite de fundador pergunta o cargo. No de parceiro, o cargo vem
    // do convite e exigi-lo aqui recusaria um aceite perfeitamente válido.
    if (kind == InviteKind.founder && role == null) {
      return const ValidationFailure(
        S.requiredField,
        field: InviteSignUpFields.role,
      );
    }

    return null;
  }
}
