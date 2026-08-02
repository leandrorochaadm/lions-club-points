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
  Future<ClubModel> bySlug(String slug) async => throw const NotFoundException();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Datasource que responde a pergunta do convite — e só ela.
class _FounderInviteSource implements ClubRemoteDataSource {
  const _FounderInviteSource(this._pending);

  final bool _pending;

  @override
  Future<bool> founderInvite() async => _pending;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

/// Datasource sem rede — a falha que mais importa neste caminho.
class _OfflineSource implements ClubRemoteDataSource {
  const _OfflineSource();

  @override
  Future<bool> founderInvite() async => throw const NetworkException();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

void main() {
  group('convite de fundador', () {
    test('o booleano da RPC vira entidade de domínio', () async {
      // A conversão é desta camada: o datasource devolve `bool` porque a
      // função responde `{"pending": true}`, e quem monta a entidade é aqui.
      final comConvite = await const ClubRepositoryImpl(
        _FounderInviteSource(true),
      ).founderInvite();
      final semConvite = await const ClubRepositoryImpl(
        _FounderInviteSource(false),
      ).founderInvite();

      expect(comConvite.valueOrNull?.canRegisterClub, isTrue);
      expect(semConvite.valueOrNull?.canRegisterClub, isFalse);
    });

    test('sem rede é falha tipada, nunca "não tem convite"', () async {
      // **A distinção que impede o portão de prender quem tem direito.** Se a
      // queda de rede virasse `pending: false`, o fundador legítimo leria que
      // o convite dele não existe e iria procurar o administrador.
      final result = await const ClubRepositoryImpl(
        _OfflineSource(),
      ).founderInvite();

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });

  group('sessão sem clube', () {
    test('o clube da sessão vira NoClubForAccount, não NotFound', () async {
      // A mesma exceção do datasource precisa dar falhas diferentes conforme a
      // pergunta. Quem procura o próprio clube e não acha está quase sempre no
      // caso do cadastro interrompido no meio — e "não encontramos o seu
      // clube" não diria a essa pessoa o que fazer.
      final result = await const ClubRepositoryImpl(
        _NotFoundSource(),
      ).currentClub();

      expect(result.failureOrNull, isA<NoClubForAccount>());
    });

    test('procurar clube por slug continua sendo "não encontrado"', () async {
      // Aqui a história é outra: o link foi digitado errado ou o clube saiu do
      // ar. Nada a ver com a sessão de quem está procurando.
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
