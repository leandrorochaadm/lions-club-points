/// O app só fala com o PocketBase. Quem chega aqui é um caminho legado
/// esquecido: o `StateError` vira `UnexpectedException` no `run` e chega ao
/// Sentry.
Never legacyUnavailable() => throw StateError('Legacy backend is not available; production uses PocketBase.');
