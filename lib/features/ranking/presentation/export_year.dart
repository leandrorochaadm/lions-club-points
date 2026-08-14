import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/file_download.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/build_year_csv.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Baixa a planilha do ano: ranking e participações com seus presentes.
///
/// **Só existe para quem está logado.** O visitante que abriu o ranking pelo
/// link não vê o botão, e não há caminho direto para o arquivo — a exportação
/// passa pelas consultas autenticadas, que a RLS restringe ao próprio clube.
Future<void> exportYear(
  BuildContext context,
  WidgetRef ref,
  Club club,
  LionsYear year,
) async {
  try {
    final ranking = await ref.read(clubRankingProvider(club.id, year).future);
    final activities = await ref.read(
      clubActivitiesProvider(club.id, year).future,
    );
    final attendees = await ref.read(activityRemoteDataSourceProvider).attendeesByActivity(club.id, year.startYear);

    final csv = const BuildYearCsv()(
      ranking: ranking,
      activities: activities,
      attendeesByActivity: attendees,
    );

    downloadTextFile(
      fileName: 'ranking-${club.slug}-${year.label}.csv',
      content: csv,
      mimeType: 'text/csv',
    );
    // Nem o slug nem o ano vão junto: o evento diz que a planilha saiu, e o
    // clube já viaja como propriedade de pessoa.
    ref.read(telemetryProvider).track(AppEvent.spreadsheetExported);
  } catch (error) {
    if (context.mounted) {
      showDone(context, 'Não foi possível gerar a planilha. Tente de novo.');
    }
  }
}
