import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_whatsapp_tile.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/statement_view.dart';

/// Extrato do associado: como o total dele se formou.
///
/// Uma lista, por data. A observação e a causa global aparecem quando existem —
/// as duas são da participação, e por isso valem para qualquer linha.
///
/// Pelo endereço público, só existe para quem aparece no ranking daquele ano —
/// dirigente do ano e quem saiu do clube recebem "não encontrado", e o extrato
/// deles é alcançável apenas pela lista de associados, com login.
class StatementPage extends ConsumerWidget {
  /// Extrato público, pelo link do clube.
  const StatementPage.public({
    required this.memberId,
    required this.year,
    required String this.slug,
    super.key,
  });

  /// Extrato pela lista de associados, com login — alcança qualquer associado.
  const StatementPage.private({
    required this.memberId,
    required this.year,
    super.key,
  }) : slug = null;

  final String memberId;
  final LionsYear year;
  final String? slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = slug == null
        ? memberStatementProvider(memberId, year)
        : publicMemberStatementProvider(slug!, year, memberId);

    final statement = ref.watch(provider);

    // REQ-041: only the signed-in statement reads the WhatsApp; while loading or
    // on error there is no value, and no line.
    final whatsApp = slug == null ? ref.watch(memberWhatsAppProvider(memberId)).value : null;

    return AppScaffold(
      title: statement.value?.memberName ?? '',
      // REQ-047: only the signed-in statement leads to the access link.
      actions: slug != null
          ? null
          : [
              IconButton(
                key: AccessLinkKeys.statementButton,
                icon: const Icon(Icons.link),
                tooltip: S.accessLinkTitle,
                onPressed: () => context.go(Routes.toMemberAccessLink(memberId)),
              ),
            ],
      body: AsyncView(
        value: statement,
        onRetry: () => ref.invalidate(provider),
        data: (statement) => slug != null
            ? StatementView(statement: statement)
            : Column(
                children: [
                  MemberWhatsAppTile(whatsApp: whatsApp),
                  Expanded(child: StatementView(statement: statement)),
                ],
              ),
      ),
    );
  }
}
