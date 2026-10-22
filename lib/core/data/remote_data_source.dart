import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/observability/telemetry_hooks.dart';

/// Base dos datasources.
///
/// Concentra a primeira fronteira — **SDK → exceção tipada** — para que nenhum
/// datasource escreva `try/catch` sobre `ClientException` à mão.
///
/// O que a camada de dados pode fazer: falar com o PocketBase, montar consulta e
/// filtro, converter JSON↔model↔entidade, mapear erro do SDK e paginar. O que
/// ela **não** pode: calcular, decidir ou completar campo ausente com regra.
mixin RemoteDataSource {
  /// Executa a chamada ao PocketBase traduzindo qualquer erro do SDK.
  ///
  /// **É daqui que o Sentry é alimentado, e não do `guard()`.** Só aqui o erro
  /// cru do SDK e a pilha original ainda existem: o `guard` captura com
  /// `on AppException catch (e)`, sem pilha, e devolve uma `UnexpectedFailure`
  /// constante. Reportar de lá entregaria um objeto sem stack trace — e como o
  /// agrupamento do Sentry é por pilha, toda falha inesperada do aplicativo
  /// viraria uma issue única, sem linha de código.
  ///
  /// **Uma chamada só a [mapPocketBaseError].** Mapear para classificar e mapear
  /// de novo no `throw` criaria duas exceções para o mesmo erro, uma delas
  /// descartada, e abriria espaço para as duas divergirem.
  Future<T> run<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (error, stack) {
      final mapped = mapPocketBaseError(error);
      // Só o inesperado é defeito. Erro esperado — sem rede, sem permissão, ano
      // encerrado — é regra de negócio funcionando: no Sentry viraria ruído
      // que, em duas semanas, faz ninguém mais ler o painel.
      if (mapped is UnexpectedException) reportUnexpected?.call(error, stack);
      throw mapped;
    }
  }
}
