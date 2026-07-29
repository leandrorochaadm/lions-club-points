import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';

/// Datasource que só sabe não encontrar — é o caso em questão.
class _NotFoundSource implements ClubRemoteDataSource {
  const _NotFoundSource();

  @override
  Future<ClubModel> currentClub() async => throw const NotFoundException();

  @override
  Future<ClubModel> bySlug(String slug) async =>
      throw const NotFoundException();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

void main() {
  group('sessão sem clube', () {
    test('o clube da sessão vira NoClubForAccount, não NotFound', () async {
      // A mesma exceção do datasource precisa dar falhas diferentes conforme a
      // pergunta. Quem procura o próprio clube e não acha está quase sempre no
      // caso da conta órfã do Google — e "não encontramos o seu clube" não
      // diria a essa pessoa o que fazer.
      final result = await const ClubRepositoryImpl(
        _NotFoundSource(),
      ).currentClub();

      expect(result.failureOrNull, isA<NoClubForAccount>());
    });

    test('procurar clube por slug continua sendo "não encontrado"', () async {
      // Aqui a história é outra: o link foi digitado errado ou o clube saiu do
      // ar. Nada a ver com conta do Google, e nenhuma conta a apagar.
      final result = await const ClubRepositoryImpl(
        _NotFoundSource(),
      ).bySlug('clube-que-nao-existe');

      final failure = result.failureOrNull!;
      expect(failure, isA<NotFound>());
      expect(failure, isNot(isA<NoClubForAccount>()));
      expect(failure.message, contains('este clube'));
    });
  });
}
