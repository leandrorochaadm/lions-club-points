import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../../helpers/screen_guard.dart';

const _year = LionsYear(2026);
const _slug = 'modelo-7k2m';

/// A long enough list to scroll with 200% text.
final _statement = Statement(
  memberId: 'm1',
  memberName: 'Maria Silva',
  year: _year,
  position: 1,
  entries: [
    for (var index = 1; index <= 15; index++)
      StatementEntry(
        date: DateTime(2026, 8, index),
        label: 'Reunião ordinária $index',
        points: 10,
        note: index.isEven ? 'trouxe o João Pereira' : null,
        cause: index % 3 == 0 ? 'Socorro em Catástrofes' : null,
      ),
  ],
);

ProviderContainer _container() => ProviderContainer(
  overrides: [publicMemberStatementProvider(_slug, _year, 'm1').overrideWith((ref) async => _statement)],
);

void main() {
  testWidgets('statement screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const StatementPage.public(memberId: 'm1', year: _year, slug: _slug),
      container: _container,
    );
  });
}
