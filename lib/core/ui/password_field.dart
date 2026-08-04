import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';

/// Campo de senha com o botão que revela o que foi digitado.
///
/// Existe porque digitar senha às cegas é onde o erro passa — e neste sistema
/// não há recuperação por e-mail: quem errar a senha nova fica trancado do lado
/// de fora até outra pessoa do clube redefinir. O olho é o que evita isso, e
/// por isso ele acompanha **todo** campo de senha, não só o do login.
///
/// O estado do olho pode ser compartilhado entre campos: passe o mesmo
/// [reveal] a dois campos e o toque em um revela os dois — é o que a tela de
/// convite faz com a senha e a confirmação, onde revelar só uma não mostraria
/// a divergência entre elas. Sem [reveal], cada campo cuida do próprio estado.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.labelText,
    super.key,
    this.reveal,
    this.showToggle = true,
    this.toggleKey,
    this.errorText,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String labelText;

  /// Estado do olho, quando ele precisa ser compartilhado com outro campo.
  /// Quem passa é dono: o descarte fica com a tela.
  final ValueNotifier<bool>? reveal;

  /// `false` no campo que segue o olho de outro — a confirmação de senha.
  final bool showToggle;

  final Key? toggleKey;
  final String? errorText;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String)? onFieldSubmitted;
  final List<String>? autofillHints;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  /// Escondida por padrão; o botão revela quando pedido.
  late final ValueNotifier<bool> _obscure = widget.reveal ?? ValueNotifier(true);

  @override
  void dispose() {
    // Só descarta o que criou: o compartilhado pertence a quem o passou.
    if (widget.reveal == null) _obscure.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _obscure,
    builder: (context, obscure, _) => TextFormField(
      controller: widget.controller,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: widget.labelText,
        errorText: widget.errorText,
        suffixIcon: widget.showToggle
            ? IconButton(
                key: widget.toggleKey,
                onPressed: () => _obscure.value = !obscure,
                icon: Icon(
                  obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                ),
                tooltip: obscure ? S.showPassword : S.hidePassword,
              )
            : null,
      ),
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      validator: widget.validator,
    ),
  );
}
