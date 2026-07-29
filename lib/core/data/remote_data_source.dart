import 'package:lions_club_points/core/error/error_mapper.dart';

/// Base dos datasources.
///
/// Concentra a primeira fronteira — **SDK → exceção tipada** — para que nenhum
/// datasource escreva `try/catch` sobre `PostgrestException` à mão.
///
/// O que a camada de dados pode fazer: falar com o Supabase, montar consulta e
/// filtro, converter JSON↔model↔entidade, mapear erro do SDK e paginar. O que
/// ela **não** pode: calcular, decidir ou completar campo ausente com regra.
mixin RemoteDataSource {
  /// Executa a chamada ao Supabase traduzindo qualquer erro do SDK.
  Future<T> run<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (error) {
      throw mapSupabaseError(error);
    }
  }
}
