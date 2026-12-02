import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Fronteira **SDK → datasource**: traduz o erro cru do Supabase numa
/// [AppException] tipada.
///
/// É o único lugar do aplicativo que conhece código de erro do Postgres. Se um
/// `catch` em outro arquivo estiver inspecionando `PostgrestException`, ele
/// deveria estar chamando esta função.
///
/// Códigos usados pelo esquema (ver `supabase/migrations/`):
/// - `P0002` — escrita em ano leonístico encerrado
/// - `P0003` — clube bloqueado pelo administrador
/// - `P0004` — conta que já pertence a um clube
/// - `P0005` — número já usado por outra conta
/// - `P0006` — convite que não serve
/// - `P0007` — alvo inexistente numa operação do administrador da plataforma
/// - `P0008` — teto de tipos de participação do clube
AppException mapSupabaseError(Object error) {
  if (error is AppException) return error;

  if (error is sb.PostgrestException) {
    return switch (error.code) {
      // `.single()` não encontrou linha.
      'PGRST116' => NotFoundException(cause: error),
      // Violação de chave única.
      '23505' => DuplicateException(field: _uniqueField(error), cause: error),
      // Violação de restrição de verificação ou de chave estrangeira.
      '23514' || '23503' => ValidationException(cause: error),
      // Ano encerrado e clube bloqueado, levantados pelos gatilhos do esquema.
      'P0002' => YearClosedException(cause: error),
      'P0003' => ClubBlockedException(cause: error),
      // Conta que já pertence a um clube, levantado pela `register_club`.
      // Tem código próprio, e não `42501`, porque a recusa não é falta de
      // permissão — e sem distinguir, o motivo virava "você não tem permissão
      // para fazer isso", que não diz o que houve nem o que fazer.
      'P0004' => AccountHasClubException(cause: error),
      // Número já usado por outra conta. Sem chamador desde a `0014`, que
      // removeu `create_login` — fica porque a conta criada por ela antes
      // disso ainda existe, e a tradução continua correta.
      'P0005' => AccountTakenException(cause: error),
      // Convite que não serve, levantado por `accept_invite` e por
      // `register_club`. Código próprio, e não `42501`: a recusa não é falta
      // de permissão, e "você não tem permissão para fazer isso" não diria
      // nem o que houve nem o que fazer.
      'P0006' => InvalidInviteException(cause: error),
      // Alvo que não existe numa operação do administrador da plataforma:
      // clube inexistente, cargo vago. Código próprio, e **não** `P0001`: esse
      // é o SQLSTATE padrão de todo `raise exception` sem `errcode`, e traduzi-lo
      // faria qualquer exceção não classificada do banco — presente e futura —
      // afirmar "não encontrado" sem base.
      'P0007' => NotFoundException(cause: error),
      // Teto de tipos de participação, levantado pelo gatilho
      // `activity_type_limit`. **Sem esta linha o gatilho seria inútil na
      // prática:** `raise exception` com `errcode` próprio não casa com nenhum
      // código conhecido, cai no `_byMessage` abaixo e vira
      // `UnexpectedException` — que a tela mostra como "Não foi possível
      // concluir. Tente de novo.". O secretário tentaria de novo, indefinidamente,
      // sem nunca descobrir que existe um teto.
      'P0008' => ActivityTypeLimitException(cause: error),
      // RLS recusou a operação.
      '42501' || 'PGRST301' => PermissionDeniedException(cause: error),
      _ => _byMessage(error, error.message),
    };
  }

  if (error is sb.AuthException) {
    // Número já usado por outra conta. Precisa ser distinguido da credencial
    // errada: no cadastro, é a diferença entre "confira o número" e "senha
    // incorreta" — e é o que impede o cadastro de entrar numa conta alheia.
    if (error.code == 'user_already_exists' ||
        error.code == 'email_exists' ||
        error.message.toLowerCase().contains('already registered')) {
      return AccountTakenException(cause: error);
    }
    return AuthenticationException(cause: error);
  }

  return _byMessage(error, error.toString());
}

/// Última tentativa de classificação, pelo texto do erro.
///
/// Cobre a falha de rede, que chega em tipos diferentes conforme a plataforma
/// (`SocketException` no celular, `ClientException` na web) — daí a checagem
/// por texto em vez de por tipo, que exigiria importar `dart:io`.
AppException _byMessage(Object error, String message) {
  final text = message.toLowerCase();
  const networkHints = [
    'socketexception',
    'clientexception',
    'failed host lookup',
    'connection refused',
    'connection closed',
    'network is unreachable',
    'timeout',
    'timed out',
    'xmlhttprequest',
  ];
  if (networkHints.any(text.contains)) {
    return NetworkException(cause: error);
  }
  if (text.contains('row-level security') || text.contains('permission')) {
    return PermissionDeniedException(cause: error);
  }
  return UnexpectedException(cause: error);
}

/// Extrai o nome da coluna da mensagem de violação de unicidade do Postgres,
/// que vem no formato `Key (cnpj)=(...) already exists.`.
String? _uniqueField(sb.PostgrestException error) {
  final details = '${error.details ?? ''} ${error.message}';
  final match = RegExp(r'Key \(([^)]+)\)').firstMatch(details);
  return match?.group(1);
}
