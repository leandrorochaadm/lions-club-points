import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

part 'club_draft.freezed.dart';

/// Campos que [ClubDraft.problem] sabe apontar.
///
/// São os nomes do formulário, e não os do banco: quem lê esta falha é a tela,
/// para destacar o campo em que a pessoa vai corrigir.
abstract final class ClubDraftFields {
  static const String presidentName = 'presidentName';
  static const String presidentWhatsApp = 'presidentWhatsApp';
  static const String secretaryName = 'secretaryName';
  static const String secretaryWhatsApp = 'secretaryWhatsApp';
}

/// Dados informados no cadastro do clube, antes de o clube existir.
///
/// Não tem `id` nem `slug`: o slug é gerado no domínio e o id, pelo banco.
@freezed
abstract class ClubDraft with _$ClubDraft {
  const factory ClubDraft({
    required String name,
    required String city,
    required String state,
    required String division,
    required String district,
    required String cnpj,
    required String address,
    required String presidentName,
    required String presidentWhatsApp,
    required String secretaryName,
    required String secretaryWhatsApp,
  }) = _ClubDraft;

  const ClubDraft._();

  /// O que impede este cadastro de sair como deve — ou `null`, se nada impede.
  ///
  /// **Existe para que as duas pessoas saiam do cadastro com acesso.** O clube
  /// nasce com presidente e secretário prontos para entrar; um cadastro que
  /// deixa o secretário de fora não é meio cadastro, é um cadastro errado. As
  /// três regras abaixo são exatamente as que produziam esse resultado, e
  /// produziam em silêncio.
  ///
  /// Fica aqui, e não no formulário, porque todas continuariam verdadeiras no
  /// papel: são decisões do clube sobre o que é um cadastro válido, não sobre
  /// como a tela se comporta. A tela consulta este mesmo getter para destacar
  /// o campo enquanto a pessoa digita.
  ValidationFailure? get problem {
    // Nome e sobrenome. O banco exige os dois para criar o associado, e sem
    // associado não há a quem dar o acesso: um secretário chamado só "Carlos"
    // ganhava conta e nenhum vínculo.
    if (Member.splitFullName(presidentName) == null) {
      return const ValidationFailure(
        S.needsFullName,
        field: ClubDraftFields.presidentName,
      );
    }
    if (Member.splitFullName(secretaryName) == null) {
      return const ValidationFailure(
        S.needsFullName,
        field: ClubDraftFields.secretaryName,
      );
    }

    // O número precisa ser um número.
    //
    // Não é a validação de forma do formulário se repetindo aqui: o login e a
    // senha inicial **são** o WhatsApp, e um campo vazio viraria o endereço
    // técnico `@clube.invalid` — conta lixo criada pelo banco, sem dono e
    // ocupando lugar. Quem depende do número ser um número é o domínio, então
    // é ele que exige.
    if (!_isPhone(presidentWhatsApp)) {
      return const ValidationFailure(
        S.invalidWhatsApp,
        field: ClubDraftFields.presidentWhatsApp,
      );
    }
    if (!_isPhone(secretaryWhatsApp)) {
      return const ValidationFailure(
        S.invalidWhatsApp,
        field: ClubDraftFields.secretaryWhatsApp,
      );
    }

    // Números iguais dariam uma conta só, e o secretário entraria como o
    // presidente. São dois acessos, com dois cargos: precisam de dois números.
    if (Fmt.digits(presidentWhatsApp) == Fmt.digits(secretaryWhatsApp)) {
      return const ValidationFailure(
        S.sameWhatsApp,
        field: ClubDraftFields.secretaryWhatsApp,
      );
    }

    // Nome completo repetido colide com o associado do presidente — o clube
    // não tem dois associados com o mesmo nome —, e o vínculo do secretário
    // deixava de ser criado sem que ninguém percebesse.
    if (_sameName(presidentName, secretaryName)) {
      return const ValidationFailure(
        S.sameName,
        field: ClubDraftFields.secretaryName,
      );
    }

    return null;
  }

  /// Telefone brasileiro: dez dígitos com DDD, onze com o nove do celular.
  /// O mesmo piso de [Validators.whatsApp], porque a regra é uma só.
  static bool _isPhone(String value) {
    final digits = Fmt.digits(value);
    return digits.length >= 10 && digits.length <= 11;
  }

  /// Compara nomes como o banco compara: sem espaço sobrando e sem depender de
  /// maiúscula.
  static bool _sameName(String a, String b) =>
      a.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ') ==
      b.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
