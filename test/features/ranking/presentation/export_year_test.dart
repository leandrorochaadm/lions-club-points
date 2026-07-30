import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/export_year.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../helpers/pump_app.dart';

/// A montagem do CSV é testada no domínio, em
/// `test/features/ranking/domain/share_and_export_test.dart`. O que falta é a
/// **ligação**: `exportYear` junta três leituras — ranking, atividades e
/// presentes por atividade — e cada uma pode falhar sozinha.
///
/// A leitura dos presentes é a que mais importa aqui: ela **não** passa por
/// repositório, vai direto ao datasource. É o único lugar do aplicativo que faz
/// isso, e por isso o único que nenhum teste de repositório alcança.
const _year = LionsYear(2026);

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

final _activities = [
  Activity(
    id: 'a1',
    clubId: 'c1',
    activityTypeId: 't1',
    typeName: 'Reunião ordinária',
    name: 'Reunião ordinária',
    date: DateTime(2026, 9, 10),
    points: 10,
  ),
];

final _ranking = Ranking.from(
  year: _year,
  status: YearStatus.open(_year),
  hasActivity: true,
  scores: const [
    MemberScore(
      memberId: 'm1',
      fullName: 'Ana Costa',
      points: 10,
      participations: 1,
    ),
  ],
);

/// Datasource que só sabe responder `attendeesByActivity` — o único método que
/// `exportYear` alcança direto.
///
/// `implements` em vez de `extends`: o construtor real exige um
/// `SupabaseClient`, e nenhum teste deve ter um.
class _SpyDataSource implements ActivityRemoteDataSource {
  _SpyDataSource({this.error});

  final Object? error;
  int chamadas = 0;

  @override
  Future<Map<String, List<String>>> attendeesByActivity(
    String clubId,
    int startYear,
  ) async {
    chamadas++;
    if (error != null) throw error!;
    return {
      'a1': ['Ana Costa'],
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Botão que dispara a exportação, para o teste ter onde tocar. É o mesmo
/// caminho da tela de ranking: um toque chamando `exportYear`.
class _Tela extends ConsumerWidget {
  const _Tela();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Builder(
      builder: (context) => ElevatedButton(
        onPressed: () => exportYear(context, ref, _club, _year),
        child: const Text('Baixar planilha'),
      ),
    ),
  );
}

ProviderContainer _container({
  _SpyDataSource? dataSource,
  Object? rankingError,
}) => ProviderContainer(
  overrides: [
    clubRankingProvider('c1', _year).overrideWith((ref) async {
      if (rankingError != null) throw rankingError;
      return _ranking;
    }),
    clubActivitiesProvider(
      'c1',
      _year,
    ).overrideWith((ref) async => _activities),
    activityRemoteDataSourceProvider.overrideWithValue(
      dataSource ?? _SpyDataSource(),
    ),
  ],
);

void main() {
  testWidgets('lê as três fontes e não deixa erro escapar', (tester) async {
    final dataSource = _SpyDataSource();

    await pumpApp(
      tester,
      const _Tela(),
      container: _container(dataSource: dataSource),
    );

    await tester.tap(find.text('Baixar planilha'));
    await tester.pumpAndSettle();

    // Os presentes por atividade foram buscados: é a leitura que só existe
    // aqui, e sem ela a planilha sai sem a coluna de presentes.
    expect(dataSource.chamadas, 1);

    // O download em si não tem efeito na VM — o alvo é web. O que se afirma é
    // que o caminho inteiro correu sem exceção e sem mensagem de erro.
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Não foi possível'), findsNothing);
  });

  testWidgets('falha na leitura do ranking avisa e não derruba a tela', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const _Tela(),
      container: _container(rankingError: const NetworkFailure()),
    );

    await tester.tap(find.text('Baixar planilha'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Não foi possível gerar a planilha'),
      findsOneWidget,
    );
    // A tela continua de pé: o botão está lá para tentar de novo.
    expect(find.text('Baixar planilha'), findsOneWidget);
  });

  testWidgets('falha na leitura dos presentes também avisa', (tester) async {
    // Caminho distinto do anterior: a exceção nasce no datasource, fora do
    // grafo de providers, e é a que mais escaparia sem o `try`.
    await pumpApp(
      tester,
      const _Tela(),
      container: _container(
        dataSource: _SpyDataSource(error: const NetworkFailure()),
      ),
    );

    await tester.tap(find.text('Baixar planilha'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Não foi possível gerar a planilha'),
      findsOneWidget,
    );
  });
}
