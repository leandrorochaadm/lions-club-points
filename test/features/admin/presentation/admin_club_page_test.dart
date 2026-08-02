import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/admin/presentation/pages/admin_club_page.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';

import '../../../helpers/pump_app.dart';
import '../admin_fakes.dart';

/// A tela de socorro de um clube: quem tem acesso, o que está bloqueado, o que
/// foi encerrado — e as ações que só o administrador da plataforma tem.

Duration? _semRepetir(int count, Object error) => null;

ProviderContainer _container(FakeAdminRepository repo) => ProviderContainer(
  retry: _semRepetir,
  overrides: [adminRepositoryProvider.overrideWithValue(repo)],
);

void main() {
  testWidgets('mostra os dados do clube e os dois cargos', (tester) async {
    final repo = FakeAdminRepository(detail: detalhePadrao());
    await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
    await tester.pumpAndSettle();

    expect(find.text('Lions Clube Modelo'), findsOneWidget);
    // CNPJ formatado para leitura, não a máscara de digitação.
    expect(find.textContaining('12.345.678/0001-99'), findsOneWidget);

    // Presidente ocupado, secretário vago: as duas metades da seção aparecem.
    expect(find.byKey(AdminKeys.accessTile(ClubRole.president.value)), findsOneWidget);
    expect(find.byKey(AdminKeys.issuePartnerButton(ClubRole.secretary.value)), findsOneWidget);
    expect(find.text(S.adminNoAccess), findsOneWidget);
  });

  testWidgets('quem não é administrador recebe a tela de rota inexistente', (
    tester,
  ) async {
    final container = ProviderContainer(
      retry: _semRepetir,
      overrides: [
        adminClubDetailProvider('c1').overrideWith((ref) async => throw const PermissionDenied()),
      ],
    );
    await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: container);
    await tester.pumpAndSettle();

    expect(find.text(S.adminClubTitle), findsNothing);
    expect(find.text(S.clubNotFoundTitle), findsWidgets);
  });

  group('bloqueio', () {
    testWidgets('bloquear pede confirmação e chama o repositório', (tester) async {
      final repo = FakeAdminRepository(detail: detalhePadrao());
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AdminKeys.blockButton));
      await tester.pumpAndSettle();
      // O segundo toque é requisito: confirmar antes de tirar o clube do ar.
      await tester.tap(find.text(S.confirm));
      await tester.pumpAndSettle();

      expect(repo.blocked, (clubId: 'c1', blocked: true));
    });

    testWidgets('desistir da confirmação não bloqueia nada', (tester) async {
      final repo = FakeAdminRepository(detail: detalhePadrao());
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AdminKeys.blockButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.back));
      await tester.pumpAndSettle();

      expect(repo.blocked, isNull);
    });

    testWidgets('clube bloqueado oferece desbloquear', (tester) async {
      final repo = FakeAdminRepository(detail: detalhePadrao(blocked: true));
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      expect(find.text(S.blocked), findsOneWidget);

      await tester.tap(find.byKey(AdminKeys.blockButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.confirm));
      await tester.pumpAndSettle();

      expect(repo.blocked, (clubId: 'c1', blocked: false));
    });

    testWidgets('falha ao bloquear aparece na faixa de conclusão', (tester) async {
      final repo = FakeAdminRepository(detail: detalhePadrao())
        ..onSetBlocked = () => const Result<void>.failure(NetworkFailure());
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AdminKeys.blockButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.confirm));
      await tester.pumpAndSettle();

      // A mensagem vem da `Failure` tipada, não de string do SDK.
      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });
  });

  group('reabrir ano', () {
    testWidgets('sem ano encerrado, o botão fica desabilitado', (tester) async {
      // Oferecer a ação levaria a uma escrita que não afeta linha nenhuma e não
      // avisa — o administrador acharia que reabriu.
      final repo = FakeAdminRepository(detail: detalhePadrao());
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      expect(find.text(S.adminNoClosedYear), findsOneWidget);

      final botao = tester.widget<OutlinedButton>(find.byKey(AdminKeys.reopenYearButton));
      expect(botao.onPressed, isNull);
    });

    testWidgets('oferece só os anos de fato encerrados', (tester) async {
      const encerrado = LionsYear(2025);
      final repo = FakeAdminRepository(detail: detalhePadrao(closedYears: const [encerrado]));
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      // A tela é longa e o botão fica abaixo da dobra em 360x780: sem trazê-lo
      // à vista, o toque acerta o que estiver na frente.
      await tester.ensureVisible(find.byKey(AdminKeys.reopenYearButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AdminKeys.reopenYearButton));
      await tester.pumpAndSettle();

      expect(find.byKey(AdminKeys.reopenYearOption(2025)), findsOneWidget);
      // O ano em andamento não está encerrado, então não é oferecido.
      expect(find.byKey(AdminKeys.reopenYearOption(2026)), findsNothing);

      await tester.tap(find.byKey(AdminKeys.reopenYearOption(2025)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.confirm));
      await tester.pumpAndSettle();

      expect(repo.reopened, (clubId: 'c1', year: encerrado));
    });
  });

  group('acessos', () {
    testWidgets('revogar avisa que o mandato do ano continua valendo', (tester) async {
      final repo = FakeAdminRepository(detail: detalhePadrao());
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AdminKeys.accessMenu(ClubRole.president.value)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AdminKeys.revokeAccessOption(ClubRole.president.value)));
      await tester.pumpAndSettle();

      // **É requisito do aviso**: quem revoga precisa saber que a pessoa
      // continua fora do ranking, e que nada é apagado.
      expect(find.text(S.revokeAccessWarning), findsOneWidget);

      await tester.tap(find.text(S.confirm));
      await tester.pumpAndSettle();

      expect(repo.revokedAccess, (clubId: 'c1', role: ClubRole.president));
    });

    testWidgets('desistir de revogar não chama o repositório', (tester) async {
      final repo = FakeAdminRepository(detail: detalhePadrao());
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AdminKeys.accessMenu(ClubRole.president.value)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AdminKeys.revokeAccessOption(ClubRole.president.value)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.back));
      await tester.pumpAndSettle();

      expect(repo.revokedAccess, isNull);
    });

    testWidgets('devolver acesso escolhe o associado e reaproveita a conta', (tester) async {
      final repo = FakeAdminRepository(detail: detalhePadrao());
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AdminKeys.accessMenu(ClubRole.president.value)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AdminKeys.restoreAccessOption(ClubRole.president.value)));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AdminKeys.memberOption(membroAna.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.confirm));
      await tester.pumpAndSettle();

      // A conta é a que já existia: o acesso muda de pessoa, não de login.
      expect(
        repo.restored,
        (
          clubId: 'c1',
          role: ClubRole.president,
          memberId: membroAna.id,
          authUserId: acessoPresidente.authUserId,
        ),
      );
    });

    testWidgets('emitir convite para o cargo vago chama o repositório', (tester) async {
      final repo = FakeAdminRepository(detail: detalhePadrao());
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AdminKeys.issuePartnerButton(ClubRole.secretary.value)));
      await tester.pumpAndSettle();

      expect(repo.issuedPartner, (clubId: 'c1', role: ClubRole.secretary));
    });

    testWidgets('com convite pendente, avisa que o anterior deixa de valer', (tester) async {
      final repo = FakeAdminRepository(
        detail: detalhePadrao(
          pendingPartnerInvite: PartnerInvite(
            code: 'LIONS-ANTIGO',
            role: ClubRole.secretary,
            expiresAt: DateTime(2026, 8, 9),
          ),
        ),
      );
      await pumpApp(tester, const AdminClubPage(clubId: 'c1'), container: _container(repo));
      await tester.pumpAndSettle();

      expect(find.text(S.adminPartnerInvitePending), findsOneWidget);

      await tester.tap(find.byKey(AdminKeys.issuePartnerButton(ClubRole.secretary.value)));
      await tester.pumpAndSettle();

      // Sem o aviso, o administrador emitiria um segundo convite sem saber que
      // invalidou o que já mandou para alguém.
      expect(find.text(S.adminPartnerInviteReplaced), findsOneWidget);
      expect(repo.issuedPartner, isNull);

      await tester.tap(find.text(S.confirm));
      await tester.pumpAndSettle();

      expect(repo.issuedPartner, (clubId: 'c1', role: ClubRole.secretary));
    });
  });
}
