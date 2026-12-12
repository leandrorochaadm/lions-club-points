/// Measures used only by this app that the package `AppSizes` does not have.
abstract final class LionsSizes {
  /// Maximum content width on large screens. Mobile first: a single centered column, no two-column layout.
  static const double maxContentWidth = 640;

  /// List row height: dense enough to see many names at once, while respecting the 48 minimum touch target.
  static const double listRowHeight = 60;
}
