/// Permission of the browser to show notifications.
// REQ-039
enum NotificationPermission {
  granted('granted'),
  denied('denied'),
  prompt('default');

  const NotificationPermission(this.apiValue);

  /// An unknown value reads as [prompt], so it never counts as granted.
  static NotificationPermission fromApi(String value) =>
      values.firstWhere((permission) => permission.apiValue == value, orElse: () => prompt);

  final String apiValue;
}
