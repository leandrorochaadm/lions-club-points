import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/pages/members_page.dart';
import 'package:lions_club_points/features/members/presentation/pages/paste_members_page.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../helpers/pump_app.dart';

Club _club({DateTime? blockedAt}) => Club(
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
  slug: 'modelo-7k2m',
  blockedAt: blockedAt,
);

const _members = [
  Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa'),
  Member(id: 'm2', clubId: 'c1', firstName: 'Carlos', lastName: 'Souza'),
];

class _Spy implements MemberRepository {
  final List<String> writes = [];

  @override
  Future<Result<List<Member>>> list(String clubId) async => const Result.success(_members);

  @override
  Future<Result<Member>> add({required String clubId, required String firstName, required String lastName}) async {
    writes.add('add');
    return Result.success(Member(id: 'n', clubId: clubId, firstName: firstName, lastName: lastName));
  }

  @override
  Future<Result<List<Member>>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  }) async {
    writes.add('addMany');
    return const Result.success([]);
  }

  @override
  Future<Result<Member>> rename({required String memberId, required String firstName, required String lastName}) async {
    writes.add('rename');
    return Result.success(Member(id: memberId, clubId: 'c1', firstName: firstName, lastName: lastName));
  }

  @override
  Future<Result<void>> setActive({required String memberId, required bool active}) async {
    writes.add('setActive');
    return const Result.success(null);
  }
}

const _blockedText = 'Este clube está bloqueado. Fale com o administrador da plataforma.';
const _takenText = 'Já existe um associado com este nome no clube.';

void main() {
  late _Spy spy;

  ProviderContainer container({bool blocked = false}) {
    spy = _Spy();
    return ProviderContainer(
      overrides: [
        currentClubProvider.overrideWith((ref) async => _club(blockedAt: blocked ? DateTime(2027) : null)),
        memberRepositoryProvider.overrideWithValue(spy),
      ],
    );
  }

  Future<void> saveName(WidgetTester tester, String name) async {
    await tester.enterText(find.byKey(MemberNameDialogKeys.nameField), name);
    await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
    await tester.pumpAndSettle();
  }

  group('blocked club', () {
    testWidgets('add shows the blocked message and writes nothing', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container(blocked: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.addButton));
      await tester.pumpAndSettle();
      await saveName(tester, 'João Pereira');

      expect(find.text(_blockedText), findsOneWidget);
      expect(spy.writes, isEmpty);
    });

    testWidgets('toggle shows the blocked message and writes nothing', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container(blocked: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuToggle('m1')));
      await tester.pumpAndSettle();

      expect(find.text(_blockedText), findsOneWidget);
      expect(spy.writes, isEmpty);
    });

    testWidgets('paste keeps the text and writes nothing', (tester) async {
      await pumpApp(tester, const PasteMembersPage(), container: container(blocked: true));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(PasteMembersKeys.namesField), 'João Pereira');
      await tester.pump();
      await tester.tap(
        find.descendant(of: find.byKey(PasteMembersKeys.submitBar), matching: find.byType(ElevatedButton)),
      );
      await tester.pumpAndSettle();

      expect(find.text(_blockedText), findsOneWidget);
      expect(find.text('1 nome reconhecido'), findsOneWidget);
      expect(spy.writes, isEmpty);
    });
  });

  group('taken name', () {
    testWidgets('add refuses an existing name', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.addButton));
      await tester.pumpAndSettle();
      await saveName(tester, 'Ana Costa');

      expect(find.text(_takenText), findsOneWidget);
      expect(spy.writes, isEmpty);
    });

    testWidgets('rename refuses another member name', (tester) async {
      await pumpApp(tester, const MembersPage(), container: container());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MembersPageKeys.menu('m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MembersPageKeys.menuRename('m1')));
      await tester.pumpAndSettle();
      await saveName(tester, 'Carlos Souza');

      expect(find.text(_takenText), findsOneWidget);
      expect(spy.writes, isEmpty);
    });
  });
}
