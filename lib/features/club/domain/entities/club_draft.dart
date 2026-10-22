import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';

part 'club_draft.freezed.dart';

/// Campos que [ClubDraft.problem] sabe apontar.
///
/// São os nomes do formulário, e não os do banco: quem lê esta falha é a tela,
/// para destacar o campo em que a pessoa vai corrigir.
abstract final class ClubDraftFields {
  static const String state = 'state';
  static const String cnpj = 'cnpj';
}

/// Dados informados no cadastro do clube, antes de o clube existir.
///
/// **Só dados do clube.** Nome e WhatsApp dos dirigentes saíram daqui: o
/// fundador já se identificou ao aceitar o convite, e o segundo dirigente vai
/// se identificar ao aceitar o dele. Pedir de novo seria pedir o que o sistema
/// já sabe — e era o que permitia cadastrar um clube em nome de terceiros.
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
  }) = _ClubDraft;

  const ClubDraft._();

  /// As 27 unidades federativas. Lista fechada porque é fechada de verdade —
  /// não é campo livre de duas letras.
  static const Set<String> states = {
    'AC',
    'AL',
    'AP',
    'AM',
    'BA',
    'CE',
    'DF',
    'ES',
    'GO',
    'MA',
    'MT',
    'MS',
    'MG',
    'PA',
    'PB',
    'PR',
    'PE',
    'PI',
    'RJ',
    'RN',
    'RS',
    'RO',
    'RR',
    'SC',
    'SP',
    'SE',
    'TO',
  };

  /// O que impede este cadastro de sair como deve — ou `null`, se nada impede.
  ///
  /// **As duas regras que saíram daqui não foram abandonadas.** "Presidente e
  /// secretário não podem ter o mesmo WhatsApp" e "não podem ter o mesmo nome
  /// completo" comparavam dois campos que a mesma tela coletava; com o convite,
  /// os dois nunca preenchem o mesmo formulário e não há o que comparar em
  /// memória. Cada uma passou a ser garantida no ponto em que se manifesta:
  ///
  /// - **mesmo número** é impossível por construção — o login é o número, e
  ///   duas contas não podem ter o mesmo endereço técnico;
  /// - **mesmo nome completo** é recusado por `unique (club_id, first_name,
  ///   last_name)`, que existe desde a `0001`.
  ///
  /// Não é regra vazando para `data/`: é a mesma mudança que ocorre quando
  /// "não há dois clubes com o mesmo CNPJ" passa a ser um índice único em vez
  /// de um `if`.
  ValidationFailure? get problem {
    // A UF vira `char(2)` no banco, sem lista fechada lá: um "XX" digitado por
    // engano entraria e só apareceria no relatório do distrito, meses depois.
    if (!states.contains(state.trim().toUpperCase())) {
      return const ValidationFailure(
        S.invalidState,
        field: ClubDraftFields.state,
      );
    }

    return null;
  }
}
