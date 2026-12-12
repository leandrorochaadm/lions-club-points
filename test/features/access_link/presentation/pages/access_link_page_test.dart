import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/whatsapp_share.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_page.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';

import '../../../../helpers/button_label.dart';
import '../../../../helpers/access_link_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _clubName = 'Lions Clube de Ji-Paraná';

const _club = Club(
  id: 'club-modelo',
  name: _clubName,
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LA-4',
  cnpj: '00000000000000',
  address: 'Rua Um, 1',
  presidentName: 'Maria Souza',
  presidentWhatsApp: '69999990002',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990003',
  slug: 'modelo-7k2m',
);

const _joao = Member(id: 'm-joao', clubId: 'club-modelo', firstName: 'João', lastName: 'Silva', active: true);

final _joaoLink = Routes.toAccessLink(AppConfig.publicHost, 'tok-joao');

final _joaoMessage =
    'João, a diretoria do $_clubName gerou o seu link de acesso.\n'
    '\n'
    'Abra este endereço no celular e crie a sua senha:\n'
    '$_joaoLink';

ProviderContainer _container(
  FakeAccessLinkRepository repository, {
  Future<List<Member>> Function()? members,
  UrlOpener? opener,
}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    currentClubProvider.overrideWith((ref) async => _club),
    clubMembersProvider('club-modelo').overrideWith((ref) => members?.call() ?? Future.value(const [_joao])),
    accessLinkRepositoryProvider.overrideWithValue(repository),
    // Never opens anything for real.
    urlOpenerProvider.overrideWithValue(opener ?? (url) async => true),
  ],
);

Future<void> _pumpPage(
  WidgetTester tester,
  FakeAccessLinkRepository repository, {
  Future<List<Member>> Function()? members,
  UrlOpener? opener,
  String memberId = 'm-joao',
}) async {
  await pumpApp(
    tester,
    AccessLinkPage(memberId: memberId),
    container: _container(repository, members: members, opener: opener),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

ButtonStyleButton _button(WidgetTester tester, Key key) => tester.widget<ButtonStyleButton>(
  find.descendant(
    of: find.byKey(key),
    matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
    matchRoot: true,
  ),
);

Finder _inIssueButton(String text) =>
    find.descendant(of: find.byKey(AccessLinkKeys.issueButton), matching: findButtonLabel(text), matchRoot: true);

String? _shownLink(WidgetTester tester) => tester.widget<SelectableText>(find.byKey(AccessLinkKeys.linkText)).data;

/// Records what is written to the clipboard.
List<String> _interceptClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      copied.add((call.arguments as Map<Object?, Object?>)['text']! as String);
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return copied;
}

void main() {
  group('AccessLinkPage', () {
    // REQ-047: João Silva calls saying his name already exists and the board generates his link: 1 active link of João
    testWidgets("should show one active link with Copy and Send when the board issues João's link", (tester) async {
      final repository = FakeAccessLinkRepository();
      await _pumpPage(tester, repository);

      expect(find.text('João Silva'), findsOneWidget);
      expect(find.text(_clubName), findsOneWidget);

      await _tap(tester, AccessLinkKeys.issueButton);

      expect(repository.issued, ['m-joao']);
      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
      expect(_shownLink(tester), _joaoLink);
      expect(find.text(S.accessLinkReady), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.copyButton), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.sendButton), findsOneWidget);
      expect(findButtonLabel(S.copyShort), findsOneWidget);
      expect(findButtonLabel(S.sendAccessLink), findsOneWidget);
    });

    testWidgets('should show only the issue button before issuing', (tester) async {
      final repository = FakeAccessLinkRepository();
      await _pumpPage(tester, repository);

      expect(find.text(S.accessLinkTitle), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(AccessLinkKeys.memberName), matching: find.text('João Silva'), matchRoot: true),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byKey(AccessLinkKeys.clubName), matching: find.text(_clubName), matchRoot: true),
        findsOneWidget,
      );
      expect(_inIssueButton('Gerar link de acesso'), findsOneWidget);
      expect(_button(tester, AccessLinkKeys.issueButton).enabled, isTrue);
      expect(find.byKey(AccessLinkKeys.card), findsNothing);
      expect(find.byKey(AccessLinkKeys.copyButton), findsNothing);
      expect(find.byKey(AccessLinkKeys.sendButton), findsNothing);
      expect(repository.issued, isEmpty);
    });

    testWidgets('should issue once and show Gerando... when tapped twice', (tester) async {
      final repository = FakeAccessLinkRepository()..held = Completer<Result<IssuedAccessLink>>();
      await _pumpPage(tester, repository);

      await tester.tap(find.byKey(AccessLinkKeys.issueButton));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(AccessLinkKeys.issueButton), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));

      expect(repository.issued, hasLength(1));
      expect(_inIssueButton('Gerando...'), findsOneWidget);
      expect(_button(tester, AccessLinkKeys.issueButton).enabled, isFalse);

      repository.held!.complete(Result.success(joaoIssuedLink()));
      await tester.pumpAndSettle();

      expect(_inIssueButton('Gerar link de acesso'), findsOneWidget);
      expect(_button(tester, AccessLinkKeys.issueButton).enabled, isTrue);
    });

    testWidgets('should show the failure message and no link when issuing is denied', (tester) async {
      final repository = FakeAccessLinkRepository()..issueResult = const Result.failure(PermissionDenied());
      await _pumpPage(tester, repository);

      await _tap(tester, AccessLinkKeys.issueButton);

      expect(find.text('Você não tem permissão para fazer isso.'), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.card), findsNothing);
      expect(_button(tester, AccessLinkKeys.issueButton).enabled, isTrue);
    });

    testWidgets('should show the network message when issuing fails offline', (tester) async {
      final repository = FakeAccessLinkRepository()..issueResult = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository);

      await _tap(tester, AccessLinkKeys.issueButton);

      expect(find.text('Não foi possível conectar. Verifique sua internet e tente de novo.'), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.card), findsNothing);
      expect(_button(tester, AccessLinkKeys.issueButton).enabled, isTrue);
    });

    testWidgets('should keep the previous link when a new issue fails', (tester) async {
      final repository = FakeAccessLinkRepository();
      await _pumpPage(tester, repository);
      await _tap(tester, AccessLinkKeys.issueButton);

      repository.issueResult = const Result.failure(UnexpectedFailure());
      await _tap(tester, AccessLinkKeys.issueButton);

      expect(repository.issued, hasLength(2));
      expect(find.text('Não foi possível concluir. Tente de novo.'), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
      expect(_shownLink(tester), _joaoLink);
    });

    testWidgets('should replace the card when another link is issued', (tester) async {
      final repository = FakeAccessLinkRepository();
      await _pumpPage(tester, repository);
      await _tap(tester, AccessLinkKeys.issueButton);

      repository.issueResult = Result.success(
        IssuedAccessLink(
          link: AccessLink(
            id: 'l2',
            clubId: 'club-modelo',
            memberId: 'm-joao',
            createdAt: DateTime.utc(2026, 12, 3, 14),
          ),
          token: 'tok-joao-2',
        ),
      );
      await _tap(tester, AccessLinkKeys.issueButton);

      expect(repository.issued, ['m-joao', 'm-joao']);
      expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
      expect(_shownLink(tester), Routes.toAccessLink(AppConfig.publicHost, 'tok-joao-2'));
    });

    testWidgets('should copy the ready message with the link', (tester) async {
      final copied = _interceptClipboard(tester);
      await _pumpPage(tester, FakeAccessLinkRepository());
      await _tap(tester, AccessLinkKeys.issueButton);

      await _tap(tester, AccessLinkKeys.copyButton);

      expect(copied, [_joaoMessage]);
      expect(find.text(S.accessLinkCopied), findsOneWidget);
    });

    testWidgets('should open WhatsApp with the ready message', (tester) async {
      final opened = <Uri>[];
      await _pumpPage(
        tester,
        FakeAccessLinkRepository(),
        opener: (url) async {
          opened.add(url);
          return true;
        },
      );
      await _tap(tester, AccessLinkKeys.issueButton);

      await _tap(tester, AccessLinkKeys.sendButton);

      expect(opened, [WhatsAppShare.uriFor(_joaoMessage)]);
      expect(find.text(S.accessLinkSendFailed), findsNothing);
    });

    group('should tell to copy when WhatsApp does not open', () {
      final openers = <String, UrlOpener>{
        'the opener answers false': (url) async => false,
        'the opener throws': (url) async => throw PlatformException(code: 'open_failed'),
      };

      for (final MapEntry(key: name, value: opener) in openers.entries) {
        testWidgets(name, (tester) async {
          await _pumpPage(tester, FakeAccessLinkRepository(), opener: opener);
          await _tap(tester, AccessLinkKeys.issueButton);

          await _tap(tester, AccessLinkKeys.sendButton);

          expect(find.text(S.accessLinkSendFailed), findsOneWidget);
          expect(find.byKey(AccessLinkKeys.card), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    });

    testWidgets('should show loading while the member is loading', (tester) async {
      final members = Completer<List<Member>>();
      await pumpApp(
        tester,
        const AccessLinkPage(memberId: 'm-joao'),
        container: _container(FakeAccessLinkRepository(), members: () => members.future),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.issueButton), findsNothing);

      members.complete(const [_joao]);
      await tester.pumpAndSettle();

      expect(find.byKey(AccessLinkKeys.issueButton), findsOneWidget);
    });

    testWidgets('should retry loading the member after an error', (tester) async {
      var loads = 0;
      await _pumpPage(
        tester,
        FakeAccessLinkRepository(),
        members: () async {
          loads++;
          if (loads == 1) throw const NetworkFailure();
          return const [_joao];
        },
      );

      expect(find.byKey(AsyncViewKeys.error), findsOneWidget);
      expect(find.text(S.tryAgain), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.issueButton), findsNothing);

      await tester.tap(find.text(S.tryAgain));
      await tester.pumpAndSettle();

      expect(loads, 2);
      expect(find.text('João Silva'), findsOneWidget);
    });

    testWidgets('should show not found when the member is not in the club', (tester) async {
      final repository = FakeAccessLinkRepository();
      await _pumpPage(tester, repository, memberId: 'm-outro');

      expect(find.byKey(AccessLinkKeys.memberNotFound), findsOneWidget);
      expect(find.text(S.accessLinkMemberNotFound), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.issueButton), findsNothing);
      expect(repository.issued, isEmpty);
    });

    testWidgets('should render without pending animations when motion is reduced', (tester) async {
      await pumpApp(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const AccessLinkPage(memberId: 'm-joao'),
          ),
        ),
        container: _container(FakeAccessLinkRepository()),
      );
      // One frame for the club, one for the members.
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.text('João Silva'), findsOneWidget);
      expect(find.byKey(AccessLinkKeys.issueButton), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
