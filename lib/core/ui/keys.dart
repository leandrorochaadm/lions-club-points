// Ponto único de importação das chaves de widget do app.
//
// Toda `Key` usada em teste mora aqui — nunca como literal solto no widget nem
// no teste. O motivo é o mesmo de `core/strings.dart`: chave escrita duas vezes
// à mão quebra em silêncio quando uma das cópias muda, e o teste passa a
// procurar algo que não existe mais.
//
// A declaração fica em um arquivo por feature, sob `keys/`, e este arquivo só
// reexporta. Assim o widget e o teste importam sempre `core/ui/keys.dart`,
// enquanto cada feature tem seu próprio arquivo para crescer.
//
// Convenção do valor da chave: `<contexto>-<elemento>`, em minúsculas com
// hífen (`ranking-list`, `member-tile`). Item de coleção é **função**, não
// constante — `MemberKeys.tile(id)` —, para o teste apontar uma linha
// específica sem depender da ordem da lista nem do texto exibido.
library;

export 'keys/access_link_keys.dart';
export 'keys/activity_keys.dart';
export 'keys/activity_poll_keys.dart';
export 'keys/admin_keys.dart';
export 'keys/approval_notices_keys.dart';
export 'keys/attendance_keys.dart';
export 'keys/auth_keys.dart';
export 'keys/club_keys.dart';
export 'keys/core_keys.dart';
export 'keys/gamification_keys.dart';
export 'keys/member_access_keys.dart';
export 'keys/member_keys.dart';
export 'keys/membership_request_keys.dart';
export 'keys/pending_approvals_keys.dart';
export 'keys/ranking_keys.dart';
