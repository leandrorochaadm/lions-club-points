import 'package:flutter/services.dart';

/// Máscaras de digitação — CNPJ e telefone brasileiro.
///
/// Isto é apresentação: a máscara existe para quem digita, não para o banco.
/// O que é gravado passa por `Fmt.digits()` antes, então mudar a máscara não
/// muda dado nenhum.
abstract final class Masks {
  /// `12.345.678/0001-95` — para o campo de CNPJ.
  static TextInputFormatter get cnpj => const _PatternMask('##.###.###/####-##');

  /// `(69) 3333-0001` até o décimo dígito, `(69) 99999-0001` a partir do
  /// décimo primeiro.
  ///
  /// O DDD faz parte do campo: a máscara já abre com os parênteses para deixar
  /// claro que ele é esperado, sem precisar de instrução em texto.
  static TextInputFormatter get phone => const _PhoneMask();

  /// Campo de login: o do dirigente é o WhatsApp (máscara de telefone); o do
  /// administrador é um e-mail. Com letra ou `@`, o texto passa como digitado.
  static TextInputFormatter get login => const _LoginMask();
}

/// Aplica um padrão fixo onde `#` é dígito e o resto é separador literal.
class _PatternMask extends TextInputFormatter {
  const _PatternMask(this.pattern);

  final String pattern;

  int get _maxDigits => pattern.split('#').length - 1;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _applyMask(pattern, _maxDigits, oldValue, newValue);
}

/// Telefone com DDD, alternando entre fixo (10 dígitos) e celular (11).
class _PhoneMask extends TextInputFormatter {
  const _PhoneMask();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = _onlyDigits(newValue.text);
    // Até dez dígitos o padrão é o do fixo; o décimo primeiro empurra o campo
    // para o formato de celular. Usar sempre o de celular mostraria
    // `(69) 33330-001` no meio da digitação de um fixo.
    final pattern = digits.length > 10 ? '(##) #####-####' : '(##) ####-####';
    return _applyMask(
      pattern,
      digits.length > 10 ? 11 : 10,
      oldValue,
      newValue,
    );
  }
}

/// Telefone enquanto só houver dígitos e separadores; texto livre com letra ou
/// `@`.
class _LoginMask extends TextInputFormatter {
  const _LoginMask();

  static final RegExp _freeText = RegExp(r'[A-Za-z@]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (_freeText.hasMatch(newValue.text)) return newValue;
    return const _PhoneMask().formatEditUpdate(oldValue, newValue);
  }
}

String _onlyDigits(String value) => value.replaceAll(RegExp(r'\D'), '');

/// Remonta o texto sob o padrão e recoloca o cursor no mesmo dígito.
///
/// A posição é contada em **dígitos**, não em caracteres: sem isso, editar no
/// meio do campo joga o cursor para o fim a cada tecla.
TextEditingValue _applyMask(
  String pattern,
  int maxDigits,
  TextEditingValue oldValue,
  TextEditingValue value,
) {
  var digits = _onlyDigits(value.text);
  var deletedDigit = false;

  // Backspace sobre um separador: o texto encurtou mas os dígitos são os
  // mesmos. Sem este caso a máscara recoloca o separador e o campo trava — a
  // tecla parece não funcionar. Apagar o separador apaga o dígito antes dele.
  if (value.text.length < oldValue.text.length && digits == _onlyDigits(oldValue.text) && digits.isNotEmpty) {
    digits = digits.substring(0, digits.length - 1);
    deletedDigit = true;
  }

  // Campo vazio fica vazio: montar `(` sozinho esconderia o exemplo do
  // `hintText` e faria o validador de obrigatório ver conteúdo.
  if (digits.isEmpty) return TextEditingValue.empty;

  final limited = digits.length > maxDigits ? digits.substring(0, maxDigits) : digits;

  var digitsBeforeCursor = _onlyDigits(
    value.text.substring(0, value.selection.end.clamp(0, value.text.length)),
  ).length;
  // O dígito que o backspace levou estava antes do cursor: sem descontá-lo, o
  // cursor andaria uma casa para a frente a cada separador apagado.
  if (deletedDigit && digitsBeforeCursor > 0) digitsBeforeCursor--;

  final buffer = StringBuffer();
  var consumed = 0;
  var cursor = 0;
  for (final char in pattern.split('')) {
    // Terminados os dígitos, os separadores logo em seguida ainda entram — é o
    // que fecha `(69)` assim que o DDD está completo, em vez de deixar `(69`
    // pendurado até a próxima tecla.
    if (consumed >= limited.length && char == '#') break;
    if (char == '#') {
      buffer.write(limited[consumed]);
      consumed++;
      if (consumed <= digitsBeforeCursor) cursor = buffer.length;
    } else {
      buffer.write(char);
      // O separador entra junto com o dígito anterior: assim o cursor fica
      // depois dele, e a próxima tecla não precisa "pular" a pontuação.
      if (consumed <= digitsBeforeCursor) cursor = buffer.length;
    }
  }

  final text = buffer.toString();
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: cursor.clamp(0, text.length)),
  );
}
