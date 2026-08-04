import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/create_activity_type.dart';

/// O teto de tipos de participação, testado onde ele mora: no domínio, sem
/// widget e sem Supabase.
///
/// O banco também o garante, por gatilho, e há casos de SQL para isso em
/// `supabase/test/rls_test.sql`. Aqui se testa a **decisão** — que é o que o
/// usecase acrescenta ao repasse puro que existia antes.
class _FakeRepository implements ActivityTypeRepository {
  _FakeRepository({this.types = const [], this.listFailure});

  List<ActivityType> types;
  Failure? listFailure;

  /// O que a criação recebeu — o que permite afirmar a normalização.
  ({String clubId, String name, String? description, int points})? created;

  /// `onlyOffered` da última chamada a `list`. O usecase precisa pedir a lista
  /// **inteira**: quem sabe contar só os oferecidos é o domínio.
  bool? lastOnlyOffered;

  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async {
    lastOnlyOffered = onlyOffered;
    if (listFailure case final failure?) return Result.failure(failure);
    return Result.success(types);
  }

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async {
    created = (clubId: clubId, name: name, description: description, points: defaultPoints);
    return Result.success(
      ActivityType(
        id: 'novo',
        clubId: clubId,
        name: name,
        description: description,
        defaultPoints: defaultPoints,
      ),
    );
  }

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => throw UnimplementedError();

  @override
  Future<Result<void>> archive(String id) async => throw UnimplementedError();

  @override
  Future<Result<void>> restore(String id) async => throw UnimplementedError();
}

List<ActivityType> _types(int offered, {int archived = 0}) => [
  for (var i = 0; i < offered; i++) ActivityType(id: 'of$i', clubId: 'c1', name: 'Tipo $i', defaultPoints: 5),
  for (var i = 0; i < archived; i++)
    ActivityType(
      id: 'ar$i',
      clubId: 'c1',
      name: 'Arquivado $i',
      defaultPoints: 5,
      archivedAt: DateTime(2026),
    ),
];

void main() {
  test('cria quando o clube não tem tipo nenhum', () async {
    final repository = _FakeRepository();
    final result = await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'Reunião ordinária',
      defaultPoints: 10,
    );

    expect(result, isA<Success<ActivityType>>());
    expect(repository.created?.name, 'Reunião ordinária');
  });

  test('cria com 19 oferecidos — a última vaga', () async {
    final repository = _FakeRepository(types: _types(19));
    final result = await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'O vigésimo',
      defaultPoints: 5,
    );

    expect(result, isA<Success<ActivityType>>());
  });

  test('recusa com 20 oferecidos', () async {
    final repository = _FakeRepository(types: _types(20));
    final result = await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'O vigésimo primeiro',
      defaultPoints: 5,
    );

    expect(result, isA<Failed<ActivityType>>());
    expect((result as Failed<ActivityType>).failure, isA<ActivityTypeLimitReached>());
    // E **não chega ao repositório**: a recusa é antes da viagem de rede.
    expect(repository.created, isNull);
  });

  test('a recusa aponta o campo do nome, para a tela destacar o formulário', () async {
    final result = await CreateActivityType(_FakeRepository(types: _types(20)))(
      clubId: 'c1',
      name: 'Mais um',
      defaultPoints: 5,
    );

    final failure = (result as Failed<ActivityType>).failure;
    expect(failure, isA<FieldFailure>());
    expect((failure as FieldFailure).field, 'name');
  });

  test('arquivado não ocupa vaga: 19 oferecidos e 30 arquivados ainda cria', () async {
    // É o invariante que se esquece. Contar a lista toda daria 49 e recusaria um
    // clube com vaga sobrando.
    final repository = _FakeRepository(types: _types(19, archived: 30));
    final result = await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'Cabe',
      defaultPoints: 5,
    );

    expect(result, isA<Success<ActivityType>>());
  });

  test('recusa com 20 oferecidos mesmo havendo arquivados', () async {
    final repository = _FakeRepository(types: _types(20, archived: 30));
    final result = await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'Não cabe',
      defaultPoints: 5,
    );

    expect((result as Failed<ActivityType>).failure, isA<ActivityTypeLimitReached>());
  });

  test('pede a lista sem filtro de oferecidos', () async {
    // Pedir a lista já filtrada funcionaria hoje e aceitaria o 21º tipo em
    // silêncio no dia em que o padrão de `onlyOffered` mudasse.
    final repository = _FakeRepository(types: _types(3));
    await CreateActivityType(repository)(clubId: 'c1', name: 'X', defaultPoints: 5);

    expect(repository.lastOnlyOffered, isFalse);
  });

  test('a falha da leitura sobe sem virar recusa de teto', () async {
    // Sem rede não se sabe quantos tipos há. Traduzir isso em "o clube já tem 20"
    // seria afirmar o que não se apurou.
    final repository = _FakeRepository(listFailure: const NetworkFailure());
    final result = await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'X',
      defaultPoints: 5,
    );

    expect((result as Failed<ActivityType>).failure, isA<NetworkFailure>());
    expect(repository.created, isNull);
  });

  test('recusa pontuação zero, sem ir ao banco', () async {
    final repository = _FakeRepository();
    final result = await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'Nada vale',
      defaultPoints: 0,
    );

    final failure = (result as Failed<ActivityType>).failure;
    expect(failure, isA<ValidationFailure>());
    expect((failure as FieldFailure).field, 'points');
    // Nem a leitura acontece: recusar por causa da pontuação não depende de
    // saber quantos tipos o clube tem.
    expect(repository.lastOnlyOffered, isNull);
    expect(repository.created, isNull);
  });

  test('recusa pontuação negativa', () async {
    final repository = _FakeRepository();
    final result = await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'Punição',
      defaultPoints: -10,
    );

    expect((result as Failed<ActivityType>).failure, isA<ValidationFailure>());
    expect(repository.created, isNull);
  });

  test('apara os espaços do nome', () async {
    final repository = _FakeRepository();
    await CreateActivityType(repository)(
      clubId: 'c1',
      name: '  Campanha  ',
      defaultPoints: 5,
    );

    expect(repository.created?.name, 'Campanha');
  });

  test('descrição em branco vira nula', () async {
    final repository = _FakeRepository();
    await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'Campanha',
      description: '',
      defaultPoints: 5,
    );

    expect(repository.created?.description, isNull);
  });

  test('descrição só com espaços vira nula', () async {
    final repository = _FakeRepository();
    await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'Campanha',
      description: '   ',
      defaultPoints: 5,
    );

    expect(repository.created?.description, isNull);
  });

  test('descrição preenchida é aparada e preservada', () async {
    final repository = _FakeRepository();
    await CreateActivityType(repository)(
      clubId: 'c1',
      name: 'Campanha',
      description: '  Ação em prol da comunidade.  ',
      defaultPoints: 5,
    );

    expect(repository.created?.description, 'Ação em prol da comunidade.');
  });
}
