import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/usecases/build_access_message.dart';

void main() {
  const build = BuildAccessMessage();

  String message() => build(
    memberName: 'Carlos Souza',
    clubName: 'Lions Clube Modelo',
    link: 'https://lions-pontos.pages.dev',
    login: '69999990002',
  );

  test('chama a pessoa pelo primeiro nome', () {
    // A mensagem é pessoal, não um ofício.
    expect(message(), startsWith('Carlos, você já pode'));
  });

  test('diz o que a pessoa vai fazer, não como o sistema funciona', () {
    expect(message(), contains('lançar a presença dos associados'));
    expect(message(), contains('Lions Clube Modelo'));
  });

  test('traz usuário e senha, e explica que são o mesmo número', () {
    final text = message();
    expect(text, contains('Usuário: 69999990002'));
    expect(text, contains('Senha: 69999990002'));
    expect(text, contains('É o seu número de WhatsApp nos dois campos.'));
  });

  test('avisa da troca de senha antes de ela acontecer', () {
    // Sem isto, o leigo entra e leva um susto com uma tela que não fecha.
    expect(message(), contains('vai pedir que você escolha uma senha só sua'));
  });

  test('o endereço fica sozinho na linha, sem ponto final', () {
    // É o que faz o WhatsApp transformá-lo em algo tocável.
    final linhas = message().split('\n');
    expect(linhas, contains('https://lions-pontos.pages.dev'));
  });

  test('deixa claro que só duas pessoas usam senha', () {
    // Sem isto, quem recebe imagina que precisa arranjar senha para os 50
    // associados — e a lista de presença nunca sai do papel.
    final text = message();
    expect(text, contains('Só você e o presidente entram com senha'));
    expect(text, contains('Os outros associados não precisam de senha'));
    expect(text, contains('só abrem o endereço do ranking e veem os pontos'));
  });

  test('não explica que quem está no cargo fica fora do ranking', () {
    // A explicação é longa, e aqui ela empurraria para baixo o endereço, o
    // usuário e a senha — o que esta mensagem existe para entregar. Ela aparece
    // no primeiro acesso e na faixa do ranking, diante de quem já entrou.
    final text = message();
    expect(text, isNot(contains('não soma pontos')));
    expect(text, isNot(contains('desconfiança')));
  });

  test('não usa jargão de software', () {
    final text = message().toLowerCase();
    // Palavras inteiras: 'app' solto é jargão, mas está dentro de 'WhatsApp',
    // que é justamente o nome que o associado conhece.
    for (final jargao in ['login', 'credencial', 'aplicativo', 'app']) {
      expect(
        RegExp(r'\b' + jargao + r'\b').hasMatch(text),
        isFalse,
        reason: jargao,
      );
    }
  });
}
