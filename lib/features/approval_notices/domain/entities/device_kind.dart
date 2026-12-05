/// Kind of device the app is running on.
// REQ-040
enum DeviceKind {
  iPhone,
  androidPhone,
  other;

  /// Computers and tablets, iPad included, are not phones.
  bool get isPhone => this != DeviceKind.other;
}
