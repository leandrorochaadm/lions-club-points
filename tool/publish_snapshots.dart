// Publica de novo os retratos públicos (`public_club` e `public_year`) de todos
// os clubes, para a página pública não ficar vazia depois da migração.
//
//   PB_URL=… PB_SUPERUSER_EMAIL=… PB_SUPERUSER_PASSWORD=… \
//     fvm dart run tool/publish_snapshots.dart [--dry-run | --apply] [--allow-remote <host>]
//
// Rode logo depois do `--apply` da cópia de dados (`migrate_postgres_to_pocketbase.py`).
// Sem flag, só mostra o que publicaria. Com `--apply`, publica e confere, sem
// login e pelo slug, que cada clube ativo aparece na página pública.
//
// Variáveis: PB_URL, PB_SUPERUSER_EMAIL, PB_SUPERUSER_PASSWORD.
// Códigos de saída: 0 tudo certo, 1 falha ao publicar ou conferir, 2 uso errado,
// 3 login do superusuário recusado.
//
// O cálculo vem do `PublishPublicSnapshot`: nada é reimplementado aqui.
//
// Enquanto o mapper legado importar `supabase_flutter` (que puxa `dart:ui`; no
// passo 27 ele vai para `legacy_error_mapper.dart` e continua na cadeia), o
// `dart run` não compila. Até lá, rode pelo executor do Flutter:
// `tool/publish_snapshots_runner_test.dart`.

import 'dart:io';

import 'publish_snapshots/publish_snapshots_command.dart';

Future<void> main(List<String> args) async {
  final code = await runPublishSnapshots(args, environment: Platform.environment, out: stdout);
  await stdout.flush();
  exit(code);
}
