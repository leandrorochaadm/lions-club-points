import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/core/ui/no_club_view.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import 'package:lions_club_points/core/ui/keys/core_keys.dart';

import '../../helpers/pump_app.dart';

/// Registra as chamadas — o que importa aqui é **quais** acontecem.
class _FakeAuth implements AuthRepository {
  _FakeAuth();

  final List<String> calls = [];

  @override
  Future<Result<void>> signOut() async {
    calls.add('sair');
    return const Result<void>.success(null);
  }

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// O Riverpod 3 reagenda sozinho um provider que falhou. Aqui a falha é o
/// próprio objeto de teste — sem desligar a repetição, o teste termina com um
/// temporizador pendente e o `pumpAndSettle` nunca assenta.
Duration? _semRepetir(int count, Object error) => null;

ProviderContainer _container(
  Object erro, {
  _FakeAuth? auth,
  bool comConvite = true,
}) => ProviderContainer(
  retry: _semRepetir,
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    currentClubProvider.overrideWith((ref) async => throw erro),
    authRepositoryProvider.overrideWithValue(auth ?? _FakeAuth()),
    founderInviteProvider.overrideWith(
      (ref) async => FounderInvite(pending: comConvite),
    ),
  ],
);

void main() {
  testWidgets('conta sem clube não vira tela de erro genérica', (tester) async {
    // O caso é o cadastro de clube interrompido no meio. "Não foi possível
    // carregar" e um "tentar de novo" que repete o mesmo caminho não
    // ajudariam em nada.
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NoClubForAccount()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsOneWidget);
    // O `ErrorView` está na árvore — é ele que desvia —, mas nada do erro
    // comum aparece: nem o título, nem o "Tentar de novo" que repetiria o
    // mesmo caminho.
    expect(find.text(S.errorTitle), findsNothing);
    expect(find.text(S.tryAgain), findsNothing);
  });

  testWidgets('explica o que houve e o que fazer', (tester) async {
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NoClubForAccount()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.text('Esta conta não está ligada a um clube'), findsOneWidget);
    expect(
      find.textContaining('entre de novo com o seu número de WhatsApp'),
      findsOneWidget,
    );
    expect(
      find.textContaining('cadastro de clube foi interrompido'),
      findsOneWidget,
    );
  });

  testWidgets('a ação principal é continuar, e sair fica em segundo plano', (
    tester,
  ) async {
    // Com o cadastro por convite, a causa mais comum deste estado passou a ser
    // a pessoa que criou a conta e ainda não cadastrou o clube — e para ela a
    // saída é seguir, não desfazer.
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NoClubForAccount()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(NoClubViewKeys.registerClub), findsOneWidget);
    expect(find.text(S.noClubRegisterClub), findsOneWidget);
    expect(find.text(S.noClubSignOut), findsOneWidget);
  });

  testWidgets('sem convite de fundador, não há botão de cadastrar clube', (
    tester,
  ) async {
    // **O caso que este teste fecha.** Quem teve o aceite de um convite de
    // parceiro recusado — nome completo igual ao de outro associado — fica com
    // a conta em pé, sem `club_access`, e aterrissa aqui. Oferecer o cadastro
    // a essa pessoa é mandá-la preencher sete campos para tomar a recusa do
    // banco no fim. O cadastro de clube é por convite, e só por convite.
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NoClubForAccount(), comConvite: false),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsOneWidget);
    expect(find.byKey(NoClubViewKeys.registerClub), findsNothing);
    expect(find.text(S.noClubRegisterClub), findsNothing);

    // A saída continua existindo, e o texto diz onde conseguir o convite —
    // sem isto a pessoa procuraria um botão que não está na tela.
    expect(find.byKey(NoClubViewKeys.signOut), findsOneWidget);
    expect(
      find.textContaining('peça o convite a quem administra a plataforma'),
      findsOneWidget,
    );
  });

  testWidgets('enquanto a leitura do convite não chega, o botão não aparece', (
    tester,
  ) async {
    // Esta tela já é o ramo de erro de outra leitura: um `AsyncView` aqui
    // daria erro dentro de erro. Carregando ou falhando, a regra é a mesma —
    // não afirmar o que ainda não se sabe. Quem tem convite continua com o
    // caminho pelo link, e a tela de cadastro refaz a leitura.
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: ProviderContainer(
        retry: _semRepetir,
        overrides: [
          nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
          currentClubProvider.overrideWith(
            (ref) async => throw const NoClubForAccount(),
          ),
          authRepositoryProvider.overrideWithValue(_FakeAuth()),
          // Nunca completa: é o carregamento eterno.
          founderInviteProvider.overrideWith(
            (ref) => Completer<FounderInvite>().future,
          ),
        ],
      ),
      size: const Size(360, 900),
    );
    await tester.pump();

    expect(find.byType(NoClubView), findsOneWidget);
    expect(find.byKey(NoClubViewKeys.registerClub), findsNothing);
    expect(find.byKey(NoClubViewKeys.signOut), findsOneWidget);
  });

  testWidgets('continuar leva ao cadastro do clube', (tester) async {
    // É a retomada de quem parou entre criar a conta e cadastrar o clube.
    await pumpAppWithRouter(
      tester,
      const Scaffold(body: ErrorView(failure: NoClubForAccount())),
      container: ProviderContainer(
        retry: _semRepetir,
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuth()),
          // Sem este override a leitura fica carregando para sempre, e a tela
          // — que não afirma o que não sabe — esconderia o botão.
          founderInviteProvider.overrideWith(
            (ref) async => const FounderInvite(pending: true),
          ),
        ],
      ),
      destinations: const ['/cadastrar-clube'],
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(NoClubViewKeys.registerClub));
    await tester.tap(find.byKey(NoClubViewKeys.registerClub));
    await tester.pumpAndSettle();

    expect(find.text('destino: /cadastrar-clube'), findsOneWidget);
  });

  testWidgets('quem não lança presença sabe que nem precisa entrar', (
    tester,
  ) async {
    // Associado comum não tem conta nenhuma: ele só abre o endereço do
    // ranking. Sem esta linha, ele ficaria tentando entrar.
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NoClubForAccount()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Se você não lança presença, não precisa entrar'),
      findsOneWidget,
    );
  });

  testWidgets('falha de rede continua sendo tela de erro, com tentar de novo', (
    tester,
  ) async {
    // A distinção importa: rede é falha passageira, e repetir resolve.
    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: _container(const NetworkFailure()),
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsNothing);
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text(S.errorTitle), findsOneWidget);
    expect(find.text(S.tryAgain), findsOneWidget);
  });

  testWidgets('clube encontrado não mostra nada disso', (tester) async {
    final container = ProviderContainer(
      retry: _semRepetir,
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        authRepositoryProvider.overrideWithValue(_FakeAuth()),
        currentClubProvider.overrideWith(
          (ref) async => const Club(
            id: 'c1',
            name: 'Lions Clube Modelo',
            city: 'Cidade Exemplo',
            state: 'RO',
            division: 'A',
            district: 'LD-4',
            cnpj: '11222333000181',
            address: 'Rua X',
            presidentName: 'Maria Silva',
            presidentWhatsApp: '69999990001',
            secretaryName: 'Carlos Souza',
            secretaryWhatsApp: '69999990002',
            slug: 'lions-clube-modelo-7k2m',
          ),
        ),
        clubYearsProvider(
          'c1',
        ).overrideWith((ref) async => const [LionsYear(2026)]),
        clubRankingProvider(
          'c1',
          const LionsYear(2026),
        ).overrideWith((ref) async => throw const NetworkFailure()),
      ],
    );

    await pumpApp(
      tester,
      const ClubRankingPage(),
      container: container,
      size: const Size(360, 900),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsNothing);
    // Cabeçalho traz o nome curto: o prefixo `Lions Clube` não cabe em 360 px.
    expect(find.text('Modelo'), findsOneWidget);
  });

  testWidgets('o desvio vale para qualquer tela, não só o ranking', (
    tester,
  ) async {
    // A garantia do refactor: quem exibe é o `ErrorView`, então as doze telas
    // que dependem do clube atual acertam sem repetir nada — e a décima
    // terceira também.
    await pumpApp(
      tester,
      const Scaffold(body: ErrorView(failure: NoClubForAccount())),
      container: ProviderContainer(
        retry: _semRepetir,
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuth()),
          // Sem este override a leitura fica carregando para sempre, e a tela
          // — que não afirma o que não sabe — esconderia o botão.
          founderInviteProvider.overrideWith(
            (ref) async => const FounderInvite(pending: true),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsOneWidget);
    expect(find.text(S.errorTitle), findsNothing);
  });

  testWidgets('a tela não apaga a conta sozinha', (tester) async {
    // A limpeza já rodava aqui, "na detecção". Mas a tela não sabe que a conta
    // é órfã: sabe que uma leitura devolveu "não encontrado" — o mesmo que a
    // RLS produz ao esconder a linha, e o que uma sessão ainda não propagada
    // produz logo depois do cadastro. Apagar por esse palpite custou o acesso
    // de quem acabara de cadastrar o clube.
    final auth = _FakeAuth();

    await pumpApp(
      tester,
      const Scaffold(body: ErrorView(failure: NoClubForAccount())),
      container: ProviderContainer(
        retry: _semRepetir,
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          // Sem este override a leitura fica carregando para sempre, e a tela
          // — que não afirma o que não sabe — esconderia o botão.
          founderInviteProvider.overrideWith(
            (ref) async => const FounderInvite(pending: true),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NoClubView), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('sair apenas encerra a sessão — não apaga conta nenhuma', (
    tester,
  ) async {
    // **O caso mais caro que este teste impede.** Entre criar a conta pelo
    // convite e cadastrar o clube, o fundador está exatamente neste estado. Se
    // o botão apagasse a conta, ela sumiria com o convite já reivindicado por
    // ela — nem recomeçar seria possível.
    final auth = _FakeAuth();

    await pumpAppWithRouter(
      tester,
      const Scaffold(body: ErrorView(failure: NoClubForAccount())),
      container: ProviderContainer(
        retry: _semRepetir,
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          // Sem este override a leitura fica carregando para sempre, e a tela
          // — que não afirma o que não sabe — esconderia o botão.
          founderInviteProvider.overrideWith(
            (ref) async => const FounderInvite(pending: true),
          ),
        ],
      ),
      destinations: const ['/entrada'],
    );
    await tester.pumpAndSettle();

    // A explicação continua no ar, sem faixa de erro por cima.
    expect(find.text(S.noClubTitle), findsOneWidget);
    expect(find.text(S.errorTitle), findsNothing);

    await tester.ensureVisible(find.byKey(NoClubViewKeys.signOut));
    await tester.tap(find.byKey(NoClubViewKeys.signOut));
    await tester.pumpAndSettle();

    expect(auth.calls, ['sair']);
  });
}
