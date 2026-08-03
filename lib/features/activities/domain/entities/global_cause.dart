import 'package:freezed_annotation/freezed_annotation.dart';

part 'global_cause.freezed.dart';

/// Causa global do Lions Clubs International a que uma participação se aplica.
///
/// São oito, definidas pela organização e iguais para todo clube — por isso a
/// tabela é global, sem `club_id`, e quem a mantém é o administrador da
/// plataforma. Nenhum clube acrescenta, renomeia ou arquiva causa.
///
/// **Opcional na participação**, e é assim que tem de ser: reunião ordinária não
/// serve a causa nenhuma, e obrigar o secretário a escolher uma faria ele
/// escolher a primeira da lista para o formulário deixá-lo salvar — o que é pior
/// que campo vazio, porque parece dado.
///
/// Exibida em ordem alfabética. Não há campo de ordenação porque a ordem se
/// deriva do nome.
@freezed
abstract class GlobalCause with _$GlobalCause {
  const factory GlobalCause({
    required String id,
    required String name,

    /// Preenchido se o Lions deixar de usar a causa. Nenhuma está arquivada
    /// hoje; o campo existe porque a lista é da organização e pode mudar, e
    /// apagar apagaria a causa de participações já lançadas.
    DateTime? archivedAt,
  }) = _GlobalCause;

  const GlobalCause._();

  /// `true` quando a causa ainda pode ser escolhida numa participação nova.
  bool get isOffered => archivedAt == null;
}
