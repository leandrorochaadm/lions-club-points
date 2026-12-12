import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/points_table_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../../helpers/screen_guard.dart';

const _slug = 'modelo-7k2m';

/// A long enough list to scroll with 200% text.
final _rows = [
  for (var index = 1; index <= 15; index++)
    PointsTableRow(
      name: 'Atividade $index',
      description: index.isEven ? 'Ação em prol da comunidade.' : null,
      points: 10 + index,
    ),
];

ProviderContainer _container() => ProviderContainer(
  overrides: [publicPointsTableProvider(_slug).overrideWith((ref) async => PointsTable.from(_rows))],
);

void main() {
  testWidgets('points table screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const PointsTablePage.public(slug: _slug),
      container: _container,
    );
  });
}
