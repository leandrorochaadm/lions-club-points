import 'package:lions_club_points/core/utils/formatters.dart';

/// Regras da senha que a pessoa cria no primeiro acesso.
///
/// Existe porque o acesso nasce com uma senha fraca de propósito: **o login e
/// a senha inicial são o WhatsApp da pessoa**. É a credencial mais simples
/// possível de comunicar — o presidente não precisa passar nada, porque o
/// secretário já sabe o próprio número.
///
/// O preço disso é que o número circula: está no grupo do clube e na agenda de
/// dezenas de associados. Enquanto a senha inicial valer, alguém de dentro do
/// clube pode entrar no lugar do dono. **Foi uma decisão consciente**, e o que
/// a sustenta é a troca obrigatória no primeiro acesso — por isso estas regras
/// não são cosméticas:
///
/// - a senha nova **não pode ser o telefone**, senão a troca não muda nada;
/// - nem uma variação boba dele, como o número com máscara ou ao contrário;
/// - nem um dígito repetido ou uma sequência.
///
/// Mora no domínio porque continuaria valendo se a tela mudasse, e porque
/// precisa de teste sem widget.
abstract final class PasswordPolicy {
  /// Mínimo aceito pelo provedor de autenticação, e o piso do que faz sentido.
  static const int minLength = 6;

  /// Minimum length of the member access password.
  // REQ-010. Duplicated on purpose in `c_min_password_length`, in
  // `submit_membership_request` (SQL).
  static const int memberMinLength = 8;

  // REQ-010: counts characters, as `char_length` does in the database.
  static bool isLongEnough(String password) => password.runes.length >= memberMinLength;

  // REQ-010: exact comparison, no trimming.
  static bool confirms(String password, String confirmation) => password == confirmation;

  /// Devolve a mensagem do problema, ou `null` quando a senha serve.
  ///
  /// [login] é o WhatsApp com que a pessoa entra — é contra ele que a senha é
  /// comparada.
  static String? validate(String password, {required String login}) {
    if (password.isEmpty) return 'Escolha uma senha.';

    if (password.length < minLength) {
      return 'A senha precisa ter pelo menos $minLength caracteres.';
    }

    final digits = Fmt.digits(password);
    final loginDigits = Fmt.digits(login);

    // O caso que a troca obrigatória existe para impedir. Comparar só os
    // dígitos pega '(69) 99999-0002' e '69999990002' como a mesma coisa.
    if (loginDigits.isNotEmpty && digits == loginDigits) {
      return 'Escolha uma senha diferente do seu WhatsApp.';
    }

    // O número ao contrário, ou o número com algo colado na frente ou atrás,
    // é o mesmo segredo com um disfarce.
    if (loginDigits.length >= 8 && (digits.contains(loginDigits) || digits.contains(_reversed(loginDigits)))) {
      return 'Escolha uma senha que não seja o seu WhatsApp.';
    }

    if (_allSameCharacter(password)) {
      return 'Escolha uma senha com caracteres diferentes.';
    }

    if (_isSequence(digits) && digits.length == password.length) {
      return 'Escolha uma senha que não seja uma sequência.';
    }

    return null;
  }

  /// Confere se as duas digitações batem — o campo de confirmação existe
  /// porque a senha é digitada às cegas, e errar aqui tranca a pessoa para
  /// fora sem ninguém para socorrer.
  static String? confirm(String password, String confirmation) =>
      password == confirmation ? null : 'As duas senhas não são iguais.';

  static String _reversed(String value) => String.fromCharCodes(value.runes.toList().reversed);

  static bool _allSameCharacter(String value) => value.split('').toSet().length == 1;

  /// `123456`, `654321` e afins.
  static bool _isSequence(String digits) {
    if (digits.length < minLength) return false;
    var crescente = true;
    var decrescente = true;
    for (var i = 1; i < digits.length; i++) {
      final anterior = int.parse(digits[i - 1]);
      final atual = int.parse(digits[i]);
      if (atual != anterior + 1) crescente = false;
      if (atual != anterior - 1) decrescente = false;
    }
    return crescente || decrescente;
  }
}
