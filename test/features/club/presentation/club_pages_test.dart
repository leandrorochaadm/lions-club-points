import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/grant_access.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:lions_club_points/features/club/presentation/pages/accesses_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/close_year_page.dart';
import 'package:lions_club_points/features/club/presentation/pages/register_club_page.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: 'lions-ji-parana-7k2m',
);

/// Registra a concessão de acesso, para o teste conferir o que foi pedido.
class _SpyAccessRepository implements ClubAccessRepository {
  ({ClubRole role, String memberId, String authUserId})? granted;
  ClubRole? resetFor;

  @override
  Future<Result<String>> resetAccess(ClubRole role) async {
    resetFor = role;
    return const Result<String>.success('69999990002');
  }

  @override
  Future<Result<void>> grant({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  }) async {
    granted = (role: role, memberId: memberId, authUserId: authUserId);
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

Future<Result<String>> _createAccountOk({
  required String username,
  required String password,
}) async => Result<String>.success('user-$username');

/// Portas de autenticação que sempre dão certo: o foco do teste é o clube.
Future<Result<void>> _signUpOk({
  required String username,
  required String password,
}) async => const Result<void>.success(null);

/// Caso de uso que sempre falha com o CNPJ já cadastrado.
class _DuplicateRegisterClub implements ClubRepository {
  int calls = 0;
  @override
  Future<Result<Club>> register({
    required ClubDraft draft,
    required String slug,
    required String presidentMemberName,
    required String secretaryMemberName,
    String? secretaryAuthUserId,
  }) async {
    calls++;
    return const Result<Club>.failure(
      Duplicate(
        'Este clube já está na plataforma. Procure quem tem o acesso '
        'dentro do próprio clube.',
        field: 'cnpj',
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

Future<void> _fillClubForm(WidgetTester tester) async {
  final fields = find.byType(TextFormField);
  const values = [
    'Lions Clube de Ji-Paraná',
    '12345678000195',
    'Ji-Paraná',
    'RO',
    'A',
    'LD-4',
    'Av. Marechal Rondon, 1000',
    'Maria Silva',
    '69999990001',
    'Carlos Souza',
    '69999990002',
  ];
  for (var i = 0; i < values.length; i++) {
    await tester.enterText(fields.at(i), values[i]);
  }
  await tester.pump();
}

void main() {
  group('validação de forma dos campos', () {
    test('CNPJ com dígito verificador errado é recusado', () {
      expect(Validators.cnpj('12345678000100'), isNotNull);
      expect(Validators.cnpj('12345678000195'), isNull);
    });

    test('CNPJ com todos os dígitos iguais é recusado', () {
      expect(Validators.cnpj('11111111111111'), isNotNull);
    });

    test('a máscara não atrapalha a validação', () {
      expect(Validators.cnpj('12.345.678/0001-95'), isNull);
    });

    test('telefone precisa de DDD', () {
      expect(Validators.whatsApp('999990001'), isNotNull);
      expect(Validators.whatsApp('(69) 99999-0001'), isNull);
    });
  });

  group('cadastro do clube', () {
    testWidgets('campo em branco impede o envio e mostra a mensagem', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const RegisterClubPage(),
        container: ProviderContainer(),
        size: const Size(360, 2400),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cadastrar e começar'));
      await tester.pumpAndSettle();

      expect(find.text('Preencha este campo.'), findsWidgets);
    });

    testWidgets(
      'CNPJ já cadastrado aponta o campo, sem revelar quem tem acesso',
      (tester) async {
        final repo = _DuplicateRegisterClub();
        await pumpApp(
          tester,
          const RegisterClubPage(),
          container: ProviderContainer(
            overrides: [
              registerClubProvider.overrideWithValue(
                RegisterClub(
                  repo,
                  SlugGenerator(),
                  _signUpOk,
                  _signUpOk,
                  _createAccountOk,
                ),
              ),
            ],
          ),
          size: const Size(360, 2400),
        );
        await tester.pumpAndSettle();

        await _fillClubForm(tester);
        await tester.tap(find.text('Cadastrar e começar'));
        await tester.pumpAndSettle();

        // O usecase chegou ao repositório: a conta foi criada antes.
        expect(repo.calls, 1);
        expect(
          find.textContaining('Este clube já está na plataforma'),
          findsWidgets,
        );
        // A mensagem não diz quem administra o clube.
        expect(find.textContaining('presidente atual'), findsNothing);
      },
    );
  });

  group('quem tem acesso', () {
    testWidgets('o aviso de saída do ranking aparece antes de confirmar', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [
          currentClubProvider.overrideWith((ref) async => _club),
          clubAccessesProvider('c1').overrideWith(
            (ref) async => const [
              ClubAccess(
                id: 'ac1',
                clubId: 'c1',
                role: ClubRole.secretary,
                memberId: 'm2',
                memberName: 'Carlos Souza',
                authUserId: 'u2',
              ),
            ],
          ),
          clubMembersProvider('c1').overrideWith(
            (ref) async => const [
              Member(
                id: 'm1',
                clubId: 'c1',
                firstName: 'Ana',
                lastName: 'Costa',
              ),
            ],
          ),
        ],
      );

      await pumpApp(tester, const AccessesPage(), container: container);
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trocar pessoa').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ana Costa'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('sai do ranking e não concorre ao prêmio'),
        findsOneWidget,
      );
      expect(
        find.textContaining('presenças dele continuam sendo registradas'),
        findsOneWidget,
      );
      expect(find.text('Confirmar'), findsOneWidget);
    });
  });

  group('conceder acesso a quem ainda não tem conta', () {
    ProviderContainer container(_SpyAccessRepository accesses) =>
        ProviderContainer(
          overrides: [
            currentClubProvider.overrideWith((ref) async => _club),
            clubAccessRepositoryProvider.overrideWithValue(accesses),
            clubAccessesProvider('c1').overrideWith((ref) async => const []),
            clubMembersProvider('c1').overrideWith(
              (ref) async => const [
                Member(
                  id: 'm2',
                  clubId: 'c1',
                  firstName: 'Carlos',
                  lastName: 'Souza',
                ),
              ],
            ),
            grantAccessProvider.overrideWith(
              (ref) => GrantAccess(accesses, _createAccountOk),
            ),
          ],
        );

    testWidgets('cargo sem ninguém oferece dar acesso', (tester) async {
      // Antes, a tela só informava que não havia acesso — e não havia caminho
      // nenhum para criar o do secretário, que é quem mais usa o sistema.
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(_SpyAccessRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ninguém com acesso ainda'), findsNWidgets(2));
      expect(find.text('Dar acesso'), findsNWidgets(2));
    });

    testWidgets('pede o associado e o WhatsApp, e avisa antes de confirmar', (
      tester,
    ) async {
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dar acesso').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carlos Souza'));
      await tester.pumpAndSettle();

      // Um campo só: o número é o login e também a senha inicial. Não há
      // usuário nem senha a inventar.
      expect(find.text('Acesso de Carlos Souza'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '(69) 99999-0002');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      // O aviso exigido pelo requisito, antes de qualquer escrita.
      expect(
        find.textContaining('sai do ranking e não concorre ao prêmio'),
        findsOneWidget,
      );
      expect(accesses.granted, isNull);

      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(accesses.granted?.role, ClubRole.president);
      expect(accesses.granted?.memberId, 'm2');
    });

    testWidgets('depois de criar, oferece a mensagem pronta para o WhatsApp', (
      tester,
    ) async {
      // O sistema não avisa ninguém: quem avisa é o presidente, e sem a
      // mensagem pronta ele sai sem saber o que dizer.
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dar acesso').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carlos Souza'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '69999990002');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(find.text('Carlos já pode entrar'), findsOneWidget);
      expect(find.text('Copiar para o WhatsApp'), findsOneWidget);
      // A credencial fica à vista, porque também é ditada por telefone.
      expect(find.text('69999990002'), findsNWidgets(2));
    });

    testWidgets('telefone incompleto não cria acesso nenhum', (tester) async {
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dar acesso').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carlos Souza'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), '99999');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(find.text('Telefone inválido.'), findsOneWidget);
      expect(accesses.granted, isNull);
    });
  });

  group('devolver o acesso a quem perdeu a senha', () {
    ProviderContainer container(_SpyAccessRepository accesses) =>
        ProviderContainer(
          overrides: [
            currentClubProvider.overrideWith((ref) async => _club),
            clubAccessRepositoryProvider.overrideWithValue(accesses),
            clubAccessesProvider('c1').overrideWith(
              (ref) async => const [
                ClubAccess(
                  id: 'ac1',
                  clubId: 'c1',
                  role: ClubRole.secretary,
                  memberId: 'm2',
                  memberName: 'Carlos Souza',
                  authUserId: 'u2',
                ),
              ],
            ),
            clubMembersProvider('c1').overrideWith((ref) async => const []),
          ],
        );

    Future<void> abrirMenu(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Devolver o acesso').last);
      await tester.pumpAndSettle();
    }

    testWidgets('explica o que vai acontecer antes de confirmar', (
      tester,
    ) async {
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await abrirMenu(tester);

      expect(find.text('Devolver o acesso a Carlos Souza?'), findsOneWidget);
      expect(
        find.textContaining('A senha volta a ser o WhatsApp'),
        findsOneWidget,
      );
      expect(
        find.textContaining('A senha atual deixa de funcionar'),
        findsOneWidget,
      );
      // Nada acontece sem o segundo toque.
      expect(accesses.resetFor, isNull);
    });

    testWidgets('voltar não devolve acesso nenhum', (tester) async {
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await abrirMenu(tester);
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(accesses.resetFor, isNull);
    });

    testWidgets('confirmado, devolve e oferece a mensagem para o WhatsApp', (
      tester,
    ) async {
      // O presidente sai daqui com o texto pronto: o sistema não avisa
      // ninguém, e sem isso ele teria de explicar por conta própria.
      final accesses = _SpyAccessRepository();
      await pumpApp(
        tester,
        const AccessesPage(),
        container: container(accesses),
      );
      await tester.pumpAndSettle();

      await abrirMenu(tester);
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(accesses.resetFor, ClubRole.secretary);
      expect(find.text('Carlos já pode entrar'), findsOneWidget);
      expect(find.text('Copiar para o WhatsApp'), findsOneWidget);
    });
  });

  group('encerrar o ano', () {
    ProviderContainer container({
      YearStatus? status,
      List<MemberScore> scores = const [
        MemberScore(
          memberId: 'm1',
          fullName: 'Maria Silva',
          points: 120,
          participations: 12,
        ),
      ],
    }) => ProviderContainer(
      overrides: [
        nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        currentClubProvider.overrideWith((ref) async => _club),
        clubRankingProvider('c1', _year).overrideWith(
          (ref) async => Ranking.from(
            year: _year,
            scores: scores,
            status: status ?? YearStatus.open(_year),
            hasActivity: true,
          ),
        ),
      ],
    );

    testWidgets('mostra o associado mais atuante e o que o encerramento faz', (
      tester,
    ) async {
      await pumpApp(tester, const CloseYearPage(), container: container());
      await tester.pumpAndSettle();

      expect(find.text('Associado mais atuante'), findsOneWidget);
      expect(find.text('Maria Silva'), findsOneWidget);
      expect(find.text('120 pontos · 12 participações'), findsOneWidget);
      expect(
        find.textContaining('será preciso falar com o administrador'),
        findsOneWidget,
      );
    });

    testWidgets('mostra os dois quando há empate na liderança', (tester) async {
      await pumpApp(
        tester,
        const CloseYearPage(),
        container: container(
          scores: const [
            MemberScore(
              memberId: 'm1',
              fullName: 'Maria Silva',
              points: 120,
              participations: 12,
            ),
            MemberScore(
              memberId: 'm2',
              fullName: 'Ana Costa',
              points: 120,
              participations: 12,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Maria Silva'), findsOneWidget);
      expect(find.text('Ana Costa'), findsOneWidget);
    });

    testWidgets('ano já encerrado não pode ser encerrado de novo', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const CloseYearPage(),
        container: container(
          status: YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ano encerrado'), findsOneWidget);
    });
  });
}
