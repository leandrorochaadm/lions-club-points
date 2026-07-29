import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/pages/members_page.dart';
import 'package:lions_club_points/features/members/presentation/pages/paste_members_page.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../helpers/pump_app.dart';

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

const _members = [
  Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa'),
  Member(id: 'm2', clubId: 'c1', firstName: 'Carlos', lastName: 'Souza'),
  Member(
    id: 'm3',
    clubId: 'c1',
    firstName: 'Pedro',
    lastName: 'Lima',
    active: false,
  ),
];

/// Repositório que registra o que foi cadastrado.
class _SpyMemberRepository implements MemberRepository {
  _SpyMemberRepository({this.failure});

  final Failure? failure;
  List<({String firstName, String lastName})>? added;

  @override
  Future<Result<List<Member>>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  }) async {
    added = names;
    if (failure != null) return Result<List<Member>>.failure(failure!);
    return const Result<List<Member>>.success([]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

void main() {
  group('lista de associados', () {
    ProviderContainer container({List<Member> members = _members}) =>
        ProviderContainer(
          overrides: [
            currentClubProvider.overrideWith((ref) async => _club),
            clubMembersProvider('c1').overrideWith((ref) async => members),
          ],
        );

    testWidgets('separa quem está na disputa de quem saiu', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container());
      await tester.pumpAndSettle();

      expect(find.text('2 ativos · 1 fora da disputa'), findsOneWidget);
      expect(find.text('FORA DA DISPUTA'), findsOneWidget);
      // Quem saiu leva a palavra ao lado do nome, não só a seção.
      expect(find.text('Pedro Lima (saiu)'), findsOneWidget);
    });

    testWidgets('clube sem associados oferece colar a lista', (tester) async {
      await pumpApp(
        tester,
        const MembersPage(),
        container: container(members: const []),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nenhum associado cadastrado'), findsOneWidget);
      expect(find.text('Colar lista de nomes'), findsWidgets);
    });
  });

  group('colar lista de nomes', () {
    ProviderContainer container(_SpyMemberRepository repository) =>
        ProviderContainer(
          overrides: [
            currentClubProvider.overrideWith((ref) async => _club),
            memberRepositoryProvider.overrideWithValue(repository),
          ],
        );

    testWidgets('o contador acompanha o que foi colado', (tester) async {
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(_SpyMemberRepository()),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 nomes reconhecidos'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'Ana Costa\nCarlos Souza\nJoão Pereira',
      );
      await tester.pump();

      expect(find.text('3 nomes reconhecidos'), findsOneWidget);
    });

    testWidgets('linha sem sobrenome fica visível e não é cadastrada', (
      tester,
    ) async {
      final repository = _SpyMemberRepository();
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(repository),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Ana Costa\nCarlos');
      await tester.pump();

      expect(find.text('1 nome reconhecido'), findsOneWidget);
      expect(find.textContaining('Carlos'), findsWidgets);

      await tester.tap(find.text('Cadastrar todos'));
      await tester.pumpAndSettle();

      expect(repository.added?.length, 1);
      expect(repository.added?.first.firstName, 'Ana');
    });

    testWidgets('sem nome nenhum, o botão fica desabilitado', (tester) async {
      final repository = _SpyMemberRepository();
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(repository),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cadastrar todos'));
      await tester.pumpAndSettle();

      expect(repository.added, isNull);
    });

    testWidgets('falha ao cadastrar mantém o texto colado na tela', (
      tester,
    ) async {
      final repository = _SpyMemberRepository(failure: const NetworkFailure());
      await pumpApp(
        tester,
        const PasteMembersPage(),
        container: container(repository),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Ana Costa\nCarlos Souza');
      await tester.pump();
      await tester.tap(find.text('Cadastrar todos'));
      await tester.pumpAndSettle();

      // O texto continua lá, e a mensagem aparece ao lado da ação.
      expect(find.text('2 nomes reconhecidos'), findsOneWidget);
      expect(find.textContaining('Verifique sua internet'), findsOneWidget);
    });
  });
}
