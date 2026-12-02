/// Os dois cargos que dão acesso ao sistema.
///
/// São exatamente dois por clube — não é uma lista extensível. Quem ocupa um
/// deles num ano leonístico não concorre ao prêmio daquele ano.
enum ClubRole {
  president,
  secretary;

  /// Rótulo em português, para a interface.
  String get label => switch (this) {
    ClubRole.president => 'Presidente',
    ClubRole.secretary => 'Secretário',
  };

  /// Valor gravado no banco (`club_role`).
  String get value => name;

  static ClubRole fromValue(String value) => ClubRole.values.firstWhere(
    (role) => role.name == value,
    orElse: () => ClubRole.secretary,
  );
}
