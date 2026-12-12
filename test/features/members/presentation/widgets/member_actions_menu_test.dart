import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/members/presentation/widgets/member_actions_menu.dart';

import '../../../../helpers/member_repository_fakes.dart';
import '../../../../helpers/pump_app.dart';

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
  slug: 'modelo-7k2m',
);

const _members = [
  Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa'),
  Member(id: 'm3', clubId: 'c1', firstName: 'Pedro', lastName: 'Lima', active: false),
];

/// Holds [setActive] open until [release], to try a second tap while the first change is in flight.
class _HeldMemberRepository extends SpyMemberRepository {
  _HeldMemberRepository() : super(members: _members);

  final _gate = Completer<void>();
  int setActiveCalls = 0;

  void release() => _gate.complete();

  @override
  Future<Result<void>> setActive({required String memberId, required bool active}) async {
    setActiveCalls++;
    await _gate.future;
    return super.setActive(memberId: memberId, active: active);
  }
}

ProviderContainer _container({SpyMemberRepository? repository, bool clubLoads = true}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    currentClubProvider.overrideWith((ref) => clubLoads ? Future.value(_club) : Completer<Club>().future),
    clubMembersProvider('c1').overrideWith((ref) async => _members),
    memberRepositoryProvider.overrideWithValue(repository ?? SpyMemberRepository(members: _members)),
  ],
);

/// The menu on an app bar, as the member screen shows it.
Widget _host(String memberId) => Scaffold(
  appBar: AppBar(actions: [MemberActionsMenu(memberId: memberId)]),
  body: const SizedBox(),
);

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(MemberActionsMenuKeys.menu));
  await tester.pumpAndSettle();
}

Future<void> _tapItem(WidgetTester tester, Key item) async {
  await _openMenu(tester);
  await tester.tap(find.byKey(item));
  await tester.pumpAndSettle();
}

bool _enabled(WidgetTester tester, Key item) => tester.widget<PopupMenuItem<Object?>>(find.byKey(item)).enabled;

void main() {
  group('MemberActionsMenu', () {
    // The member screen: 3 items with icon and text, in this order
    testWidgets('should show the three member actions', (tester) async {
      await pumpApp(tester, _host('m1'), container: _container());
      await tester.pumpAndSettle();
      await _openMenu(tester);

      final items = [
        MemberActionsMenuKeys.accessLinkItem,
        MemberActionsMenuKeys.renameItem,
        MemberActionsMenuKeys.disputeItem,
      ];
      for (final item in items) {
        expect(find.byKey(item), findsOneWidget);
        expect(find.descendant(of: find.byKey(item), matching: find.byType(Icon)), findsOneWidget);
      }
      expect(find.text(S.accessLinkTitle), findsOneWidget);
      expect(find.text(S.editName), findsOneWidget);
      expect(find.text(S.markOutOfDispute), findsOneWidget);
      final tops = [for (final item in items) tester.getTopLeft(find.byKey(item)).dy];
      expect(tops, orderedEquals([...tops]..sort()));
    });

    // REQ-047: the access link opens from the menu
    testWidgets('should open the access link from the menu', (tester) async {
      await pumpAppWithRouter(
        tester,
        _host('m1'),
        container: _container(),
        destinations: [Routes.memberAccessLink],
      );
      await tester.pumpAndSettle();

      await _tapItem(tester, MemberActionsMenuKeys.accessLinkItem);

      expect(find.text('destino: ${Routes.toMemberAccessLink('m1')}'), findsOneWidget);
    });

    testWidgets('should open the rename dialog from the menu', (tester) async {
      final repository = SpyMemberRepository(members: _members);
      await pumpApp(tester, _host('m1'), container: _container(repository: repository));
      await tester.pumpAndSettle();

      await _tapItem(tester, MemberActionsMenuKeys.renameItem);

      final field = find.byKey(MemberNameDialogKeys.nameField);
      expect(
        tester.widget<TextFormField>(find.descendant(of: field, matching: find.byType(TextFormField))).controller?.text,
        'Ana Costa',
      );
      await tester.enterText(field, 'Ana Paula Costa');
      await tester.tap(find.byKey(MemberNameDialogKeys.saveButton));
      await tester.pumpAndSettle();

      expect(repository.renamed, (memberId: 'm1', firstName: 'Ana', lastName: 'Paula Costa'));
    });

    testWidgets('should mark the member out of dispute from the menu', (tester) async {
      final repository = SpyMemberRepository(members: _members);
      await pumpApp(tester, _host('m1'), container: _container(repository: repository));
      await tester.pumpAndSettle();

      await _tapItem(tester, MemberActionsMenuKeys.disputeItem);

      expect(repository.toggled, (memberId: 'm1', active: false));
    });

    testWidgets('should bring the member back to dispute from the menu', (tester) async {
      final repository = SpyMemberRepository(members: _members);
      await pumpApp(tester, _host('m3'), container: _container(repository: repository));
      await tester.pumpAndSettle();
      await _openMenu(tester);
      expect(find.text(S.bringBackToDispute), findsOneWidget);
      await tester.tap(find.byKey(MemberActionsMenuKeys.disputeItem));
      await tester.pumpAndSettle();

      expect(repository.toggled, (memberId: 'm3', active: true));
    });

    // No internet: the failure message, as today; the item works again
    testWidgets('should show the failure message when toggling dispute fails', (tester) async {
      final repository = SpyMemberRepository(members: _members, setActiveFailure: const NetworkFailure());
      await pumpApp(tester, _host('m1'), container: _container(repository: repository));
      await tester.pumpAndSettle();

      await _tapItem(tester, MemberActionsMenuKeys.disputeItem);

      expect(find.textContaining('Verifique sua internet'), findsOneWidget);
      await _openMenu(tester);
      expect(_enabled(tester, MemberActionsMenuKeys.disputeItem), isTrue);
    });

    // Double tap on the dispute item: 1 call to setActive
    testWidgets('should toggle dispute once when tapped twice', (tester) async {
      final repository = _HeldMemberRepository();
      await pumpApp(tester, _host('m1'), container: _container(repository: repository));
      await tester.pumpAndSettle();

      await _tapItem(tester, MemberActionsMenuKeys.disputeItem);
      await _openMenu(tester);
      expect(_enabled(tester, MemberActionsMenuKeys.disputeItem), isFalse);
      await tester.tap(find.byKey(MemberActionsMenuKeys.disputeItem), warnIfMissed: false);
      await tester.pumpAndSettle();

      repository.release();
      await tester.pumpAndSettle();

      expect(repository.setActiveCalls, 1);
    });

    // The club list still loading: rename and dispute disabled, the access link active
    testWidgets('should disable rename and dispute until the member loads', (tester) async {
      await pumpApp(tester, _host('m1'), container: _container(clubLoads: false));
      await tester.pump();
      await _openMenu(tester);

      expect(_enabled(tester, MemberActionsMenuKeys.accessLinkItem), isTrue);
      expect(_enabled(tester, MemberActionsMenuKeys.renameItem), isFalse);
      expect(_enabled(tester, MemberActionsMenuKeys.disputeItem), isFalse);
    });
  });
}
