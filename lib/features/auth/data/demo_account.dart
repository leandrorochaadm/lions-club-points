/// Public login of the demo account: the secretary of the fictitious Modelo club.
///
/// **Public on purpose.** The database refuses to change the password or delete
/// this account, and resets the club every night (migration `0074`, where the
/// same two values are duplicated).
abstract final class DemoAccount {
  static const String login = '69900000000';
  static const String password = 'demonstracao';
}
