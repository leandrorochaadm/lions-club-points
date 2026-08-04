import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/restore_activity_type.dart';

/// Repositório que registra o que foi reativado e devolve a lista combinada.
class _FakeRepository implements ActivityTypeRepository {
  _FakeRepository({this.types = const [], this.listFailure});

  final List<ActivityType> types;
  final Failure? listFailure;

  String? restoredId;

  /// Se a lista veio **sem** filtro. O teto conta só os ativos, e para isso o
  /// usecase precisa da lista inteira — pedir a filtrada aceitaria o 21º tipo.
  bool? listedOnlyOffered;

  @override
  Future<Result<List<ActivityType>>> list(String clubId, {bool onlyOffered = true}) async {
    listedOnlyOffered = onlyOffered;
    if (listFailure case final failure?) return Result.failure(failure);
    return Result.success(types);
  }

  @override
  Future<Result<void>> restore(String id) async {
    restoredId = id;
    return const Result<void>.success(null);
  }

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => throw UnimplementedError();

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
    String? description,
  }) async => throw UnimplementedError();

  @override
  Future<Result<void>> archive(String id) async => throw UnimplementedError();
}

List<ActivityType> _types(int offered, {int archived = 0}) => [
  for (var i = 0; i < offered; i++) ActivityType(id: 'of$i', clubId: 'c1', name: 'Tipo $i', defaultPoints: 5),
  for (var i = 0; i < archived; i++)
    ActivityType(
      id: 'ar$i',
      clubId: 'c1',
      name: 'Desativado $i',
      defaultPoints: 5,
      archivedAt: DateTime(2026),
    ),
];

void main() {
  test('reativa quando há vaga', () async {
    final repository = _FakeRepository(types: _types(5, archived: 1));

    final result = await RestoreActivityType(repository)(clubId: 'c1', id: 'ar0');

    expect(result, isA<Success<void>>());
    expect(repository.restoredId, 'ar0');
  });

  test('recusa com o teto cheio, sem tocar no repositório', () async {
    // A recusa vem **antes** da escrita: o gatilho do banco também barraria,
    // mas com uma viagem de rede e a mensagem vinda de lá.
    final repository = _FakeRepository(types: _types(20, archived: 3));

    final result = await RestoreActivityType(repository)(clubId: 'c1', id: 'ar0');

    expect(result, isA<Failed<void>>());
    expect((result as Failed<void>).failure, isA<ActivityTypeLimitReached>());
    expect(repository.restoredId, isNull);
  });

  test('19 ativos e 30 desativados ainda reativa: desativado não ocupa vaga', () async {
    final repository = _FakeRepository(types: _types(19, archived: 30));

    final result = await RestoreActivityType(repository)(clubId: 'c1', id: 'ar0');

    expect(result, isA<Success<void>>());
  });

  test('conta pela lista inteira, não pela filtrada', () async {
    final repository = _FakeRepository(types: _types(3, archived: 1));

    await RestoreActivityType(repository)(clubId: 'c1', id: 'ar0');

    expect(repository.listedOnlyOffered, isFalse);
  });

  test('falha ao listar sobe como está, sem virar recusa de teto', () async {
    // Rede fora não é catálogo cheio. Confundir os dois faria o secretário
    // desativar um tipo para resolver um problema de conexão.
    final repository = _FakeRepository(listFailure: const NetworkFailure());

    final result = await RestoreActivityType(repository)(clubId: 'c1', id: 'ar0');

    expect((result as Failed<void>).failure, isA<NetworkFailure>());
    expect(repository.restoredId, isNull);
  });
}
