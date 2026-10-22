/// Os dois cargos que dão acesso ao sistema.
///
/// São exatamente dois por clube — não é uma lista extensível. Quem ocupa um
/// deles num ano leonístico não concorre ao prêmio daquele ano.
enum ClubRole {
  president('president'),
  secretary('secretary');

  const ClubRole(this.apiValue);

  /// Valor gravado no servidor (campo `role`). Escrito uma vez só, aqui.
  final String apiValue;

  /// Rótulo em português, para a interface.
  String get label => switch (this) {
    ClubRole.president => 'Presidente',
    ClubRole.secretary => 'Secretário',
  };

  /// Converte o valor do servidor. Valor desconhecido é quebra de contrato e
  /// lança [ArgumentError].
  static ClubRole fromApi(String raw) {
    for (final role in values) {
      if (role.apiValue == raw) return role;
    }
    throw ArgumentError.value(raw, 'raw', 'Unknown club role');
  }

  /// Apelido de [apiValue]; mantido para testes existentes. Código de produção
  /// usa `apiValue`/`fromApi`.
  String get value => apiValue;

  /// Apelido de [fromApi]; mantido para testes existentes.
  static ClubRole fromValue(String value) => fromApi(value);
}
