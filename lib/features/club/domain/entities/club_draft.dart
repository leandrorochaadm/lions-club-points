import 'package:freezed_annotation/freezed_annotation.dart';

part 'club_draft.freezed.dart';

/// Dados informados no cadastro do clube, antes de o clube existir.
///
/// Não tem `id` nem `slug`: o slug é gerado no domínio e o id, pelo banco.
@freezed
abstract class ClubDraft with _$ClubDraft {
  const factory ClubDraft({
    required String name,
    required String city,
    required String state,
    required String division,
    required String district,
    required String cnpj,
    required String address,
    required String presidentName,
    required String presidentWhatsApp,
    required String secretaryName,
    required String secretaryWhatsApp,
  }) = _ClubDraft;

  const ClubDraft._();
}
