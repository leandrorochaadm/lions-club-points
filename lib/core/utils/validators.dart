import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Validação de **forma** de campo — obrigatório, formato de CNPJ, telefone.
///
/// Isto é apresentação, não domínio: "o CNPJ tem 14 dígitos e dígito
/// verificador válido" é uma regra da Receita, não do clube, e a decisão do
/// clube ("CNPJ único") mora no banco e no repositório.
abstract final class Validators {
  static String? required(String? value) =>
      (value ?? '').trim().isEmpty ? S.requiredField : null;

  /// Nome com sobrenome.
  ///
  /// Não é capricho de formulário: o clube guarda nome e sobrenome separados,
  /// e sem os dois o associado não é criado — o que deixava o secretário com
  /// conta e sem acesso, sem ninguém perceber. Quem decide a regra é o
  /// domínio (`ClubDraft.problem`); aqui ela só chega ao campo enquanto a
  /// pessoa digita.
  static String? fullName(String? value) {
    final vazio = required(value);
    if (vazio != null) return vazio;
    return Member.splitFullName(value ?? '') == null ? S.needsFullName : null;
  }

  /// CNPJ com dígito verificador conferido — evita que um erro de digitação
  /// crie um clube com documento inválido.
  static String? cnpj(String? value) {
    final digits = Fmt.digits(value ?? '');
    if (digits.isEmpty) return S.requiredField;
    if (digits.length != 14) return S.invalidCnpj;
    // Todos os dígitos iguais passam no cálculo, mas não são CNPJ.
    if (RegExp(r'^(\d)\1{13}$').hasMatch(digits)) return S.invalidCnpj;

    final numbers = digits.split('').map(int.parse).toList();
    if (_checkDigit(numbers, 12) != numbers[12] ||
        _checkDigit(numbers, 13) != numbers[13]) {
      return S.invalidCnpj;
    }
    return null;
  }

  /// Telefone brasileiro com DDD, fixo ou celular.
  ///
  /// O DDD é obrigatório e conferido: um número sem ele — ou com DDD que não
  /// existe — não serve para o presidente avisar o secretário pelo WhatsApp,
  /// que é para isso que o campo existe.
  static String? whatsApp(String? value) {
    final digits = Fmt.digits(value ?? '');
    if (digits.isEmpty) return S.requiredField;
    if (digits.length < 10 || digits.length > 11) return S.invalidWhatsApp;
    // DDD brasileiro vai de 11 a 99, e nenhum termina em 0.
    final areaCode = int.parse(digits.substring(0, 2));
    if (areaCode < 11 || digits[1] == '0') return S.invalidAreaCode;
    // Celular no Brasil tem nove dígitos e começa com 9.
    if (digits.length == 11 && digits[2] != '9') return S.invalidWhatsApp;
    return null;
  }

  /// Dígito verificador do CNPJ na posição [position].
  ///
  /// Os pesos vão de 2 a 9, aplicados **do último dígito para o primeiro** —
  /// invertê-los produz um cálculo que recusa CNPJ válido.
  static int _checkDigit(List<int> numbers, int position) {
    var weight = 2;
    var sum = 0;
    for (var i = position - 1; i >= 0; i--) {
      sum += numbers[i] * weight;
      weight++;
      if (weight > 9) weight = 2;
    }
    final rest = sum % 11;
    return rest < 2 ? 0 : 11 - rest;
  }
}
