import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/admin/data/admin_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'admin_page.g.dart';

@Riverpod(keepAlive: true)
AdminRepository adminRepository(Ref ref) =>
    AdminRepository(ref.watch(supabaseClientProvider));

@riverpod
Future<List<AdminClub>> adminClubs(Ref ref) =>
    ref.watch(adminRepositoryProvider).listClubs().unwrap();

/// Área do administrador da plataforma.
///
/// Existe para as **três ações excepcionais** — bloquear um clube, reabrir um
/// ano encerrado e devolver o acesso — sem precisar mexer direto no banco. Quem
/// não é administrador não chega aqui: a rota responde como inexistente, sem
/// informar que a área existe.
class AdminPage extends ConsumerWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubs = ref.watch(adminClubsProvider);

    // Quem não é administrador recebe a mesma resposta de rota inexistente: a
    // área não se anuncia. A recusa vem da RLS, que é quem de fato protege —
    // aqui apenas não se revela que existe algo ali.
    if (clubs.error is PermissionDenied || clubs.error is NotFound) {
      return const NotFoundPage();
    }

    return AppScaffold(
      title: S.adminTitle,
      body: AsyncView(
        value: clubs,
        onRetry: () => ref.invalidate(adminClubsProvider),
        data: (clubs) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              child: Text(
                S.clubsCount(clubs.length),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const Divider(),
            for (final club in clubs) ...[
              _ClubRow(key: AdminKeys.clubRow(club.id), club: club),
              const Divider(),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClubRow extends ConsumerWidget {
  const _ClubRow({required this.club, super.key});

  final AdminClub club;

  Future<void> _toggleBlock(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmAction(
      context,
      title: club.isBlocked ? S.unblockClub : S.blockClub,
      message: club.isBlocked
          ? 'O clube volta a lançar e o ranking volta ao ar.'
          : 'Ninguém do clube conseguirá lançar e o ranking sai do ar. '
                'Nenhum dado é apagado.',
      confirmLabel: S.confirm,
      destructive: !club.isBlocked,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref
        .read(adminRepositoryProvider)
        .setBlocked(clubId: club.id, blocked: !club.isBlocked);
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref.invalidate(adminClubsProvider);
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }

  Future<void> _reopenYear(BuildContext context, WidgetRef ref) async {
    final year = await _askYear(context, ref);
    if (year == null || !context.mounted) return;

    final confirmed = await confirmAction(
      context,
      title: S.reopenYear,
      message:
          'Reabrir ${year.label} permite alterar um resultado já '
          'apurado. A reabertura fica registrada e aparece no ranking.',
      confirmLabel: S.confirm,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref
        .read(adminRepositoryProvider)
        .reopenYear(clubId: club.id, year: year);
    if (!context.mounted) return;

    if (result case Failed(:final failure)) showDone(context, failure.message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppTheme.screenPadding,
        right: AppTheme.space4,
      ),
      title: Text(club.name, style: theme.textTheme.titleMedium),
      subtitle: Text(
        // O estado de bloqueio vem em palavra, nunca só em cor.
        '${club.state} · ${S.membersCount(club.memberCount)} · '
        '${club.isBlocked ? S.blocked : S.active}',
        style: theme.textTheme.bodySmall,
      ),
      trailing: PopupMenuButton<String>(
        key: AdminKeys.clubMenu(club.id),
        onSelected: (value) => value == 'block'
            ? _toggleBlock(context, ref)
            : _reopenYear(context, ref),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'block',
            child: Text(club.isBlocked ? S.unblockClub : S.blockClub),
          ),
          const PopupMenuItem(value: 'reopen', child: Text(S.reopenYear)),
        ],
      ),
    );
  }
}

/// Pergunta qual ano reabrir. Oferece os últimos anos, do atual para trás.
Future<LionsYear?> _askYear(BuildContext context, WidgetRef ref) {
  final current = LionsYear.fromDate(ref.read(nowProvider));
  final years = [for (var i = 0; i < 5; i++) LionsYear(current.startYear - i)];

  return showDialog<LionsYear>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text(S.reopenYear),
      children: [
        for (final year in years)
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(year),
            child: Text(year.label),
          ),
      ],
    ),
  );
}
