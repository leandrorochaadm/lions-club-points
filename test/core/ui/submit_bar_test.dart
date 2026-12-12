import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton, AppButtonVariant, AppMotion, ShakeOnError;

import '../../helpers/pump_app.dart';

/// Fronteira **widget → notifier (escrita)**.
///
/// As regras da escrita moram todas no [SubmitBar], e por isso o teste delas
/// mora aqui — não espalhado pelas telas. Um teste por tela provaria que
/// *aquela* tela ligou o botão certo; só um teste da peça prova que a regra
/// vale também para as telas que ainda não foram escritas.
///
/// Duas das regras não eram afirmadas em teste nenhum antes deste arquivo, e
/// são as que custam mais caro quando quebram:
///
/// - **duplo toque não envia duas vezes** — presença lançada em dobro é
///   pontuação errada no ranking, descoberta semanas depois;
/// - **erro não limpa o formulário** — na marcação de presença o secretário
///   está de pé, na frente do clube, e refazer a lista é o pior resultado
///   possível.
///
/// ## A conclusão não se infere do estado — quem responde é `onSubmit`
///
/// Já se inferiu, e errava nos dois sentidos. O estado inicial de um formulário
/// `AsyncValue<void>` é `AsyncData(null)`, o **mesmo** do sucesso: quando a
/// resposta chega antes do quadro seguinte, o `setState(AsyncLoading)` e o do
/// resultado caem num único `build`, a barra comparava `AsyncData` com
/// `AsyncData`, não via mudança nenhuma, e `onSuccess` não disparava — o
/// usuário salvava e continuava na tela. No sentido oposto, um formulário que
/// barra na validação sem tocar no estado teria de ser distinguido de um envio
/// concluído, e não havia como.
///
/// Hoje `SubmitBar.onSubmit` devolve `bool`: o formulário **diz** se o envio
/// começou. Nada aqui depende mais de o envio atravessar um quadro — e o
/// [_Envio] existe pelo motivo oposto, para **segurar** a resposta e afirmar o
/// que acontece com o botão enquanto o envio está no ar.
class _Formulario extends StatefulWidget {
  const _Formulario({
    required this.state,
    required this.onSubmit,
    this.blockedBy,
    this.enabled = true,
    this.onSuccess,
    this.onFieldError,
  });

  final AsyncValue<void> state;
  final Future<bool> Function() onSubmit;
  final Failure? blockedBy;
  final bool enabled;
  final VoidCallback? onSuccess;
  final bool Function(FieldFailure failure)? onFieldError;

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextField(controller: _controller),
    bottomNavigationBar: SubmitBar(
      label: 'Salvar',
      state: widget.state,
      onSubmit: widget.onSubmit,
      onSuccess: widget.onSuccess,
      onFieldError: widget.onFieldError,
      blockedBy: widget.blockedBy,
      enabled: widget.enabled,
    ),
  );
}

/// Hospeda o formulário e faz o que um notifier de escrita faz: entra em
/// `AsyncLoading` ao enviar e termina em `AsyncData` ou `AsyncError`.
class _Host extends StatefulWidget {
  const _Host({
    required this.onSubmit,
    this.blockedBy,
    this.enabled = true,
    this.started = true,
    this.reconheceCampo = true,
    this.withOnSuccess = true,
    super.key,
  });

  final Future<void> Function() onSubmit;
  final Failure? blockedBy;
  final bool enabled;

  /// Falso finge um formulário que se barra sozinho — validação reprovada,
  /// confirmação recusada — sem chegar a enviar nada.
  final bool started;

  /// Falso finge uma tela que **não tem** o campo apontado pela falha.
  final bool reconheceCampo;

  /// Falso finge uma tela que fica onde está depois de salvar.
  final bool withOnSuccess;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  AsyncValue<void> _state = const AsyncData<void>(null);

  int envios = 0;
  int sucessos = 0;
  FieldFailure? campoComErro;

  Future<bool> _submit() async {
    envios++;
    if (!widget.started) return false;
    setState(() => _state = const AsyncLoading<void>());
    try {
      await widget.onSubmit();
      if (mounted) setState(() => _state = const AsyncData<void>(null));
      return true;
    } on Failure catch (error, stack) {
      // O mesmo que o `.unwrap()` de um notifier produz: a `Failure` cai no
      // ramo de erro do `AsyncValue`. E `AsyncError` **preserva o valor
      // anterior** — é essa preservação que faz erro parecer sucesso quando a
      // ordem da checagem está trocada.
      if (mounted) setState(() => _state = AsyncError<void>(error, stack));
      return true;
    }
  }

  @override
  Widget build(BuildContext context) => _Formulario(
    state: _state,
    onSubmit: _submit,
    blockedBy: widget.blockedBy,
    enabled: widget.enabled,
    onSuccess: widget.withOnSuccess ? () => sucessos++ : null,
    onFieldError: (failure) {
      if (!widget.reconheceCampo) return false;
      campoComErro = failure;
      return true;
    },
  );
}

/// Um envio em andamento, cuja resposta o teste entrega quando quiser.
///
/// É o que garante que `AsyncLoading` seja visto em um quadro antes do
/// resultado — ver o comentário de [_Formulario].
class _Envio {
  _Envio(this.host, this._resposta);

  final _HostState host;
  final Completer<void> _resposta;

  void concluir() => _resposta.complete();

  void falhar(Failure failure) => _resposta.completeError(failure);
}

Future<_Envio> _pumpFormulario(
  WidgetTester tester, {
  Failure? blockedBy,
  bool enabled = true,
  bool reconheceCampo = true,
  bool withOnSuccess = true,
}) async {
  final resposta = Completer<void>();
  final key = GlobalKey<_HostState>();

  await pumpApp(
    tester,
    _Host(
      key: key,
      onSubmit: () => resposta.future,
      blockedBy: blockedBy,
      enabled: enabled,
      reconheceCampo: reconheceCampo,
      withOnSuccess: withOnSuccess,
    ),
    container: ProviderContainer(),
  );

  return _Envio(key.currentState!, resposta);
}

Finder get _innerButton => find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(TextButton));

void main() {
  testWidgets('duplo toque não envia duas vezes', (tester) async {
    // O envio fica pendente: é a janela em que o segundo toque acontece na vida
    // real — rede lenta, usuário impaciente.
    final envio = await _pumpFormulario(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    // Enquanto envia, o botão está ocupado pelo indicador e não aceita toque.
    expect(tester.widget<TextButton>(_innerButton).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Toque pela chave, e não pelo rótulo, porque o rótulo está escondido.
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    expect(
      envio.host.envios,
      1,
      reason: 'o segundo toque não pode virar envio',
    );

    envio.concluir();
    await tester.pumpAndSettle();
  });

  testWidgets('dois toques no mesmo quadro também não enviam duas vezes', (
    tester,
  ) async {
    // O caso que o teste acima não alcança: os dois toques cabem no **mesmo**
    // quadro, antes de qualquer `build`. Depender de `onPressed` virar nulo não
    // basta — o botão ainda está vivo no segundo toque, porque a barra sequer
    // se reconstruiu. Quem barra é o guarda síncrono dentro de `_submit`.
    final envio = await _pumpFormulario(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.tap(find.byKey(SubmitBarKeys.submit), warnIfMissed: false);
    await tester.pump();

    expect(
      envio.host.envios,
      1,
      reason: 'o toque em duplicata não pode virar dois lançamentos',
    );

    envio.concluir();
    await tester.pumpAndSettle();
  });

  testWidgets('sucesso sai da tela mesmo sem o envio atravessar um quadro', (
    tester,
  ) async {
    // A regressão que deixava o formulário aberto depois de salvar: o
    // repositório responde antes do quadro seguinte, o `AsyncLoading` nunca é
    // pintado, e o formulário sai de `AsyncData(null)` para o mesmo
    // `AsyncData(null)`. Não há transição de estado que denuncie a conclusão —
    // só a resposta de `onSubmit`.
    final key = GlobalKey<_HostState>();
    await pumpApp(
      tester,
      _Host(key: key, onSubmit: () async {}),
      container: ProviderContainer(),
    );

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(
      key.currentState!.sucessos,
      1,
      reason: 'salvar precisa tirar o usuário da tela',
    );
  });

  testWidgets('formulário que barra a si mesmo devolve o botão', (
    tester,
  ) async {
    // `onSubmit` devolvendo `false` — validação reprovada, confirmação
    // recusada. Nada foi enviado: não há sucesso a comemorar, e o botão volta a
    // aceitar toque em vez de ficar travado esperando um resultado que não vem.
    final key = GlobalKey<_HostState>();
    await pumpApp(
      tester,
      _Host(key: key, onSubmit: () async {}, started: false),
      container: ProviderContainer(),
    );

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(
      key.currentState!.envios,
      2,
      reason: 'o botão precisa continuar tocável',
    );
    expect(
      key.currentState!.sucessos,
      0,
      reason: 'envio que não começou não é sucesso',
    );
  });

  testWidgets('erro do envio não limpa o que o usuário digitou', (
    tester,
  ) async {
    final envio = await _pumpFormulario(tester);

    await tester.enterText(find.byType(TextField), 'presença da Ana Costa');
    await tester.pump();

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    envio.falhar(const NetworkFailure());
    await tester.pumpAndSettle();

    // O formulário permanece: mesmo campo, mesmo conteúdo. Se a tela tivesse
    // sido substituída pela mensagem de erro, não haveria `TextField`.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('presença da Ana Costa'), findsOneWidget);

    // E o erro aparece ao lado da ação que falhou, com a mensagem da `Failure`
    // — não em diálogo que rouba o contexto.
    expect(find.text(const NetworkFailure().message), findsOneWidget);

    // O botão volta a aceitar toque: tentar de novo não custa refazer nada.
    expect(find.text('Salvar'), findsOneWidget);
    expect(envio.host.envios, 1);
  });

  testWidgets('erro não é confundido com sucesso', (tester) async {
    // `AsyncError` preserva o valor anterior, então `hasValue` continua
    // verdadeiro depois da falha. Se a checagem de erro não viesse primeiro, a
    // tela trataria erro como sucesso e sairia do formulário levando o que o
    // usuário digitou. Este caso é o que trava aquela ordem.
    final envio = await _pumpFormulario(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    envio.falhar(const NetworkFailure());
    await tester.pumpAndSettle();

    expect(envio.host.sucessos, 0);
  });

  testWidgets('sucesso sai da tela uma única vez', (tester) async {
    final envio = await _pumpFormulario(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    envio.concluir();
    await tester.pumpAndSettle();

    expect(envio.host.sucessos, 1);

    // Quadros seguintes não repetem a saída: `onSuccess` navega, e chamá-lo
    // duas vezes empilharia duas rotas.
    await tester.pump();
    await tester.pump();
    expect(envio.host.sucessos, 1);
  });

  testWidgets('sem toque, nenhuma transição vira sucesso', (tester) async {
    // Um notifier de escrita com `build` assíncrono nasce em `AsyncLoading` e
    // emite `AsyncData` em seguida — transição idêntica à de um envio
    // bem-sucedido. Sem a exigência do toque, o usuário seria tirado da tela
    // antes de preencher qualquer coisa.
    var sucessos = 0;
    var state = const AsyncValue<void>.loading();
    late StateSetter refazer;

    await pumpApp(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          refazer = setState;
          return _Formulario(
            state: state,
            onSubmit: () async => true,
            onSuccess: () => sucessos++,
          );
        },
      ),
      container: ProviderContainer(),
    );

    refazer(() => state = const AsyncData<void>(null));
    await tester.pumpAndSettle();

    expect(sucessos, 0);
  });

  testWidgets('validação que aponta campo não vira faixa', (tester) async {
    const failure = ValidationFailure(
      'Escreva o que aconteceu.',
      field: 'note',
    );
    final envio = await _pumpFormulario(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    envio.falhar(failure);
    await tester.pumpAndSettle();

    // A falha vai para o formulário, que destaca o campo…
    expect(envio.host.campoComErro, failure);
    // …e não aparece como faixa genérica acima do botão.
    expect(find.text(failure.message), findsNothing);
  });

  testWidgets('campo que a tela não conhece cai na faixa, e não some', (
    tester,
  ) async {
    // O caso do cadastro do clube: a tabela tem duas colunas únicas, e a tela
    // só sabe destacar o CNPJ. Sem a resposta do formulário, a falha da outra
    // era entregue mesmo assim — e o usuário não via erro nenhum.
    const failure = Duplicate('Não foi possível concluir.', field: 'slug');
    final envio = await _pumpFormulario(tester, reconheceCampo: false);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    envio.falhar(failure);
    await tester.pumpAndSettle();

    // O formulário recusou o campo…
    expect(envio.host.campoComErro, isNull);
    // …então a mensagem aparece na faixa.
    expect(find.byKey(SubmitBarKeys.errorBanner), findsOneWidget);
    expect(find.text(failure.message), findsOneWidget);
  });

  testWidgets('faixa de campo recusado some no envio seguinte', (tester) async {
    const failure = Duplicate('Não foi possível concluir.', field: 'slug');
    final envio = await _pumpFormulario(tester, reconheceCampo: false);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    envio.falhar(failure);
    await tester.pumpAndSettle();
    expect(find.byKey(SubmitBarKeys.errorBanner), findsOneWidget);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();

    expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
  });

  testWidgets('validação sem campo apontado cai na faixa', (tester) async {
    // Sem `field` não há onde destacar, e a mensagem tem de aparecer em algum
    // lugar. Este caso é o que impede a falha de sumir sem deixar rastro.
    const failure = ValidationFailure('Escolha ao menos um associado.');
    final envio = await _pumpFormulario(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    envio.falhar(failure);
    await tester.pumpAndSettle();

    expect(find.text(failure.message), findsOneWidget);
  });

  testWidgets('ano encerrado desabilita o envio antes do toque', (
    tester,
  ) async {
    const failure = YearClosed('2026-2027');
    final envio = await _pumpFormulario(tester, blockedBy: failure);

    // O motivo fica visível: o usuário não preenche para só então descobrir
    // que o ano fechou.
    expect(find.text(failure.message), findsOneWidget);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(
      envio.host.envios,
      0,
      reason: 'impedimento conhecido antes do toque não deve chegar ao envio',
    );
  });

  testWidgets('regra do próprio formulário desabilita sem mostrar faixa', (
    tester,
  ) async {
    // Campo obrigatório em branco não é falha: é o formulário ainda
    // incompleto. Faixa de erro aqui acusaria o usuário de um erro que ele não
    // cometeu.
    final envio = await _pumpFormulario(tester, enabled: false);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pumpAndSettle();

    expect(envio.host.envios, 0);
    expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
  });

  testWidgets('ação secundária aparece ao lado do botão principal', (
    tester,
  ) async {
    // Usada nos diálogos de confirmação — 'Voltar' ao lado de 'Cancelar
    // atividade'. Sem ela, o formulário fica só com a ação principal.
    await pumpApp(
      tester,
      Scaffold(
        bottomNavigationBar: SubmitBar(
          label: 'Salvar',
          state: const AsyncData<void>(null),
          onSubmit: () async => true,
          secondary: const OutlinedButton(
            key: Key('voltar'),
            onPressed: null,
            child: Text('Voltar'),
          ),
        ),
      ),
      container: ProviderContainer(),
    );

    expect(find.byKey(SubmitBarKeys.secondary), findsOneWidget);
    expect(find.text('Voltar'), findsOneWidget);
    expect(find.byKey(SubmitBarKeys.submit), findsOneWidget);
  });

  testWidgets('ação destrutiva usa a cor de erro do tema', (tester) async {
    // Cancelar atividade, encerrar ano: o botão precisa se destacar como
    // destrutivo, na cor de erro — nunca literal, sempre do `Theme`.
    await pumpApp(
      tester,
      Scaffold(
        bottomNavigationBar: SubmitBar(
          label: 'Cancelar atividade',
          state: const AsyncData<void>(null),
          onSubmit: () async => true,
          destructive: true,
        ),
      ),
      container: ProviderContainer(),
    );

    expect(
      tester
          .widget<AppButton>(find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(AppButton)))
          .variant,
      AppButtonVariant.danger,
    );
  });

  testWidgets('a faixa de erro tem chave própria', (tester) async {
    final envio = await _pumpFormulario(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    envio.falhar(const NetworkFailure());
    await tester.pumpAndSettle();

    expect(find.byKey(SubmitBarKeys.errorBanner), findsOneWidget);
  });

  testWidgets('validação barrada não treme nem mostra check', (tester) async {
    await pumpApp(
      tester,
      _Host(onSubmit: () async {}, started: false, withOnSuccess: false),
      container: ProviderContainer(),
    );

    final restingPosition = tester.getTopLeft(_innerButton);
    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text(S.submitDone), findsNothing);
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(_innerButton), restingPosition);
    expect(find.text(S.submitDone), findsNothing);
    expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
    expect(tester.takeException(), isNull);
    expect(tester.widget<TextButton>(_innerButton).onPressed, isNotNull);
  });

  testWidgets('falha carrega até a resposta e treme, sem check', (tester) async {
    final envio = await _pumpFormulario(tester, withOnSuccess: false);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    expect(
      find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(CircularProgressIndicator)),
      findsOneWidget,
    );

    envio.falhar(const NetworkFailure());
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byKey(SubmitBarKeys.errorBanner), matching: find.byType(ShakeOnError)),
      findsOneWidget,
    );
    expect(find.text(S.submitDone), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sucesso sem onSuccess mostra o check e Pronto', (tester) async {
    final envio = await _pumpFormulario(tester, withOnSuccess: false);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    expect(find.text(S.submitDone), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    envio.concluir();
    await tester.pump();
    await tester.pump(const AppMotion().medium);

    expect(find.text(S.submitDone), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('sucesso com onSuccess chama uma vez e não mostra check', (tester) async {
    final envio = await _pumpFormulario(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    envio.concluir();
    await tester.pump();
    await tester.pump(const AppMotion().medium);

    expect(find.text(S.submitDone), findsNothing);
    expect(envio.host.sucessos, 1);
    await tester.pumpAndSettle();
    expect(envio.host.sucessos, 1);
  });

  testWidgets('falha que chega antes de onSubmit responder não escapa', (tester) async {
    final answer = Completer<bool>();
    var state = const AsyncData<void>(null) as AsyncValue<void>;
    late StateSetter rebuild;
    await pumpApp(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          rebuild = setState;
          return _Formulario(state: state, onSubmit: () => answer.future);
        },
      ),
      container: ProviderContainer(),
    );

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    rebuild(() => state = const AsyncError<void>(NetworkFailure(), StackTrace.empty));
    await tester.pump();
    answer.complete(true);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(SubmitBarKeys.errorBanner), findsOneWidget);
    expect(tester.widget<TextButton>(_innerButton).onPressed, isNotNull);
  });

  testWidgets('sair da tela com o envio no ar não quebra', (tester) async {
    final envio = await _pumpFormulario(tester);

    await tester.tap(find.byKey(SubmitBarKeys.submit));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    envio.concluir();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
